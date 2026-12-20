package com.meonjaldan.couple.core.designsystem.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.generated.Tokens
import com.meonjaldan.couple.core.designsystem.rememberCoupleFontFamily

/** 명세: packages/design-tokens/components/SpeechBubble.md */
@Composable
fun SpeechBubble(
    message: String,
    ctaLabel: String,
    onCtaTap: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val bodyFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    Column(
        modifier = modifier,
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Row(
            modifier =
                Modifier
                    .shadow(
                        elevation = 6.dp,
                        shape = RoundedCornerShape(Tokens.radiusXl),
                        ambientColor = Tokens.colorShadowBubble,
                        spotColor = Tokens.colorShadowBubble,
                    ).clip(RoundedCornerShape(Tokens.radiusXl))
                    .background(Tokens.colorBgSurface)
                    .padding(horizontal = Tokens.spacingMd, vertical = Tokens.spacingCompact),
            horizontalArrangement = Arrangement.spacedBy(Tokens.spacingCompact),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                text = message,
                fontFamily = bodyFont,
                fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                fontSize = Tokens.fontSizeSubhead,
                color = Tokens.colorTextBubble,
                modifier = Modifier.weight(1f, fill = false),
            )

            Box(
                modifier =
                    Modifier
                        .clip(RoundedCornerShape(Tokens.radiusFull))
                        .background(Tokens.colorBgMuted)
                        .clickable(role = Role.Button, onClick = onCtaTap)
                        .padding(horizontal = Tokens.spacingCompact, vertical = Tokens.spacingXs),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = ctaLabel,
                    fontFamily = bodyFont,
                    fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                    fontSize = Tokens.fontSizeCaption,
                    color = Tokens.colorTextPrimary,
                    maxLines = 1,
                    softWrap = false,
                )
            }
        }

        Canvas(modifier = Modifier.size(width = Tokens.spacingCompact, height = Tokens.spacingSm)) {
            val tail =
                Path().apply {
                    moveTo(0f, 0f)
                    lineTo(size.width, 0f)
                    lineTo(size.width / 2f, size.height)
                    close()
                }
            drawPath(path = tail, color = Tokens.colorBgSurface)
        }
    }
}
