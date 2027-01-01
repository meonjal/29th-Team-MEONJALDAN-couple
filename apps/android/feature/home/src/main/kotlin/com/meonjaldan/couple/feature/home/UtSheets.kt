package com.meonjaldan.couple.feature.home

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.LineBreak
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.R
import com.meonjaldan.couple.core.designsystem.components.CharacterAvatar
import com.meonjaldan.couple.core.designsystem.components.CoupleButton
import com.meonjaldan.couple.core.designsystem.components.CoupleButtonVariant
import com.meonjaldan.couple.core.designsystem.components.WobblyRoundedRectShape
import com.meonjaldan.couple.core.designsystem.generated.Tokens
import com.meonjaldan.couple.core.designsystem.rememberCoupleFontFamily

/**
 * 미션 2·4: 수지(또는 내) 기록 상세 바텀시트.
 * 하단에 '오늘의 질문도 답하러 가기' 버튼이 있어 자연스럽게 미션 2로 이어진다.
 */
@Composable
fun UtRecordDetailSheet(
    record: UtDiaryRecord,
    hasAnsweredTodayQuestion: Boolean,
    onGoToTodayQuestion: () -> Unit,
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val titleFont = rememberCoupleFontFamily(CoupleFontFamily.MemomentKkukkukk)
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val regularFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardRegular)

    UtSheetContainer(
        title = if (record.isMine) "내가 남긴 기록" else "${record.authorName}의 기록",
        onDismiss = onDismiss,
        modifier = modifier,
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
        ) {
            RecordCategoryBadge(category = record.category)
            Text(
                text = record.timestampLabel,
                fontFamily = regularFont,
                fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                fontSize = Tokens.fontSizeCaption,
                color = Tokens.colorTextSecondary,
            )
        }

        if (record.photoResIds.isNotEmpty()) {
            if (record.photoResIds.size == 1) {
                Image(
                    painter = painterResource(id = record.photoResIds.first()),
                    contentDescription = record.title,
                    contentScale = ContentScale.Crop,
                    modifier =
                        Modifier
                            .fillMaxWidth()
                            .height(200.dp)
                            .clip(RoundedCornerShape(Tokens.radiusXl)),
                )
            } else {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
                ) {
                    record.photoResIds.take(3).forEach { resId ->
                        Image(
                            painter = painterResource(id = resId),
                            contentDescription = record.title,
                            contentScale = ContentScale.Crop,
                            modifier =
                                Modifier
                                    .weight(1f)
                                    .height(148.dp)
                                    .clip(RoundedCornerShape(Tokens.radiusLg)),
                        )
                    }
                }
            }
        } else if (record.voiceDuration != null) {
            Row(
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(Tokens.radiusLg))
                        .background(Tokens.colorBgPage)
                        .padding(Tokens.spacingMd),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(Tokens.spacingCompact),
            ) {
                Box(
                    modifier = Modifier.size(12.dp).clip(CircleShape).background(Tokens.colorBorderBrand),
                )
                Text(
                    text = "음성 메시지 재생 (${record.voiceDuration})",
                    fontFamily = semiBoldFont,
                    fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                    fontSize = Tokens.fontSizeSubhead,
                    color = Tokens.colorTextPrimary,
                )
            }
        }

        Text(
            text = record.body,
            fontFamily = titleFont,
            fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
            fontSize = Tokens.fontSizeHeading,
            lineHeight = 28.sp,
            color = Tokens.colorTextPrimary,
            modifier = Modifier.fillMaxWidth(),
        )

        if (record.emotionTags.isNotEmpty()) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
            ) {
                record.emotionTags.forEach { tag ->
                    Box(
                        modifier =
                            Modifier
                                .clip(RoundedCornerShape(Tokens.radiusFull))
                                .background(Tokens.colorSkyAlpha25)
                                .padding(horizontal = Tokens.spacingCompact, vertical = Tokens.spacingXs),
                    ) {
                        Text(
                            text = "#$tag",
                            fontFamily = semiBoldFont,
                            fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                            fontSize = Tokens.fontSizeCaption,
                            color = Tokens.colorTextBrand,
                        )
                    }
                }
            }
        }

        CoupleButton(
            text = if (hasAnsweredTodayQuestion) "오늘의 질문 답변 보러가기" else "오늘의 질문도 답하러 가기",
            onClick = onGoToTodayQuestion,
        )
    }
}

/**
 * 미션 2: 오늘의 질문 입력 화면 (Figma 209:984).
 */
