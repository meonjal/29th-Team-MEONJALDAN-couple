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
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest

/** Cloudflare R2 (`kongdak-assets`) CDN URL 해석기 및 디스크·메모리 이미지 캐시. */
object CoupleRemoteAssets {
    const val DEFAULT_BASE_URL: String = "https://kongdak-cdn.meonjal.app"

    fun resolveUrl(
        assetKey: String,
        baseUrl: String = DEFAULT_BASE_URL,
    ): String? {
        val trimmed = assetKey.trim()
        if (trimmed.isEmpty()) return null
        if (trimmed.startsWith("https://") || trimmed.startsWith("http://")) {
            return trimmed
        }
        val relativePath =
            when (trimmed) {
                "character_me" -> "characters/bunny/avatar.png"
                "character_partner" -> "characters/cat/avatar.png"
                else -> trimmed.trimStart('/')
            }
        return "${baseUrl.trimEnd('/')}/$relativePath"
    }
}

private object CoupleRemoteImageCache {
    private val memory = LruCache<String, ImageBitmap>(16)

    fun get(url: String): ImageBitmap? = memory.get(url)

    suspend fun load(
        context: Context,
        url: String,
    ): ImageBitmap? {
        memory.get(url)?.let { return it }
        return withContext(Dispatchers.IO) {
            val cacheDir = File(context.cacheDir, "couple_cdn_cache").apply { mkdirs() }
            val cacheFile = File(cacheDir, sha256(url))

            val bytes =
                if (cacheFile.exists() && cacheFile.length() > 0L) {
                    runCatching { cacheFile.readBytes() }.getOrNull()
                } else {
                    fetchBytes(url)?.also { downloaded ->
                        runCatching {
                            val tmp = File(cacheDir, "${cacheFile.name}.tmp")
                            tmp.writeBytes(downloaded)
                            tmp.renameTo(cacheFile)
                        }
                    }
                } ?: return@withContext null

            val decoded = BitmapFactory.decodeByteArray(bytes, 0, bytes.size)?.asImageBitmap()
            if (decoded != null) {
                memory.put(url, decoded)
            }
            decoded
        }
    }

    private fun fetchBytes(url: String): ByteArray? =
        runCatching {
            val conn =
                (URL(url).openConnection() as HttpURLConnection).apply {
                    connectTimeout = 10_000
                    readTimeout = 10_000
                    requestMethod = "GET"
                }
            try {
                if (conn.responseCode in 200..299) {
                    conn.inputStream.use { it.readBytes() }
                } else {
                    null
                }
            } finally {
                conn.disconnect()
            }
        }.getOrNull()

    private fun sha256(input: String): String =
        MessageDigest
            .getInstance("SHA-256")
            .digest(input.toByteArray())
            .joinToString("") { "%02x".format(it) }
}

@Composable
fun rememberRemoteImageBitmap(assetKey: String): ImageBitmap? {
    val context = LocalContext.current.applicationContext
    val resolvedUrl = CoupleRemoteAssets.resolveUrl(assetKey)
    val image by produceState(
        initialValue = resolvedUrl?.let { CoupleRemoteImageCache.get(it) },
        key1 = resolvedUrl,
    ) {
        if (value == null && resolvedUrl != null) {
            value = CoupleRemoteImageCache.load(context, resolvedUrl)
        }
    }
    return image
}
