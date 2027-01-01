package com.meonjaldan.couple.core.designsystem.components

import androidx.annotation.DrawableRes
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.LineBreak
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.generated.Tokens
import com.meonjaldan.couple.core.designsystem.rememberCoupleFontFamily

/** 명세: packages/design-tokens/components/RecordSheet.md */
data class RecordSheetQuestion(
    val number: Int,
    val status: String,
    val content: String,
    val actionTitle: String,
    val actionStyle: ActionStyle,
) {
    enum class ActionStyle { Primary, Secondary }
}

sealed interface RecordSheetQuestionState {
    data object Loading : RecordSheetQuestionState

    data class Loaded(
        val question: RecordSheetQuestion,
    ) : RecordSheetQuestionState

    data object Hidden : RecordSheetQuestionState
}

data class RecordSheetItem(
    val id: String,
    val title: String,
    @param:DrawableRes val iconRes: Int,
    val iconSize: Dp,
    val accessibilityLabel: String,
)

@Composable
fun RecordSheet(
    question: RecordSheetQuestionState,
    items: List<RecordSheetItem>,
    onQuestionAction: () -> Unit,
    onSelectItem: (RecordSheetItem) -> Unit,
    modifier: Modifier = Modifier,
) {
    val titleFont = rememberCoupleFontFamily(CoupleFontFamily.MemomentKkukkukk)
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val mediumFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)

    Column(
        modifier =
            modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(topStart = Tokens.radiusXxl, topEnd = Tokens.radiusXxl))
                .background(Tokens.colorBgSurface)
                .navigationBarsPadding()
                .padding(
                    start = Tokens.spacingMd,
                    end = Tokens.spacingMd,
                    top = Tokens.spacingCompact,
                    bottom = Tokens.spacingXxl,
                ),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(Tokens.spacingLg),
    ) {
        Box(
            modifier =
                Modifier
                    .size(width = 36.dp, height = 4.dp)
                    .clip(RoundedCornerShape(Tokens.radiusFull))
                    .background(Tokens.colorBgMuted),
        )

        Column(modifier = Modifier.fillMaxWidth()) {
            Text(
                text = "오늘은 뭘 남겨볼까요?",
                fontFamily = titleFont,
                fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
                fontSize = Tokens.fontSizeHeading,
                lineHeight = 28.sp,
                color = Tokens.colorTextTitle,
                modifier = Modifier.padding(bottom = Tokens.spacingCompact).semantics { heading() },
            )
            QuestionCard(question = question, onAction = onQuestionAction)
        }

        Column(
            modifier = Modifier.fillMaxWidth(),
            verticalArrangement = Arrangement.spacedBy(Tokens.spacingMd),
        ) {
            Text(
                text = "자유롭게 남기기",
                fontFamily = semiBoldFont,
                fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                fontSize = Tokens.fontSizeSubhead,
                lineHeight = 20.sp,
                color = Tokens.colorTextSecondary,
            )
            Row(modifier = Modifier.fillMaxWidth()) {
                items.forEach { item ->
                    Column(
                        modifier =
                            Modifier
                                .weight(1f)
                                .clickable(role = Role.Button) { onSelectItem(item) }
                                .clearAndSetSemantics {
                                    contentDescription = item.accessibilityLabel
                                    role = Role.Button
                                },
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
                    ) {
                        Box(
                            modifier = Modifier.size(64.dp).clip(CircleShape).background(Tokens.colorBgPage),
                            contentAlignment = Alignment.Center,
                        ) {
                            Icon(
                                painter = painterResource(id = item.iconRes),
                                contentDescription = null,
                                tint = Tokens.colorIconPrimary,
                                modifier = Modifier.size(item.iconSize),
                            )
                        }
                        Text(
                            text = item.title,
                            fontFamily = mediumFont,
                            fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                            fontSize = Tokens.fontSizeSubhead,
                            lineHeight = 20.sp,
                            color = Tokens.colorTextPrimary,
                            maxLines = 1,
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun QuestionCard(
    question: RecordSheetQuestionState,
    onAction: () -> Unit,
) {
    val shape =
        remember {
            WobblyRoundedRectShape(
                cornerRadius = Tokens.radiusXl,
                amplitude = 1.dp,
                wavelength = 6.5.dp,
                seed = 4.1f,
            )
        }
    val cardModifier =
        Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(Tokens.colorBgSurface)
            .border(width = 2.dp, color = Tokens.colorBorderBrand, shape = shape)
            .padding(Tokens.spacingMd)

    when (question) {
        RecordSheetQuestionState.Hidden -> {
            Unit
        }

        RecordSheetQuestionState.Loading -> {
            Column(
                modifier = cardModifier.clearAndSetSemantics { contentDescription = "오늘의 질문을 불러오는 중" },
                verticalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
            ) {
                SkeletonBar(width = 160.dp, height = 20.dp)
                SkeletonBar(width = 220.dp, height = 24.dp)
            }
        }

        is RecordSheetQuestionState.Loaded -> {
            LoadedQuestion(question.question, onAction, cardModifier)
        }
    }
}

@Composable
private fun LoadedQuestion(
    card: RecordSheetQuestion,
    onAction: () -> Unit,
    modifier: Modifier,
) {
    val numberFont = rememberCoupleFontFamily(CoupleFontFamily.GaeguBold)
    val regularFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardRegular)
    val contentFont = rememberCoupleFontFamily(CoupleFontFamily.MemomentKkukkukk)
    val buttonFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val primary = card.actionStyle == RecordSheetQuestion.ActionStyle.Primary

    Row(
        modifier = modifier,
        verticalAlignment = Alignment.Bottom,
        horizontalArrangement = Arrangement.spacedBy(Tokens.spacingCompact),
    ) {
        Column(
            modifier = Modifier.weight(1f),
            verticalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
            ) {
                Text(
                    text = "#${card.number}",
                    fontFamily = numberFont,
                    fontWeight = CoupleFontFamily.GaeguBold.defaultWeight,
                    fontSize = Tokens.fontSizeBody,
                    lineHeight = 24.sp,
                    color = Tokens.colorTextBrand,
                )
                Text(
                    text = card.status,
                    fontFamily = regularFont,
                    fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                    fontSize = Tokens.fontSizeSubhead,
                    lineHeight = 20.sp,
                    color = Tokens.colorTextSecondary,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
            }
            Text(
                text = card.content,
                fontFamily = contentFont,
                fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
                fontSize = Tokens.fontSizeSubtitle,
                lineHeight = 26.sp,
                color = Tokens.colorTextPrimary,
                style = TextStyle(lineBreak = LineBreak.Heading),
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
            )
        }

        Box(
            modifier =
                Modifier
                    .defaultMinSize(minHeight = 36.dp)
                    .clip(RoundedCornerShape(Tokens.radiusFull))
                    .background(if (primary) Tokens.colorBgInverse else Tokens.colorBgMuted)
                    .clickable(role = Role.Button, onClick = onAction)
                    .padding(horizontal = Tokens.spacingMd, vertical = Tokens.spacingSm),
            contentAlignment = Alignment.Center,
        ) {
            Text(
                text = card.actionTitle,
                fontFamily = buttonFont,
                fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                fontSize = Tokens.fontSizeSubhead,
                lineHeight = 20.sp,
                color = if (primary) Tokens.colorTextInverse else Tokens.colorTextSecondary,
                maxLines = 1,
                softWrap = false,
            )
        }
    }
}

@Composable
private fun SkeletonBar(
    width: Dp,
    height: Dp,
) {
    Box(
        modifier =
            Modifier
                .width(width)
                .height(height)
                .clip(RoundedCornerShape(Tokens.radiusFull))
                .background(Tokens.colorBgMuted),
    )
}