@Composable
fun TodayQuestionAnswerScreen(
    question: TodayQuestion,
    partnerName: String,
    onSubmitAnswer: (String, Boolean) -> Unit,
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val mediumFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    val regularFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardRegular)

    var answerText by remember(question.number) { mutableStateOf("") }
    var isPhotoAttached by remember(question.number) { mutableStateOf(false) }
    var isVideoSelected by remember(question.number) { mutableStateOf(false) }
    val canSubmit = answerText.isNotBlank()

    Column(
        modifier =
            modifier
                .fillMaxSize()
                .background(Tokens.colorBgPage)
                .statusBarsPadding()
                .navigationBarsPadding()
                .imePadding(),
    ) {
        UtModalTopBar(
            title = "오늘의 질문",
            onBack = onDismiss,
        )

        Column(
            modifier =
                Modifier
                    .weight(1f)
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = Tokens.spacingMl, vertical = Tokens.spacingSm),
            verticalArrangement = Arrangement.spacedBy(14.dp), // tokens-ignore: Figma 시안 고유 수치
        ) {
            TodayQuestionHeaderCard(question = question)

            // 흰 배너: 파란 자물쇠 아이콘 + 안내 문구
            Row(
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(Tokens.radiusLg))
                        .background(Tokens.colorBgSurface)
                        .padding(horizontal = Tokens.spacingMd, vertical = 14.dp), // tokens-ignore: Figma 시안 고유 수치
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(10.dp), // tokens-ignore: Figma 시안 고유 수치
            ) {
                BlueLockIcon(modifier = Modifier.size(20.dp))
                Text(
                    text = "${partnerName}가 먼저 답했어! 내 답을 남기면 바로 볼 수 있어요",
                    fontFamily = mediumFont,
                    fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                    fontSize = Tokens.fontSizeLabel,
                    lineHeight = 18.sp,
                    color = Tokens.colorTextPrimary,
                )
            }

            // 흰 입력 카드
            Column(
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(Tokens.radiusXl))
                        .background(Tokens.colorBgSurface)
                        .padding(Tokens.spacingMd),
                verticalArrangement = Arrangement.spacedBy(14.dp), // tokens-ignore: Figma 시안 고유 수치
            ) {
                Box(
                    modifier = Modifier.fillMaxWidth().height(136.dp),
                ) {
                    if (answerText.isEmpty()) {
                        Text(
                            text = "솔직하게 적어주세요! 남기는 순간 둘 다 공개돼요.",
                            fontFamily = regularFont,
                            fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                            fontSize = 15.sp, // tokens-ignore: Figma 시안 고유 수치
                            lineHeight = 22.sp,
                            color = Tokens.colorIconSecondary,
                        )
                    }
                    BasicTextField(
                        value = answerText,
                        onValueChange = { next ->
                            if (next.length <= 100) {
                                answerText = next
                            }
                        },
                        textStyle =
                            TextStyle(
                                fontFamily = regularFont,
                                fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                                fontSize = 15.sp, // tokens-ignore: Figma 시안 고유 수치
                                lineHeight = 22.sp,
                                color = Tokens.colorTextPrimary,
                            ),
                        cursorBrush = SolidColor(Tokens.colorBorderBrand),
                        modifier = Modifier.fillMaxSize(),
                    )
                }

                if (isPhotoAttached) {
                    Box(
                        modifier = Modifier.size(width = 112.dp, height = 84.dp),
                    ) {
                        Image(
                            painter = painterResource(id = R.drawable.ut_date),
                            contentDescription = "첨부된 사진",
                            contentScale = ContentScale.Crop,
                            modifier =
                                Modifier
                                    .fillMaxSize()
                                    .clip(RoundedCornerShape(Tokens.radiusMd)),
                        )
                        Box(
                            modifier =
                                Modifier
                                    .align(Alignment.TopEnd)
                                    .padding(6.dp) // tokens-ignore: Figma 시안 고유 수치
                                    .size(22.dp)
                                    .clip(CircleShape)
                                    .background(Tokens.colorBgInverse)
                                    .clickable(role = Role.Button) { isPhotoAttached = false },
                            contentAlignment = Alignment.Center,
                        ) {
                            Icon(
                                painter = painterResource(id = R.drawable.ic_close),
                                contentDescription = "사진 삭제",
                                tint = Tokens.colorIconInverse,
                                modifier = Modifier.size(11.dp),
                            )
                        }
                    }
                }

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Row(horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm)) {
                        MediaAttachChip(
                            label = "사진",
                            isSelected = isPhotoAttached,
                            onClick = { isPhotoAttached = !isPhotoAttached },
                        )
                        MediaAttachChip(
                            label = "영상",
                            isSelected = isVideoSelected,
                            onClick = { isVideoSelected = !isVideoSelected },
                        )
                    }

                    Spacer(modifier = Modifier.weight(1f))

                    Text(
                        text = "${answerText.length}/100",
                        fontFamily = regularFont,
                        fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                        fontSize = Tokens.fontSizeCaption,
                        color = Tokens.colorTextSecondary,
                    )
                }
            }
        }

        // 하단 풀와이드 검정 "답변 남기기" 버튼
        Box(
            modifier =
                Modifier
                    .fillMaxWidth()
                    .padding(horizontal = Tokens.spacingMl, vertical = Tokens.spacingCompact),
        ) {
            Box(
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .height(52.dp)
                        .clip(RoundedCornerShape(14.dp)) // tokens-ignore: Figma 시안 고유 수치
                        .background(if (canSubmit) Tokens.colorBgInverse else Tokens.colorBgDisabled)
                        .clickable(enabled = canSubmit, role = Role.Button) {
                            onSubmitAnswer(answerText.trim(), isPhotoAttached)
                        },
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = "답변 남기기",
                    fontFamily = semiBoldFont,
                    fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                    fontSize = Tokens.fontSizeBody,
                    color = Tokens.colorTextInverse,
                )
            }
        }
    }
}

