package com.meonjaldan.couple.core.designsystem.components

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.generated.Tokens
import com.meonjaldan.couple.core.designsystem.rememberCoupleFontFamily

/** 명세: packages/design-tokens/components/EmotionReplySheet.md */
typealias EmotionReplyOption = EmotionOption

@Composable
fun EmotionReplySheet(
    title: String,
    options: List<EmotionOption>,
    highlightedId: String?,
    isSending: Boolean,
    onSelectOption: (EmotionOption) -> Unit,
    modifier: Modifier = Modifier,
) {
    val headingFont = rememberCoupleFontFamily(CoupleFontFamily.MemomentKkukkukk)
    val labelFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    val sheetShape = RoundedCornerShape(topStart = Tokens.radiusXxl, topEnd = Tokens.radiusXxl)

    Column(
        modifier =
            modifier
                .fillMaxWidth()
                .clip(sheetShape)
                .background(Tokens.colorBgSurface)
                .clickable(
                    interactionSource = remember { MutableInteractionSource() },
                    indication = null,
                    onClick = {},
                ).navigationBarsPadding()
                .padding(
                    top = Tokens.spacingCompact,
                    start = Tokens.spacingMd,
                    end = Tokens.spacingMd,
                    bottom = Tokens.spacingXxl,
                ),
        verticalArrangement = Arrangement.spacedBy(Tokens.spacingLg),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Box(
            modifier =
                Modifier
                    .size(width = 36.dp, height = 4.dp)
                    .background(Tokens.colorBgMuted, RoundedCornerShape(Tokens.radiusFull)),
        )

        Text(
            text = title,
            fontFamily = headingFont,
            fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
            fontSize = Tokens.fontSizeHeading,
            color = Tokens.colorTextTitle,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
            modifier = Modifier.fillMaxWidth().semantics { heading() },
        )

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
        ) {
            options.forEach { option ->
                val isHighlighted = option.id == highlightedId
                Column(
                    modifier =
                        Modifier
                            .weight(1f)
                            .alpha(if (isSending) 0.6f else 1f)
                            .clearAndSetSemantics {
                                contentDescription = option.accessibilityLabel
                                role = Role.Button
                            }.clickable(enabled = !isSending, role = Role.Button) {
                                onSelectOption(option)
                            },
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
                ) {
                    Box(
                        modifier =
                            Modifier
                                .size(64.dp)
                                .clip(CircleShape)
                                .background(Tokens.colorBgPage)
                                .then(
                                    if (isHighlighted) {
                                        Modifier.border(2.dp, Tokens.colorBorderBrand, CircleShape)
                                    } else {
                                        Modifier
                                    },
                                ),
                        contentAlignment = Alignment.Center,
                    ) {
                        Image(
                            painter = painterResource(option.iconRes),
                            contentDescription = null,
                            modifier = Modifier.size(32.dp),
                        )
                    }

                    Text(
                        text = option.label,
                        fontFamily = labelFont,
                        fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                        fontSize = Tokens.fontSizeLabel,
                        color = if (isHighlighted) Tokens.colorTextBrand else Tokens.colorTextPrimary,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
            }
        }
    }
}
