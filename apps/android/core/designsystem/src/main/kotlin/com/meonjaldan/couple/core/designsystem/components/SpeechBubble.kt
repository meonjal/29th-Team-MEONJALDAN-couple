package com.meonjaldan.couple.core.designsystem.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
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
    val messageFont = rememberCoupleFontFamily(CoupleFontFamily.GaeguBold)
    val ctaFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    val ctaShape = RoundedCornerShape(Tokens.radiusFull)

    Column(
        modifier = modifier,
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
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
                fontFamily = messageFont,
                fontWeight = CoupleFontFamily.GaeguBold.defaultWeight,
                fontSize = Tokens.fontSizeSubhead,
                color = Tokens.colorTextBubble,
                modifier = Modifier.weight(1f, fill = false),
            )

            Box(
                modifier =
                    Modifier
                        .clip(ctaShape)
                        .background(Tokens.colorBgInverse)
                        .border(width = 1.dp, color = Tokens.colorGray900, shape = ctaShape)
                        .clickable(role = Role.Button, onClick = onCtaTap)
                        .padding(horizontal = Tokens.spacingCompact, vertical = Tokens.spacingXs),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = ctaLabel,
                    fontFamily = ctaFont,
                    fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                    fontSize = Tokens.fontSizeCaption,
                    color = Tokens.colorTextInverse,
                    maxLines = 1,
                    softWrap = false,
                )
            }
        }

        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
        ) {
            Box(
                modifier =
                    Modifier
                        .size(8.dp)
                        .shadow(
                            elevation = 4.dp,
                            shape = CircleShape,
                            ambientColor = Tokens.colorShadowBubble,
                            spotColor = Tokens.colorShadowBubble,
                        ).background(Tokens.colorBgSurface, CircleShape),
            )
            Box(
                modifier =
                    Modifier
                        .size(5.dp)
                        .shadow(
                            elevation = 4.dp,
                            shape = CircleShape,
                            ambientColor = Tokens.colorShadowBubble,
                            spotColor = Tokens.colorShadowBubble,
                        ).background(Tokens.colorBgSurface, CircleShape),
            )
        }
    }
}