/**
 * 미션 2: 둘 다 답함 / 수지 답변 공개 화면 (Figma 244:1670).
 */
@Composable
fun TodayQuestionRevealScreen(
    question: TodayQuestion,
    myName: String,
    partnerName: String,
    myAnswer: String,
    myAnswerHasPhoto: Boolean,
    partnerAnswer: String,
    selectedReactions: Set<String>,
    comments: List<UtQuestionComment>,
    onToggleReaction: (String) -> Unit,
    onSubmitComment: (String) -> Unit,
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val mediumFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    val regularFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardRegular)
    var commentDraft by remember { mutableStateOf("") }

    Column(
        modifier =
            modifier
                .fillMaxSize()
                .background(Tokens.colorBgPage)
                .statusBarsPadding()
                .navigationBarsPadding()
                .imePadding(),
    ) {
        UtModalTopBar(
            title = "오늘의 질문",
            onBack = onDismiss,
        )

        Column(
            modifier =
                Modifier
                    .weight(1f)
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = Tokens.spacingMl, vertical = Tokens.spacingSm),
            verticalArrangement = Arrangement.spacedBy(14.dp), // tokens-ignore: Figma 시안 고유 수치
        ) {
            TodayQuestionHeaderCard(question = question)

            // 흰 배너: 파란 말풍선 아이콘 + "둘 다 답했어요! 기록 탭에 오늘 일기로 저장됐어요"
            Row(
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(Tokens.radiusLg))
                        .background(Tokens.colorBgSurface)
                        .padding(horizontal = Tokens.spacingMd, vertical = 14.dp), // tokens-ignore: Figma 시안 고유 수치
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(10.dp), // tokens-ignore: Figma 시안 고유 수치
            ) {
                BlueSpeechBubbleIcon(modifier = Modifier.size(20.dp))
                Text(
                    text = "둘 다 답했어요! 기록 탭에 오늘 일기로 저장됐어요",
                    fontFamily = mediumFont,
                    fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                    fontSize = Tokens.fontSizeLabel,
                    lineHeight = 18.sp,
                    color = Tokens.colorTextPrimary,
                )
            }

            // 짱구 (나) · 방금 카드
            Column(
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(Tokens.radiusXl))
                        .background(Tokens.colorBgSurface)
                        .padding(Tokens.spacingMd),
                verticalArrangement = Arrangement.spacedBy(Tokens.spacingCompact),
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp), // tokens-ignore: Figma 시안 고유 수치
                ) {
                    Box(
                        modifier =
                            Modifier
                                .size(10.dp)
                                .clip(CircleShape)
                                .background(Tokens.colorBgInverse),
                    )
                    Text(
                        text = "$myName (나)",
                        fontFamily = semiBoldFont,
                        fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                        fontSize = Tokens.fontSizeSubhead,
                        color = Tokens.colorTextPrimary,
                    )
                    Text(
                        text = "· 방금",
                        fontFamily = regularFont,
                        fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                        fontSize = Tokens.fontSizeCaption,
                        color = Tokens.colorTextSecondary,
                    )
                }

                Text(
                    text = myAnswer,
                    fontFamily = regularFont,
                    fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                    fontSize = 15.sp, // tokens-ignore: Figma 시안 고유 수치
                    lineHeight = 22.sp,
                    color = Tokens.colorTextPrimary,
                )

                if (myAnswerHasPhoto) {
                    Image(
                        painter = painterResource(id = R.drawable.ut_date),
                        contentDescription = "$myName 답변 사진",
                        contentScale = ContentScale.Crop,
                        modifier =
                            Modifier
                                .fillMaxWidth()
                                .height(164.dp)
                                .clip(RoundedCornerShape(Tokens.radiusMd)),
                    )
                }
            }

            // 수지 · 30분 전 카드
            Column(
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(Tokens.radiusXl))
                        .background(Tokens.colorBgSurface)
                        .padding(Tokens.spacingMd),
                verticalArrangement = Arrangement.spacedBy(Tokens.spacingCompact),
            ) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp), // tokens-ignore: Figma 시안 고유 수치
                ) {
                    Box(
                        modifier =
                            Modifier
                                .size(10.dp)
                                .clip(CircleShape)
                                .background(Tokens.colorBorderBrand),
                    )
                    Text(
                        text = partnerName,
                        fontFamily = semiBoldFont,
                        fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                        fontSize = Tokens.fontSizeSubhead,
                        color = Tokens.colorTextPrimary,
                    )
                    Text(
                        text = "· 30분 전",
                        fontFamily = regularFont,
                        fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                        fontSize = Tokens.fontSizeCaption,
                        color = Tokens.colorTextSecondary,
                    )
                }

                Text(
                    text = partnerAnswer,
                    fontFamily = regularFont,
                    fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                    fontSize = 15.sp, // tokens-ignore: Figma 시안 고유 수치
                    lineHeight = 22.sp,
                    color = Tokens.colorTextPrimary,
                )

                Image(
                    painter = painterResource(id = R.drawable.ut_sheep),
                    contentDescription = "$partnerName 답변 사진",
                    contentScale = ContentScale.Crop,
                    modifier =
                        Modifier
                            .fillMaxWidth()
                            .height(164.dp)
                            .clip(RoundedCornerShape(Tokens.radiusMd)),
                )

                // 감정 반응 칩 5개
                Row(
                    modifier = Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
                ) {
                    UtSampleData.reactionChips.forEach { chip ->
                        val isSelected = selectedReactions.contains(chip)
                        Box(
                            modifier =
                                Modifier
                                    .clip(RoundedCornerShape(Tokens.radiusFull))
                                    .background(if (isSelected) Tokens.colorBgInverse else Tokens.colorBgPage)
                                    .clickable(role = Role.Button) { onToggleReaction(chip) }
                                    // tokens-ignore: Figma 시안 고유 수치
                                    .padding(horizontal = Tokens.spacingCompact, vertical = 7.dp),
                        ) {
                            Text(
                                text = chip,
                                fontFamily = if (isSelected) semiBoldFont else mediumFont,
                                fontWeight =
                                    if (isSelected) {
                                        CoupleFontFamily.PretendardSemiBold.defaultWeight
                                    } else {
                                        CoupleFontFamily.PretendardMedium.defaultWeight
                                    },
                                fontSize = Tokens.fontSizeLabel,
                                color = if (isSelected) Tokens.colorTextInverse else Tokens.colorTextPrimary,
                            )
                        }
                    }
                }
            }

            // 전송된 한마디 댓글 목록
            if (comments.isNotEmpty()) {
                Column(
                    modifier = Modifier.fillMaxWidth(),
                    verticalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
                ) {
                    comments.forEach { comment ->
                        Column(
                            modifier =
                                Modifier
                                    .fillMaxWidth()
                                    .clip(RoundedCornerShape(14.dp)) // tokens-ignore: Figma 시안 고유 수치
                                    .background(Tokens.colorBgSurface)
                                    .padding(horizontal = 14.dp, vertical = 10.dp), // tokens-ignore: Figma 시안 고유 수치
                            verticalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
                        ) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(6.dp), // tokens-ignore: Figma 시안 고유 수치
                            ) {
                                Text(
                                    text = comment.authorName,
                                    fontFamily = semiBoldFont,
                                    fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                                    fontSize = Tokens.fontSizeCaption,
                                    color = Tokens.colorTextPrimary,
                                )
                                Text(
                                    text = comment.timestampLabel,
                                    fontFamily = regularFont,
                                    fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                                    fontSize = Tokens.fontSizeXs,
                                    color = Tokens.colorTextSecondary,
                                )
                            }
                            Text(
                                text = comment.text,
                                fontFamily = regularFont,
                                fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                                fontSize = Tokens.fontSizeSubhead,
                                color = Tokens.colorTextPrimary,
                            )
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.height(8.dp))
        }

        // 맨 아래 한마디 입력창 + 검정 원형 ↑ 전송 버튼
        Row(
            modifier =
                Modifier
                    .fillMaxWidth()
                    .background(Tokens.colorBgSurface)
                    .padding(horizontal = Tokens.spacingMd, vertical = 10.dp), // tokens-ignore: Figma 시안 고유 수치
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp), // tokens-ignore: Figma 시안 고유 수치
        ) {
            Box(
                modifier =
                    Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(Tokens.radiusFull))
                        .background(Tokens.colorBgPage)
                        .padding(horizontal = Tokens.spacingMd, vertical = 11.dp), // tokens-ignore: Figma 시안 고유 수치
            ) {
                if (commentDraft.isEmpty()) {
                    Text(
                        text = "$partnerName 답변에 한마디 남기기...",
                        fontFamily = regularFont,
                        fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                        fontSize = Tokens.fontSizeSubhead,
                        color = Tokens.colorIconSecondary,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
                BasicTextField(
                    value = commentDraft,
                    onValueChange = { commentDraft = it },
                    singleLine = true,
                    textStyle =
                        TextStyle(
                            fontFamily = regularFont,
                            fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                            fontSize = Tokens.fontSizeSubhead,
                            color = Tokens.colorTextPrimary,
                        ),
                    cursorBrush = SolidColor(Tokens.colorBorderBrand),
                    modifier = Modifier.fillMaxWidth(),
                )
            }

            val canSend = commentDraft.isNotBlank()
            Box(
                modifier =
                    Modifier
                        .size(38.dp)
                        .clip(CircleShape)
                        .background(if (canSend) Tokens.colorBgInverse else Tokens.colorBgDisabled)
                        .semantics { contentDescription = "한마디 전송" }
                        .clickable(enabled = canSend, role = Role.Button) {
                            onSubmitComment(commentDraft.trim())
                            commentDraft = ""
                        },
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = "↑",
                    fontFamily = semiBoldFont,
                    fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                    fontSize = Tokens.fontSizeSubtitle,
                    color = Tokens.colorTextInverse,
                )
            }
        }
    }
}

