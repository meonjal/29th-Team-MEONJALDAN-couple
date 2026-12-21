package com.meonjaldan.couple.core.designsystem.components

import android.content.Context
import android.graphics.BitmapFactory
import android.util.LruCache
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.produceState
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.LocalContext
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File
import java.net.HttpURLConnection
import java.net.URI
import java.net.URL
import java.security.MessageDigest

/**
 * 명세: packages/design-tokens/components/CoupleRemoteImage.md
 * Cloudflare R2 (`kongdak-assets`) CDN URL 해석기.
 */
object CoupleRemoteAssets {
    const val DEFAULT_BASE_URL: String = "https://kongdak-cdn.meonjal.app"

    fun resolveUrl(
        assetKey: String,
        baseUrl: String = DEFAULT_BASE_URL,
    ): String? {
        val trimmed = assetKey.trim()
        if (trimmed.isEmpty()) return null

        val normalizedBase = baseUrl.trim().trimEnd('/')
        val allowedHost = runCatching { URI(normalizedBase).host?.lowercase() }.getOrNull() ?: return null

        if (trimmed.contains("://")) {
            val parsed = runCatching { URI(trimmed) }.getOrNull() ?: return null
            if (parsed.scheme?.lowercase() != "https") return null
            if (parsed.host?.lowercase() != allowedHost) return null
            return trimmed
        }

        val relativePath =
            when (trimmed) {
                "character_me" -> "characters/bunny/avatar.png"
                "character_partner" -> "characters/cat/avatar.png"
                else -> trimmed.trim('/')
            }
        if (relativePath.isEmpty()) return null
        return "$normalizedBase/$relativePath"
    }
}

private object CoupleRemoteImageCache {
    private const val MAX_MEMORY_CACHE_KB = 24 * 1024
    private const val MAX_DISK_CACHE_BYTES = 50L * 1024L * 1024L
    private const val MAX_RESPONSE_BYTES = 10 * 1024 * 1024

    private val memory =
        object : LruCache<String, ImageBitmap>(MAX_MEMORY_CACHE_KB) {
            override fun sizeOf(
                key: String,
                value: ImageBitmap,
            ): Int = ((value.width.toLong() * value.height.toLong() * 4L) / 1024L).toInt().coerceAtLeast(1)
        }

    fun get(url: String): ImageBitmap? = memory.get(url)

    suspend fun load(
        context: Context,
        url: String,
    ): ImageBitmap? {
        memory.get(url)?.let { return it }
        return withContext(Dispatchers.IO) {
            val cacheDir = File(context.cacheDir, "couple_cdn_cache").apply { mkdirs() }
            val cacheFile = File(cacheDir, sha256(url))

            decodeFromDisk(cacheFile)?.let { hit ->
                memory.put(url, hit)
                return@withContext hit
            }

            val downloaded = fetchBytes(url) ?: return@withContext null
            val decoded =
                BitmapFactory.decodeByteArray(downloaded, 0, downloaded.size)?.asImageBitmap()
                    ?: return@withContext null
            writeDiskCacheAtomically(cacheDir, cacheFile, downloaded)
            pruneDiskCacheIfNeeded(cacheDir)
            memory.put(url, decoded)
            decoded
        }
    }

    private fun decodeFromDisk(cacheFile: File): ImageBitmap? {
        if (!cacheFile.exists() || cacheFile.length() <= 0L) return null
        val bytes = runCatching { cacheFile.readBytes() }.getOrNull()
        val decoded = bytes?.let { BitmapFactory.decodeByteArray(it, 0, it.size)?.asImageBitmap() }
        if (decoded == null) {
            runCatching { cacheFile.delete() }
        } else {
            runCatching { cacheFile.setLastModified(System.currentTimeMillis()) }
        }
        return decoded
    }

    private fun writeDiskCacheAtomically(
        cacheDir: File,
        cacheFile: File,
        bytes: ByteArray,
    ) {
        var tmp: File? = null
        runCatching {
            tmp = File.createTempFile("${cacheFile.name}_", ".tmp", cacheDir)
            tmp!!.writeBytes(bytes)
            if (!tmp!!.renameTo(cacheFile)) {
                tmp!!.delete()
            }
        }.onFailure {
            tmp?.delete()
        }
    }

    private fun pruneDiskCacheIfNeeded(cacheDir: File) {
        runCatching {
            val files = cacheDir.listFiles()?.filter { it.isFile && !it.name.endsWith(".tmp") } ?: return
            var totalBytes = files.sumOf { it.length() }
            if (totalBytes <= MAX_DISK_CACHE_BYTES) return
            for (file in files.sortedBy { it.lastModified() }) {
                if (totalBytes <= MAX_DISK_CACHE_BYTES) break
                val size = file.length()
                if (file.delete()) {
                    totalBytes -= size
                }
            }
        }
    }

    private fun fetchBytes(url: String): ByteArray? =
        try {
            val conn =
                (URL(url).openConnection() as HttpURLConnection).apply {
                    connectTimeout = 10_000
                    readTimeout = 10_000
                    instanceFollowRedirects = false
                    requestMethod = "GET"
                }
            try {
                if (conn.responseCode !in 200..299) {
                    null
                } else {
                    val contentLength = conn.contentLengthLong
                    if (contentLength > MAX_RESPONSE_BYTES) {
                        null
                    } else {
                        conn.inputStream.use { input ->
                            val out = ByteArrayOutputStream()
                            val buffer = ByteArray(8 * 1024)
                            var total = 0
                            while (true) {
                                val read = input.read(buffer)
                                if (read == -1) break
                                total += read
                                if (total > MAX_RESPONSE_BYTES) return null
                                out.write(buffer, 0, read)
                            }
                            out.toByteArray()
                        }
                    }
                }
            } finally {
                conn.disconnect()
            }
        } catch (e: CancellationException) {
            throw e
        } catch (_: Exception) {
            null
        }

    private fun sha256(input: String): String =
        MessageDigest
            .getInstance("SHA-256")
            .digest(input.toByteArray())
            .joinToString("") { "%02x".format(it) }
}

/**
 * 명세: packages/design-tokens/components/CoupleRemoteImage.md
 * R2 CDN에서 디스크·메모리 캐시와 함께 비동기 로드해 `content` 또는 `placeholder`를 렌더링한다.
 */
@Composable
fun CoupleRemoteImage(
    assetKey: String,
    placeholder: @Composable () -> Unit,
    content: @Composable (ImageBitmap) -> Unit,
) {
    val context = LocalContext.current.applicationContext
    val resolvedUrl = CoupleRemoteAssets.resolveUrl(assetKey)
    val image by produceState(
        initialValue = resolvedUrl?.let(CoupleRemoteImageCache::get),
        key1 = resolvedUrl,
    ) {
        val cached = resolvedUrl?.let(CoupleRemoteImageCache::get)
        value = cached
        if (cached == null && resolvedUrl != null) {
            value = CoupleRemoteImageCache.load(context, resolvedUrl)
        }
    }

    if (image != null) {
        content(image!!)
    } else {
        placeholder()
    }
}
