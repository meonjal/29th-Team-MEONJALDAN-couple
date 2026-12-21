package com.meonjaldan.couple.core.designsystem.components

import android.content.Context
import android.util.LruCache
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.produceState
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.viewinterop.AndroidView

private object CharacterModelCache {
    private val files = CoupleRemoteFileCache("couple_cdn_model_cache")
    private val memory = LruCache<String, Character3DModel>(2)

    suspend fun load(
        context: Context,
        url: String,
    ): Character3DModel? =
        memory.get(url)
            ?: files.load(context, url, Character3DModel::parse)?.also { memory.put(url, it) }
}

/**
 * 명세: packages/design-tokens/components/Character3DView.md
 * 3D 캐릭터를 네이티브로 그리고 귀·담요·베개 터치에 반응한다.
 */
@Composable
fun CoupleCharacter3DView(
    assetKey: String,
    modifier: Modifier = Modifier,
    onReady: () -> Unit = {},
) {
    val context = LocalContext.current.applicationContext
    val model by produceState<Character3DModel?>(initialValue = null, assetKey) {
        value = null
        value = CoupleRemoteAssets.resolveModelUrl(assetKey)?.let { CharacterModelCache.load(context, it) }
    }

    model?.let { loaded ->
        key(loaded) {
            AndroidView(
                modifier = modifier,
                factory = { Character3DTextureView(it, loaded, onReady) },
                onRelease = Character3DTextureView::release,
            )
        }
    }
}