/**
 * 미션 4: 사진 남기기 화면 (Figma 235:4509 "지금 이 순간").
 */
@Composable
fun PhotoComposeScreen(
    todayQuestion: TodayQuestion,
    onSubmitPhoto: (List<UtPhotoAsset>, String, Boolean) -> Unit,
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val mediumFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    val regularFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardRegular)

    val selectedPhotos = remember { mutableStateListOf(UtPhotoAsset.Date) }
    val addOrder = remember { listOf(UtPhotoAsset.Hill, UtPhotoAsset.Sheep, UtPhotoAsset.Date) }
    var nextAddCursor by remember { mutableStateOf(0) }
    var caption by remember { mutableStateOf("") }
    var submitAsTodayQuestion by remember { mutableStateOf(false) }

    Column(
        modifier =
            modifier
                .fillMaxSize()
                .background(Tokens.colorBgPage)
                .statusBarsPadding()
                .navigationBarsPadding()
                .imePadding(),
    ) {
        UtModalTopBar(
            title = "지금 이 순간",
            onBack = onDismiss,
        )

        Column(
            modifier =
                Modifier
                    .weight(1f)
                    .fillMaxWidth()
                    .verticalScroll(rememberScrollState())
                    .padding(vertical = Tokens.spacingSm),
            verticalArrangement = Arrangement.spacedBy(Tokens.spacingMd),
        ) {
            // 가로 스크롤 큰 사진 카드들
            LazyRow(
                modifier = Modifier.fillMaxWidth(),
                contentPadding = PaddingValues(horizontal = Tokens.spacingMl),
                horizontalArrangement = Arrangement.spacedBy(Tokens.spacingCompact),
            ) {
                itemsIndexed(selectedPhotos) { index, photo ->
                    Box(
                        modifier =
                            Modifier
                                .size(width = 228.dp, height = 272.dp)
                                .clip(RoundedCornerShape(Tokens.radiusXl)),
                    ) {
                        Image(
                            painter = painterResource(id = photo.drawableRes),
                            contentDescription = photo.label,
                            contentScale = ContentScale.Crop,
                            modifier = Modifier.fillMaxSize(),
                        )
                        Box(
                            modifier =
                                Modifier
                                    .align(Alignment.TopEnd)
                                    .padding(10.dp) // tokens-ignore: Figma 시안 고유 수치
                                    .size(28.dp)
                                    .clip(CircleShape)
                                    .background(Tokens.colorBgInverse)
                                    .semantics { contentDescription = "사진 삭제" }
                                    .clickable(role = Role.Button) {
                                        selectedPhotos.removeAt(index)
                                    },
                            contentAlignment = Alignment.Center,
                        ) {
                            Icon(
                                painter = painterResource(id = R.drawable.ic_close),
                                contentDescription = null,
                                tint = Tokens.colorIconInverse,
                                modifier = Modifier.size(13.dp),
                            )
                        }
                    }
                }
            }

            // "+ 더 추가 (N/4)" 칩
            val canAddMore = selectedPhotos.size < 4
            Row(
                modifier = Modifier.fillMaxWidth().padding(horizontal = Tokens.spacingMl),
                horizontalArrangement = Arrangement.Start,
            ) {
                Box(
                    modifier =
                        Modifier
                            .clip(RoundedCornerShape(Tokens.radiusFull))
                            .background(Tokens.colorBgSurface)
                            .border(
                                width = 1.dp,
                                color = Tokens.colorBgMuted,
                                shape = RoundedCornerShape(Tokens.radiusFull),
                            ).clickable(enabled = canAddMore, role = Role.Button) {
                                val nextPhoto = addOrder[nextAddCursor % addOrder.size]
                                nextAddCursor += 1
                                selectedPhotos.add(nextPhoto)
                            }.padding(horizontal = 14.dp, vertical = Tokens.spacingSm), // tokens-ignore: Figma 시안 고유 수치
                ) {
                    Text(
                        text = "+ 더 추가 (${selectedPhotos.size}/4)",
                        fontFamily = mediumFont,
                        fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                        fontSize = Tokens.fontSizeLabel,
                        color = if (canAddMore) Tokens.colorTextPrimary else Tokens.colorIconSecondary,
                    )
                }
            }

            // 흰 입력창: "한 줄 남기기 (선택)"
            Box(
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .padding(horizontal = Tokens.spacingMl)
                        .clip(RoundedCornerShape(Tokens.radiusLg))
                        .background(Tokens.colorBgSurface)
                        .padding(horizontal = Tokens.spacingMd, vertical = Tokens.spacingMd),
            ) {
                if (caption.isEmpty()) {
                    Text(
                        text = "한 줄 남기기 (선택)",
                        fontFamily = regularFont,
                        fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                        fontSize = 15.sp, // tokens-ignore: Figma 시안 고유 수치
                        color = Tokens.colorIconSecondary,
                    )
                }
                BasicTextField(
                    value = caption,
                    onValueChange = { caption = it },
                    singleLine = true,
                    textStyle =
                        TextStyle(
                            fontFamily = regularFont,
                            fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                            fontSize = 15.sp, // tokens-ignore: Figma 시안 고유 수치
                            color = Tokens.colorTextPrimary,
                        ),
                    cursorBrush = SolidColor(Tokens.colorBorderBrand),
                    modifier = Modifier.fillMaxWidth(),
                )
            }

            // 흰 카드: "오늘의 질문 답변으로 올리기" + 부제 + 토글 스위치
            Row(
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .padding(horizontal = Tokens.spacingMl)
                        .clip(RoundedCornerShape(Tokens.radiusLg))
                        .background(Tokens.colorBgSurface)
                        .clickable(role = Role.Switch) {
                            submitAsTodayQuestion = !submitAsTodayQuestion
                        }.padding(horizontal = Tokens.spacingMd, vertical = 14.dp), // tokens-ignore: Figma 시안 고유 수치
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(Tokens.spacingCompact),
            ) {
                Column(
                    modifier = Modifier.weight(1f),
                    verticalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
                ) {
                    Text(
                        text = "오늘의 질문 답변으로 올리기",
                        fontFamily = semiBoldFont,
                        fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                        fontSize = 15.sp, // tokens-ignore: Figma 시안 고유 수치
                        color = Tokens.colorTextPrimary,
                    )
                    Text(
                        text = "Q. ${todayQuestion.content}",
                        fontFamily = regularFont,
                        fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                        fontSize = Tokens.fontSizeLabel,
                        color = Tokens.colorTextSecondary,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }

                Switch(
                    checked = submitAsTodayQuestion,
                    onCheckedChange = { submitAsTodayQuestion = it },
                    colors =
                        SwitchDefaults.colors(
                            checkedThumbColor = Tokens.colorBgSurface,
                            checkedTrackColor = Tokens.colorBorderBrand,
                            uncheckedThumbColor = Tokens.colorBgSurface,
                            uncheckedTrackColor = Tokens.colorBgMuted,
                            uncheckedBorderColor = Tokens.colorBgMuted,
                        ),
                )
            }
        }

        // 하단 풀와이드 검정 "남기기" / "답변 남기기" 버튼
        val canSubmit = selectedPhotos.isNotEmpty()
        Box(
            modifier =
                Modifier
                    .fillMaxWidth()
                    .padding(horizontal = Tokens.spacingMl, vertical = Tokens.spacingCompact),
        ) {
            Box(
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .height(52.dp)
                        .clip(RoundedCornerShape(14.dp)) // tokens-ignore: Figma 시안 고유 수치
                        .background(if (canSubmit) Tokens.colorBgInverse else Tokens.colorBgDisabled)
                        .clickable(enabled = canSubmit, role = Role.Button) {
                            onSubmitPhoto(selectedPhotos.toList(), caption.trim(), submitAsTodayQuestion)
                        },
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = if (submitAsTodayQuestion) "답변 남기기" else "남기기",
                    fontFamily = semiBoldFont,
                    fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                    fontSize = Tokens.fontSizeBody,
                    color = Tokens.colorTextInverse,
                )
            }
        }
    }
}

