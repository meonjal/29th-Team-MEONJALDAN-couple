package com.meonjaldan.couple.core.designsystem.components

import androidx.annotation.DrawableRes
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.R
import com.meonjaldan.couple.core.designsystem.generated.Tokens
import com.meonjaldan.couple.core.designsystem.rememberCoupleFontFamily

/** 명세: packages/design-tokens/components/EmotionCallOverlay.md */
data class EmotionOption(
    val id: String,
    val label: String,
    @param:DrawableRes val iconRes: Int,
    val accessibilityLabel: String,
)

typealias EmotionCallOption = EmotionOption

@Composable
fun EmotionCallOverlay(
    partnerName: String,
    partnerAssetKey: String,
    elapsedText: String,
    subtitle: String,
    bubbleText: String?,
    options: List<EmotionOption>,
    selectedId: String?,
    highlightedId: String?,
    isSending: Boolean,
    onSelectOption: (EmotionOption) -> Unit,
    onClose: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val titleFont = rememberCoupleFontFamily(CoupleFontFamily.MemomentKkukkukk)
    val mediumFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    val regularFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardRegular)

    Column(
        modifier =
            modifier
                .fillMaxSize()
                .background(Tokens.colorBgCallOverlay)
                .clickable(
                    interactionSource = remember { MutableInteractionSource() },
                    indication = null,
                    onClick = {},
                ).statusBarsPadding()
                .navigationBarsPadding(),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Column(
            modifier = Modifier.padding(top = Tokens.spacingXl, start = Tokens.spacingLg, end = Tokens.spacingLg),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
            ) {
                Box(
                    modifier =
                        Modifier
                            .size(8.dp)
                            .background(Tokens.colorStatusSuccess, CircleShape),
                )
                Text(
                    text = elapsedText,
                    fontFamily = mediumFont,
                    fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                    fontSize = Tokens.fontSizeLabel,
                    color = Tokens.colorTextInverse,
                )
            }

            Text(
                text = "$partnerName♥",
                fontFamily = titleFont,
                fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
                fontSize = Tokens.fontSizeTitle,
                color = Tokens.colorTextInverse,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )

            Text(
                text = subtitle,
                fontFamily = regularFont,
                fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                fontSize = Tokens.fontSizeSubhead,
                color = Tokens.colorTextInverse,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }

        Spacer(modifier = Modifier.weight(1f))

        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(Tokens.spacingCompact),
        ) {
            if (bubbleText != null) {
                SpeechBubble(
                    message = bubbleText,
                    modifier = Modifier.padding(horizontal = Tokens.spacingMl),
                )
            }

            CharacterAvatar(
                assetKey = partnerAssetKey,
                size = 240.dp,
                isPrimary = true,
            )
        }

        Spacer(modifier = Modifier.weight(1f))

        Row(
            modifier = Modifier.fillMaxWidth().padding(horizontal = Tokens.spacingMd),
            horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
        ) {
            options.forEach { option ->
                val isSelected = option.id == selectedId
                val isHighlighted = option.id == highlightedId
                val bgColor = if (isSelected) Tokens.colorBgCallButtonSelected else Tokens.colorBgCallButton
                val borderColor =
                    when {
                        isSelected -> Tokens.colorBorderSuccess
                        isHighlighted -> Tokens.colorBorderBrand
                        else -> Color.Transparent
                    }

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
                                .background(bgColor)
                                .then(
                                    if (isSelected || isHighlighted) {
                                        Modifier.border(2.dp, borderColor, CircleShape)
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
                        fontFamily = mediumFont,
                        fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                        fontSize = Tokens.fontSizeCaption,
                        color = if (isSelected) Tokens.colorStatusSuccess else Tokens.colorTextInverse,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
            }
        }

        Spacer(modifier = Modifier.size(Tokens.spacingLg))

        Box(
            modifier =
                Modifier
                    .padding(bottom = Tokens.spacingXl)
                    .size(56.dp)
                    .clip(CircleShape)
                    .background(Tokens.colorStatusDanger)
                    .clearAndSetSemantics {
                        contentDescription = "감정 통화 닫기"
                        role = Role.Button
                    }.clickable(role = Role.Button, onClick = onClose),
            contentAlignment = Alignment.Center,
        ) {
            Icon(
                painter = painterResource(R.drawable.ic_close),
                contentDescription = null,
                tint = Tokens.colorIconInverse,
                modifier = Modifier.size(24.dp),
            )
        }
    }
}
