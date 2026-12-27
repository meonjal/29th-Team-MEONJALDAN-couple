package com.meonjaldan.couple.core.designsystem.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.generated.Tokens
import com.meonjaldan.couple.core.designsystem.rememberCoupleFontFamily

/** 명세: packages/design-tokens/components/SpeechBubble.md */
@Composable
fun SpeechBubble(
    message: String,
    ctaLabel: String? = null,
    onCtaTap: (() -> Unit)? = null,
    modifier: Modifier = Modifier,
    ctaEnabled: Boolean = true,
) {
    val messageFont = rememberCoupleFontFamily(CoupleFontFamily.GaeguBold)
    val ctaFont = rememberCoupleFontFamily(CoupleFontFamily.MemomentKkukkukk)
    val pillShape = RoundedCornerShape(Tokens.radiusFull)
    val ctaShape =
        remember {
            WobblyRoundedRectShape(
                cornerRadius = Tokens.radiusFull,
                amplitude = 0.65.dp,
                wavelength = 5.5.dp,
                seed = 2.7f,
            )
        }

    Column(
        modifier = modifier,
        horizontalAlignment = Alignment.Start,
    ) {
        Row(
            modifier =
                Modifier
                    .defaultMinSize(minHeight = 34.dp)
                    .shadow(
                        elevation = 4.dp,
                        shape = pillShape,
                        ambientColor = Tokens.colorShadowBubble,
                        spotColor = Tokens.colorShadowBubble,
                    ).clip(pillShape)
                    .background(Tokens.colorBgSurface)
                    .padding(Tokens.spacingXs),
            horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                text = message,
                fontFamily = messageFont,
                fontWeight = CoupleFontFamily.GaeguBold.defaultWeight,
                fontSize = Tokens.fontSizeBody,
                color = Tokens.colorTextBubble,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                modifier =
                    Modifier
                        .padding(
                            start = Tokens.spacingSm,
                            end = if (ctaLabel == null) Tokens.spacingSm else 0.dp,
                        ).weight(1f, fill = false),
            )

            if (ctaLabel != null) {
                val ctaModifier =
                    Modifier
                        .defaultMinSize(minWidth = 45.dp, minHeight = 26.dp)
                        .clip(ctaShape)
                        .background(Tokens.colorBgInverse)
                        .border(width = 1.dp, color = Tokens.colorBgInverse, shape = ctaShape)
                        .let { base ->
                            if (ctaEnabled && onCtaTap != null) {
                                base.clickable(role = Role.Button, onClick = onCtaTap)
                            } else {
                                base
                            }
                        }.padding(horizontal = Tokens.spacingCompact, vertical = Tokens.spacingXs)

                Box(
                    modifier = ctaModifier,
                    contentAlignment = Alignment.Center,
                ) {
                    Text(
                        text = ctaLabel,
                        fontFamily = ctaFont,
                        fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
                        fontSize = Tokens.fontSizeLabel,
                        color = Tokens.colorTextInverse,
                        maxLines = 1,
                        softWrap = false,
                    )
                }
            }
        }

        Row(
            modifier = Modifier.padding(start = Tokens.spacingMl, top = Tokens.spacingXs),
            verticalAlignment = Alignment.Bottom,
            horizontalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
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