/**
 * UT 진행자용 설정 시트 (홈 상단 설정 아이콘 탭).
 */
@Composable
fun UtSettingsSheet(
    selectedVariant: HomeVariant,
    onReplayOnboarding: () -> Unit,
    onSelectVariant: (HomeVariant) -> Unit,
    onResetTodayQuestion: () -> Unit,
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val regularFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardRegular)

    UtSheetContainer(
        title = "UT 설정",
        onDismiss = onDismiss,
        modifier = modifier,
    ) {
        Column(
            modifier = Modifier.fillMaxWidth(),
            verticalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
        ) {
            Text(
                text = "홈 화면 시안 전환",
                fontFamily = semiBoldFont,
                fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                fontSize = Tokens.fontSizeSubhead,
                color = Tokens.colorTextSecondary,
            )
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
            ) {
                HomeVariant.entries.forEach { variant ->
                    val isSelected = variant == selectedVariant
                    CoupleButton(
                        text = variant.label,
                        variant = if (isSelected) CoupleButtonVariant.Primary else CoupleButtonVariant.Secondary,
                        onClick = {
                            onSelectVariant(variant)
                            onDismiss()
                        },
                        modifier = Modifier.weight(1f),
                    )
                }
            }
        }

        CoupleButton(
            text = "온보딩 다시 보기",
            variant = CoupleButtonVariant.Secondary,
            onClick = onReplayOnboarding,
        )

        Box(
            modifier =
                Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(Tokens.radiusMd))
                    .background(Tokens.colorBgPage)
                    .clickable(role = Role.Button, onClick = onResetTodayQuestion)
                    .padding(vertical = Tokens.spacingMd),
            contentAlignment = Alignment.Center,
        ) {
            Text(
                text = "오늘의 질문 답변 초기화",
                fontFamily = regularFont,
                fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                fontSize = Tokens.fontSizeSubhead,
                color = Tokens.colorTextSecondary,
            )
        }
    }
}

