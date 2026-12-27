package com.meonjaldan.couple.core.designsystem.components

import androidx.annotation.DrawableRes
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.meonjaldan.couple.core.designsystem.generated.Tokens

/**
 * 캐릭터 에셋 키(`character_me`, `character_partner`)에 해당하는 이미지를 R2 CDN(캐시 포함)에서 표시한다.
 * 상대 프로필(`isPrimary == false`)은 `67×102` 둥근 카드(`radius 20`, `2px` 손그림 테두리, `bg/page` 배경)에
 * 얼굴 위쪽을 확대 크롭하여 표시한다.
 */
@Composable
fun CharacterAvatar(
    assetKey: String,
    size: Dp,
    modifier: Modifier = Modifier,
    isPrimary: Boolean = true,
    isHighlighted: Boolean = false,
    @DrawableRes badgeIconRes: Int? = null,
) {
    if (!isPrimary) {
        val cardShape =
            remember {
                WobblyRoundedRectShape(
                    cornerRadius = Tokens.radiusXl,
                    amplitude = 1.dp,
                    wavelength = 6.5.dp,
                    seed = 1.3f,
                )
            }
        val borderColor = if (isHighlighted) Tokens.colorBorderBrand else Tokens.colorIconPrimary
        Box(modifier = modifier) {
            Box(
                modifier =
                    Modifier
                        .size(width = 67.dp, height = 102.dp)
                        .clip(cardShape)
                        .background(Tokens.colorBgPage)
                        .border(width = 2.dp, color = borderColor, shape = cardShape),
                contentAlignment = Alignment.Center,
            ) {
                CoupleRemoteImage(
                    assetKey = assetKey,
                    placeholder = {
                        FallbackFaceIcon(
                            color = Tokens.colorIconSecondary,
                            size = 34.dp,
                            modifier = Modifier.align(Alignment.Center),
                        )
                    },
                ) { remoteBitmap ->
                    // 카드(67×102)보다 크게 그려 잘라낸다. `size`는 카드 크기로 줄어들어 얼굴이 작아진다.
                    Image(
                        bitmap = remoteBitmap,
                        contentDescription = null,
                        contentScale = ContentScale.Crop,
                        modifier =
                            Modifier
                                .offset(y = 46.dp)
                                .requiredSize(162.dp),
                    )
                }
            }

            if (badgeIconRes != null) {
                Box(
                    modifier =
                        Modifier
                            .align(Alignment.BottomEnd)
                            .offset(x = Tokens.spacingXs, y = Tokens.spacingXs)
                            .background(Tokens.colorBgSurface, CircleShape)
                            .padding(Tokens.spacingXxs),
                ) {
                    Image(
                        painter = painterResource(badgeIconRes),
                        contentDescription = null,
                        modifier = Modifier.size(24.dp),
                    )
                }
            }
        }
        return
    }

    var is3DReady by remember(assetKey) { mutableStateOf(false) }
    val alpha3D by animateFloatAsState(
        targetValue = if (is3DReady) 1f else 0f,
        animationSpec = tween(durationMillis = 250),
        label = "character3dCrossfade",
    )

    Box(
        modifier = modifier.size(size),
        contentAlignment = Alignment.Center,
    ) {
        Box(modifier = Modifier.fillMaxSize().alpha(1f - alpha3D)) {
            CoupleRemoteImage(
                assetKey = assetKey,
                placeholder = {},
            ) { remoteBitmap ->
                Image(
                    bitmap = remoteBitmap,
                    contentDescription = null,
                    contentScale = ContentScale.Fit,
                    modifier = Modifier.fillMaxSize(),
                )
            }
        }

        CoupleCharacter3DView(
            assetKey = assetKey,
            modifier = Modifier.fillMaxSize().alpha(alpha3D),
            onReady = { is3DReady = true },
        )
    }
}

@Composable
private fun FallbackFaceIcon(
    color: androidx.compose.ui.graphics.Color,
    size: Dp,
    modifier: Modifier = Modifier,
) {
    Canvas(modifier = modifier.size(size)) {
        val strokeWidth = (size.toPx() * 0.08f).coerceAtLeast(3f)
        drawCircle(
            color = color,
            radius = this.size.minDimension * 0.45f,
            style = Stroke(width = strokeWidth),
        )
        val eyeY = this.size.height * 0.42f
        val eyeRadius = this.size.minDimension * 0.06f
        drawCircle(color = color, radius = eyeRadius, center = Offset(this.size.width * 0.36f, eyeY))
        drawCircle(color = color, radius = eyeRadius, center = Offset(this.size.width * 0.64f, eyeY))
        drawArc(
            color = color,
            startAngle = 20f,
            sweepAngle = 140f,
            useCenter = false,
            topLeft = Offset(this.size.width * 0.32f, this.size.height * 0.46f),
            size =
                androidx.compose.ui.geometry
                    .Size(this.size.width * 0.36f, this.size.height * 0.24f),
            style = Stroke(width = strokeWidth, cap = StrokeCap.Round),
        )
    }
}
