package com.meonjaldan.couple.core.designsystem.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.meonjaldan.couple.core.designsystem.R
import com.meonjaldan.couple.core.designsystem.generated.Tokens

/**
 * 캐릭터 에셋 키(`character_me`, `character_partner`)에 해당하는 번들 drawable 리소스를 표시한다.
 * 상대 프로필(`isPrimary == false`)은 `67×102` 둥근 카드(`radius 20`, `2px gray/900` 테두리, `bg/page` 배경)에
 * 얼굴 위쪽을 확대 크롭하여 표시한다.
 */
@Composable
fun CharacterAvatar(
    assetKey: String,
    size: Dp,
    modifier: Modifier = Modifier,
    isPrimary: Boolean = true,
) {
    val resId =
        remember(assetKey) {
            when (assetKey) {
                "character_me" -> R.drawable.character_me
                "character_partner" -> R.drawable.character_partner
                else -> 0
            }
        }

    if (!isPrimary) {
        val cardShape = RoundedCornerShape(Tokens.radiusXl)
        Box(
            modifier =
                modifier
                    .size(width = 67.dp, height = 102.dp)
                    .clip(cardShape)
                    .background(Tokens.colorBgPage)
                    .border(width = 2.dp, color = Tokens.colorGray900, shape = cardShape),
            contentAlignment = Alignment.TopCenter,
        ) {
            if (resId != 0) {
                Image(
                    painter = painterResource(id = resId),
                    contentDescription = null,
                    contentScale = ContentScale.Crop,
                    alignment = Alignment.TopCenter,
                    modifier =
                        Modifier
                            .fillMaxSize()
                            .offset(y = Tokens.spacingXs)
                            .graphicsLayer {
                                scaleX = 1.45f
                                scaleY = 1.45f
                                transformOrigin = TransformOrigin(0.5f, 0.1f)
                            },
                )
            } else {
                FallbackFaceIcon(
                    color = Tokens.colorIconSecondary,
                    size = 34.dp,
                    modifier = Modifier.align(Alignment.Center),
                )
            }
        }
        return
    }

    if (resId != 0) {
        Image(
            painter = painterResource(id = resId),
            contentDescription = null,
            contentScale = ContentScale.Fit,
            modifier = modifier.size(size),
        )
    } else {
        Box(
            modifier =
                modifier
                    .size(size)
                    .shadow(
                        elevation = 6.dp,
                        shape = CircleShape,
                        ambientColor = Tokens.colorShadowBubble,
                        spotColor = Tokens.colorShadowBubble,
                    ).background(
                        color = Tokens.colorBgSurface,
                        shape = CircleShape,
                    ),
            contentAlignment = Alignment.Center,
        ) {
            FallbackFaceIcon(
                color = Tokens.colorTextBubble,
                size = size * 0.44f,
            )
        }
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