@Composable
private fun UtModalTopBar(
    title: String,
    onBack: () -> Unit,
) {
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)

    Box(
        modifier =
            Modifier
                .fillMaxWidth()
                .padding(horizontal = Tokens.spacingMd, vertical = 10.dp) // tokens-ignore: Figma 시안 고유 수치
                .height(36.dp),
    ) {
        Box(
            modifier =
                Modifier
                    .align(Alignment.CenterStart)
                    .size(36.dp)
                    .clip(CircleShape)
                    .semantics { contentDescription = "뒤로가기" }
                    .clickable(role = Role.Button, onClick = onBack),
            contentAlignment = Alignment.Center,
        ) {
            Text(
                text = "<",
                fontFamily = semiBoldFont,
                fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                fontSize = Tokens.fontSizeHeading,
                color = Tokens.colorTextPrimary,
            )
        }

        Text(
            text = title,
            fontFamily = semiBoldFont,
            fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
            fontSize = 17.sp, // tokens-ignore: Figma 시안 고유 수치
            color = Tokens.colorTextPrimary,
            modifier = Modifier.align(Alignment.Center),
        )
    }
}

@Composable
private fun TodayQuestionHeaderCard(question: TodayQuestion) {
    val numberFont = rememberCoupleFontFamily(CoupleFontFamily.GaeguBold)
    val titleFont = rememberCoupleFontFamily(CoupleFontFamily.MemomentKkukkukk)
    val cardShape =
        remember(question.number) {
            WobblyRoundedRectShape(
                cornerRadius = Tokens.radiusXxl,
                amplitude = 1.dp,
                wavelength = 6.5.dp,
                seed = 3.5f,
            )
        }

    Box(modifier = Modifier.fillMaxWidth()) {
        Column(
            modifier =
                Modifier
                    .fillMaxWidth()
                    .padding(top = Tokens.spacingLg)
                    .clip(cardShape)
                    .background(Tokens.colorBgSurface)
                    .border(width = 2.dp, color = Tokens.colorBorderBrand, shape = cardShape)
                    // tokens-ignore: Figma 시안 고유 수치
                    .padding(horizontal = Tokens.spacingMl, vertical = Tokens.spacingMl),
            verticalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
        ) {
            Text(
                text = "#${question.number} · 12월 12일",
                fontFamily = numberFont,
                fontWeight = CoupleFontFamily.GaeguBold.defaultWeight,
                fontSize = Tokens.fontSizeBody,
                color = Tokens.colorTextBrand,
            )
            Text(
                text = question.content,
                fontFamily = titleFont,
                fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
                fontSize = Tokens.fontSizeTitle,
                lineHeight = 30.sp,
                style = TextStyle(lineBreak = LineBreak.Heading),
                color = Tokens.colorTextPrimary,
            )
        }

        Box(
            modifier =
                Modifier
                    .align(Alignment.TopEnd)
                    .padding(end = 14.dp), // tokens-ignore: Figma 시안 고유 수치
        ) {
            CharacterAvatar(
                assetKey = "character_me",
                size = 54.dp,
                isPrimary = true,
            )
        }
    }
}

