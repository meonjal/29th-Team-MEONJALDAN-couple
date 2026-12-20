package com.meonjaldan.couple.core.designsystem.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.meonjaldan.couple.core.designsystem.R
import com.meonjaldan.couple.core.designsystem.generated.Tokens

/**
 * 캐릭터 에셋 키(`character_me`, `character_partner`)에 해당하는 번들 drawable 리소스를 표시한다.
 * 알 수 없는 키가 전달될 때는 디자인 토큰 기반 벡터 플레이스홀더를 표시한다.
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
                        color = if (isPrimary) Tokens.colorBgSurface else Tokens.colorBgMuted,
                        shape = CircleShape,
                    ),
            contentAlignment = Alignment.Center,
        ) {
            val iconColor = if (isPrimary) Tokens.colorTextBubble else Tokens.colorIconSecondary
            Canvas(modifier = Modifier.size(size * 0.44f)) {
                val strokeWidth = (size.toPx() * 0.035f).coerceAtLeast(3f)
                // Face outline
                drawCircle(
                    color = iconColor,
                    radius = this.size.minDimension * 0.45f,
                    style = Stroke(width = strokeWidth),
                )
                // Eyes
                val eyeY = this.size.height * 0.42f
                val eyeRadius = this.size.minDimension * 0.06f
                drawCircle(color = iconColor, radius = eyeRadius, center = Offset(this.size.width * 0.36f, eyeY))
                drawCircle(color = iconColor, radius = eyeRadius, center = Offset(this.size.width * 0.64f, eyeY))
                // Smile arc
                drawArc(
                    color = iconColor,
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
    }
}
