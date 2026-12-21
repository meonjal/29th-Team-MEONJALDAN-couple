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
import java.net.URI
import java.net.URL

/**
 * 명세: packages/design-tokens/components/CoupleRemoteImage.md
 * Cloudflare R2 (`kongdak-assets`) CDN URL 해석기.
 */
object CoupleRemoteAssets {
    const val DEFAULT_BASE_URL: String = "https://kongdak-cdn.meonjal.app"

    fun resolveUrl(
        assetKey: String,
        baseUrl: String = DEFAULT_BASE_URL,
    ): String? =
        resolve(assetKey = assetKey, baseUrl = baseUrl) { key ->
            when (key) {
                "character_me" -> "characters/bunny/avatar.png"
                "character_partner" -> "characters/cat/avatar.png"
                else -> key.trim('/')
            }
        }

    fun resolveModelUrl(
        assetKey: String,
        baseUrl: String = DEFAULT_BASE_URL,
    ): String? =
        resolve(assetKey = assetKey, baseUrl = baseUrl) { key ->
            when (key) {
                "character_me" -> "characters/bunny/model-v1.bin"
                "character_partner" -> "characters/cat/model-v1.bin"
                else -> key.trim('/')
            }
        }

    private fun resolve(
        assetKey: String,
        baseUrl: String,
        mapRelativePath: (String) -> String,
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

        val relativePath = mapRelativePath(trimmed)
        if (relativePath.isEmpty()) return null
        return "$normalizedBase/$relativePath"
    }
}

private object CoupleRemoteImageCache {
    private const val MAX_MEMORY_CACHE_KB = 24 * 1024
    private val files = CoupleRemoteFileCache("couple_cdn_cache")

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
    ): ImageBitmap? =
        memory.get(url)
            ?: files
                .load(context, url) { BitmapFactory.decodeByteArray(it, 0, it.size)?.asImageBitmap() }
                ?.also { memory.put(url, it) }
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