@Composable
private fun MediaAttachChip(
    label: String,
    isSelected: Boolean,
    onClick: () -> Unit,
) {
    val mediumFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    Box(
        modifier =
            Modifier
                .clip(RoundedCornerShape(Tokens.radiusFull))
                .background(if (isSelected) Tokens.colorSkyAlpha25 else Tokens.colorBgPage)
                .border(
                    width = 1.dp,
                    color = if (isSelected) Tokens.colorBorderBrand else Tokens.colorBgMuted,
                    shape = RoundedCornerShape(Tokens.radiusFull),
                ).clickable(role = Role.Button, onClick = onClick)
                .padding(horizontal = Tokens.spacingCompact, vertical = 6.dp), // tokens-ignore: Figma 시안 고유 수치
    ) {
        Text(
            text = label,
            fontFamily = mediumFont,
            fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
            fontSize = Tokens.fontSizeCaption,
            color = if (isSelected) Tokens.colorTextBrand else Tokens.colorTextSecondary,
        )
    }
}

@Composable
private fun BlueLockIcon(modifier: Modifier = Modifier) {
    Canvas(modifier = modifier) {
        val w = size.width
        val h = size.height
        val color = Tokens.colorBorderBrand
        val stroke = w * 0.12f

        // 자물쇠 고리
        drawArc(
            color = color,
            startAngle = 180f,
            sweepAngle = 180f,
            useCenter = false,
            topLeft = Offset(w * 0.25f, h * 0.10f),
            size = Size(w * 0.50f, h * 0.44f),
            style = Stroke(width = stroke, cap = StrokeCap.Round),
        )
        // 자물쇠 본체
        drawRoundRect(
            color = color,
            topLeft = Offset(w * 0.16f, h * 0.42f),
            size = Size(w * 0.68f, h * 0.48f),
            cornerRadius = CornerRadius(w * 0.14f, w * 0.14f),
        )
        // 열쇠 구멍
        drawCircle(
            color = Tokens.colorBgSurface,
            radius = w * 0.08f,
            center = Offset(w * 0.5f, h * 0.64f),
        )
    }
}

@Composable
private fun BlueSpeechBubbleIcon(modifier: Modifier = Modifier) {
    Canvas(modifier = modifier) {
        val w = size.width
        val h = size.height
        val color = Tokens.colorBorderBrand

        drawRoundRect(
            color = color,
            topLeft = Offset(w * 0.08f, h * 0.12f),
            size = Size(w * 0.84f, h * 0.62f),
            cornerRadius = CornerRadius(w * 0.24f, w * 0.24f),
        )
        val tail =
            Path().apply {
                moveTo(w * 0.26f, h * 0.70f)
                lineTo(w * 0.20f, h * 0.90f)
                lineTo(w * 0.44f, h * 0.72f)
                close()
            }
        drawPath(path = tail, color = color)
    }
}

@Composable
private fun UtSheetContainer(
    title: String,
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit,
) {
    val headingFont = rememberCoupleFontFamily(CoupleFontFamily.MemomentKkukkukk)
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
                    bottom = Tokens.spacingLg,
                ).verticalScroll(rememberScrollState()),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(Tokens.spacingMd),
    ) {
        Box(
            modifier =
                Modifier
                    .size(width = 36.dp, height = 4.dp)
                    .clip(RoundedCornerShape(Tokens.radiusFull))
                    .background(Tokens.colorBgMuted),
        )

        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                text = title,
                fontFamily = headingFont,
                fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
                fontSize = Tokens.fontSizeHeading,
                color = Tokens.colorTextTitle,
                modifier = Modifier.weight(1f),
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            Box(
                modifier =
                    Modifier
                        .size(32.dp)
                        .clip(CircleShape)
                        .background(Tokens.colorBgPage)
                        .semantics { contentDescription = "닫기" }
                        .clickable(role = Role.Button, onClick = onDismiss),
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    painter = painterResource(id = R.drawable.ic_close),
                    contentDescription = null,
                    tint = Tokens.colorIconPrimary,
                    modifier = Modifier.size(16.dp),
                )
            }
        }

        content()
    }
}
