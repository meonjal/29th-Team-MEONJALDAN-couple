package com.meonjaldan.couple.feature.home

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.R
import com.meonjaldan.couple.core.designsystem.generated.Tokens
import com.meonjaldan.couple.core.designsystem.rememberCoupleFontFamily

/**
 * 미션 5: 기록 탭 / 일기장 (Figma 311:2483 diary).
 * 상단 "2026년 12월" + 주간 요일 캐러셀(일 1 ~ 토 7, 선택 날짜는 ut_date 원형 사진 뱃지)
 * + 좌측 세로 타임라인(시간 + 8x8 검정 점) + 우측 질문/사진 기록 카드.
 */
@Composable
fun UtRecordTabContent(
    partnerName: String,
    records: List<UtDiaryRecord>,
    onRecordTap: (UtDiaryRecord) -> Unit,
    modifier: Modifier = Modifier,
    myName: String = UtSampleData.MY_NAME,
    onQuestionTap: () -> Unit = {},
) {
    val titleFont = rememberCoupleFontFamily(CoupleFontFamily.MemomentKkukkukk)
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val mediumFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    val regularFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardRegular)

    var selectedDay by remember { mutableIntStateOf(UtSampleData.DEFAULT_DIARY_DAY) }
    val dayRecords =
        remember(records, selectedDay) {
            records.filter { it.dayOfMonth == selectedDay }
        }

    LazyColumn(
        modifier = modifier.fillMaxSize().background(Tokens.colorBgPage),
        contentPadding =
            PaddingValues(
                start = Tokens.spacingMd,
                end = Tokens.spacingMd,
                top = Tokens.spacingSm,
                bottom = Tokens.spacingLg,
            ),
    ) {
        item(key = "diaryHeader") {
            Column(
                modifier = Modifier.fillMaxWidth().padding(bottom = Tokens.spacingMd),
                verticalArrangement = Arrangement.spacedBy(14.dp), // tokens-ignore: Figma 시안 고유 수치
            ) {
                Text(
                    text = "2026년 12월",
                    fontFamily = titleFont,
                    fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
                    fontSize = 24.sp, // tokens-ignore: Figma 시안 고유 수치
                    color = Tokens.colorTextPrimary,
                )

                // 주간 요일 캐러셀 (일 1 ~ 토 7)
                Row(
                    modifier =
                        Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(18.dp)) // tokens-ignore: Figma 시안 고유 수치
                            .background(Tokens.colorBgSurface)
                            // tokens-ignore: Figma 시안 고유 수치
                            .padding(horizontal = 10.dp, vertical = Tokens.spacingCompact),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    UtSampleData.diaryDays.forEach { day ->
                        val isSelected = day.dayOfMonth == selectedDay
                        Column(
                            modifier =
                                Modifier
                                    .clip(RoundedCornerShape(Tokens.radiusMd))
                                    .clickable(role = Role.Tab) { selectedDay = day.dayOfMonth }
                                    .padding(horizontal = Tokens.spacingXs, vertical = Tokens.spacingXxs),
                            horizontalAlignment = Alignment.CenterHorizontally,
                            verticalArrangement = Arrangement.spacedBy(6.dp), // tokens-ignore: Figma 시안 고유 수치
                        ) {
                            Text(
                                text = day.dayOfWeek,
                                fontFamily = if (isSelected) semiBoldFont else regularFont,
                                fontWeight =
                                    if (isSelected) {
                                        CoupleFontFamily.PretendardSemiBold.defaultWeight
                                    } else {
                                        CoupleFontFamily.PretendardRegular.defaultWeight
                                    },
                                fontSize = Tokens.fontSizeCaption,
                                color = if (isSelected) Tokens.colorTextPrimary else Tokens.colorTextSecondary,
                            )

                            if (isSelected) {
                                Box(
                                    modifier =
                                        Modifier
                                            .size(36.dp)
                                            .clip(CircleShape)
                                            .border(2.dp, Tokens.colorBgInverse, CircleShape),
                                    contentAlignment = Alignment.Center,
                                ) {
                                    Image(
                                        painter = painterResource(id = R.drawable.ut_date),
                                        contentDescription = "${day.dayOfMonth}일 선택됨",
                                        contentScale = ContentScale.Crop,
                                        modifier = Modifier.fillMaxSize(),
                                    )
                                    Box(
                                        modifier =
                                            Modifier
                                                .fillMaxSize()
                                                .background(Tokens.colorBlackAlpha20),
                                    )
                                    Text(
                                        text = "${day.dayOfMonth}",
                                        fontFamily = semiBoldFont,
                                        fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                                        fontSize = Tokens.fontSizeLabel,
                                        color = Tokens.colorTextInverse,
                                    )
                                }
                            } else {
                                Box(
                                    modifier = Modifier.size(36.dp),
                                    contentAlignment = Alignment.Center,
                                ) {
                                    Text(
                                        text = "${day.dayOfMonth}",
                                        fontFamily = mediumFont,
                                        fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                                        fontSize = Tokens.fontSizeSubhead,
                                        color = Tokens.colorTextPrimary,
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }

        if (dayRecords.isEmpty()) {
            item(key = "emptyDay") {
                Column(
                    modifier =
                        Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(Tokens.radiusXl))
                            .background(Tokens.colorBgSurface)
                            .padding(vertical = 36.dp, horizontal = Tokens.spacingMl), // tokens-ignore: Figma 시안 고유 수치
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(6.dp), // tokens-ignore: Figma 시안 고유 수치
                ) {
                    Text(
                        text = "12월 ${selectedDay}일에는 아직 기록이 없어요",
                        fontFamily = semiBoldFont,
                        fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                        fontSize = Tokens.fontSizeSubhead,
                        color = Tokens.colorTextPrimary,
                        textAlign = TextAlign.Center,
                    )
                    Text(
                        text = "하단 + 버튼을 눌러 ${partnerName}와의 순간을 남겨보세요.",
                        fontFamily = regularFont,
                        fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                        fontSize = Tokens.fontSizeCaption,
                        color = Tokens.colorTextSecondary,
                        textAlign = TextAlign.Center,
                    )
                }
            }
        } else {
            itemsIndexed(
                items = dayRecords,
                key = { _, record -> record.id },
            ) { index, record ->
                val isLast = index == dayRecords.lastIndex
                TimelineDiaryRow(
                    record = record,
                    myName = myName,
                    partnerName = partnerName,
                    isLast = isLast,
                    onRecordTap = { onRecordTap(record) },
                    onQuestionTap = onQuestionTap,
                )
            }
        }
    }
}

@Composable
private fun TimelineDiaryRow(
    record: UtDiaryRecord,
    myName: String,
    partnerName: String,
    isLast: Boolean,
    onRecordTap: () -> Unit,
    onQuestionTap: () -> Unit,
) {
    val regularFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardRegular)

    Row(
        modifier = Modifier.fillMaxWidth().height(IntrinsicSize.Min),
        horizontalArrangement = Arrangement.spacedBy(10.dp), // tokens-ignore: Figma 시안 고유 수치
    ) {
        // 좌측 세로 타임라인 선 + 시간 + 8x8 검정 점
        Column(
            modifier = Modifier.width(46.dp).fillMaxHeight(),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Text(
                text = record.timeText,
                fontFamily = regularFont,
                fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                fontSize = Tokens.fontSizeXs,
                color = Tokens.colorTextSecondary,
                maxLines = 1,
            )
            Spacer(modifier = Modifier.height(6.dp))
            Box(
                modifier =
                    Modifier
                        .size(8.dp)
                        .clip(CircleShape)
                        .background(Tokens.colorBgInverse),
            )
            if (!isLast) {
                Box(
                    modifier =
                        Modifier
                            .width(1.5.dp)
                            .weight(1f)
                            .padding(top = Tokens.spacingXs)
                            .background(Tokens.colorBgMuted),
                )
            }
        }

        // 우측 카드
        Box(
            modifier =
                Modifier
                    .weight(1f)
                    .padding(bottom = 14.dp), // tokens-ignore: Figma 시안 고유 수치
        ) {
            when (record.category) {
                UtRecordCategory.Question -> {
                    DiaryQuestionTimelineCard(
                        record = record,
                        myName = myName,
                        partnerName = partnerName,
                        onCardTap = onRecordTap,
                        onShortcutTap = onQuestionTap,
                    )
                }

                UtRecordCategory.Photo -> {
                    DiaryPhotoTimelineCard(
                        record = record,
                        onClick = onRecordTap,
                    )
                }

                UtRecordCategory.Text, UtRecordCategory.Voice -> {
                    DiaryGeneralTimelineCard(
                        record = record,
                        onClick = onRecordTap,
                    )
                }
            }
        }
    }
}

@Composable
private fun DiaryQuestionTimelineCard(
    record: UtDiaryRecord,
    myName: String,
    partnerName: String,
    onCardTap: () -> Unit,
    onShortcutTap: () -> Unit,
) {
    val titleFont = rememberCoupleFontFamily(CoupleFontFamily.MemomentKkukkukk)
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val mediumFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)

    Column(
        modifier =
            Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(Tokens.radiusXl))
                .background(Tokens.colorBgSurface)
                .clickable(role = Role.Button, onClick = onCardTap)
                .padding(Tokens.spacingMd),
        verticalArrangement = Arrangement.spacedBy(Tokens.spacingCompact),
    ) {
        Text(
            text = record.authorName,
            fontFamily = semiBoldFont,
            fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
            fontSize = Tokens.fontSizeLabel,
            color = Tokens.colorTextSecondary,
        )

        Text(
            text = record.title,
            fontFamily = titleFont,
            fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
            fontSize = Tokens.fontSizeHeading,
            lineHeight = 26.sp,
            color = Tokens.colorTextPrimary,
        )

        Column(verticalArrangement = Arrangement.spacedBy(Tokens.spacingSm)) {
            DiaryQuestionPersonRow(
                dotColor = Tokens.colorBgInverse,
                name = myName,
                preview = record.body,
                mediumFont = mediumFont,
                semiBoldFont = semiBoldFont,
                onShortcutTap = onShortcutTap,
            )
            DiaryQuestionPersonRow(
                dotColor = Tokens.colorBorderBrand,
                name = partnerName,
                preview = record.partnerAnswerPreview ?: UtSampleData.PARTNER_TODAY_ANSWER,
                mediumFont = mediumFont,
                semiBoldFont = semiBoldFont,
                onShortcutTap = onShortcutTap,
            )
        }
    }
}

@Composable
private fun DiaryQuestionPersonRow(
    dotColor: Color,
    name: String,
    preview: String,
    mediumFont: androidx.compose.ui.text.font.FontFamily,
    semiBoldFont: androidx.compose.ui.text.font.FontFamily,
    onShortcutTap: () -> Unit,
) {
    Row(
        modifier =
            Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(Tokens.radiusMd))
                .background(Tokens.colorBgPage)
                .padding(horizontal = Tokens.spacingCompact, vertical = 10.dp), // tokens-ignore: Figma 시안 고유 수치
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
    ) {
        Box(
            modifier =
                Modifier
                    .size(8.dp)
                    .clip(CircleShape)
                    .background(dotColor),
        )
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = name,
                fontFamily = semiBoldFont,
                fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                fontSize = Tokens.fontSizeCaption,
                color = Tokens.colorTextPrimary,
            )
            Text(
                text = preview,
                fontFamily = mediumFont,
                fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                fontSize = Tokens.fontSizeCaption,
                color = Tokens.colorTextSecondary,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
        Box(
            modifier =
                Modifier
                    .clip(RoundedCornerShape(Tokens.radiusFull))
                    .background(Tokens.colorBgInverse)
                    .clickable(role = Role.Button, onClick = onShortcutTap)
                    .padding(horizontal = 10.dp, vertical = 5.dp), // tokens-ignore: Figma 시안 고유 수치
        ) {
            Text(
                text = "바로 가기 >",
                fontFamily = semiBoldFont,
                fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                fontSize = Tokens.fontSizeXs,
                color = Tokens.colorTextInverse,
            )
        }
    }
}

@Composable
private fun DiaryPhotoTimelineCard(
    record: UtDiaryRecord,
    onClick: () -> Unit,
) {
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val regularFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardRegular)
    val locationSuffix = record.locationLabel?.takeIf { it.isNotBlank() }?.let { " · $it" } ?: " · 동네 골목"

    Column(
        modifier =
            Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(Tokens.radiusXl))
                .background(Tokens.colorBgSurface)
                .clickable(role = Role.Button, onClick = onClick)
                .padding(Tokens.spacingMd),
        verticalArrangement = Arrangement.spacedBy(10.dp), // tokens-ignore: Figma 시안 고유 수치
    ) {
        Text(
            text = "${record.authorName}$locationSuffix",
            fontFamily = semiBoldFont,
            fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
            fontSize = Tokens.fontSizeLabel,
            color = Tokens.colorTextSecondary,
        )

        if (record.photoResIds.size == 1) {
            Image(
                painter = painterResource(id = record.photoResIds.first()),
                contentDescription = record.title,
                contentScale = ContentScale.Crop,
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .height(184.dp)
                        .clip(RoundedCornerShape(14.dp)), // tokens-ignore: Figma 시안 고유 수치
            )
        } else if (record.photoResIds.size >= 2) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
            ) {
                record.photoResIds.take(4).forEach { resId ->
                    Image(
                        painter = painterResource(id = resId),
                        contentDescription = record.title,
                        contentScale = ContentScale.Crop,
                        modifier =
                            Modifier
                                .weight(1f)
                                .height(132.dp)
                                .clip(RoundedCornerShape(Tokens.radiusMd)),
                    )
                }
            }
        }

        if (record.body.isNotBlank()) {
            Text(
                text = record.body,
                fontFamily = regularFont,
                fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                fontSize = Tokens.fontSizeSubhead,
                lineHeight = 20.sp,
                color = Tokens.colorTextPrimary,
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
            )
        }
    }
}

@Composable
private fun DiaryGeneralTimelineCard(
    record: UtDiaryRecord,
    onClick: () -> Unit,
) {
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val regularFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardRegular)

    Column(
        modifier =
            Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(Tokens.radiusXl))
                .background(Tokens.colorBgSurface)
                .clickable(role = Role.Button, onClick = onClick)
                .padding(Tokens.spacingMd),
        verticalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
        ) {
            Text(
                text = record.authorName,
                fontFamily = semiBoldFont,
                fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                fontSize = Tokens.fontSizeLabel,
                color = Tokens.colorTextSecondary,
            )
            RecordCategoryBadge(category = record.category)
        }

        if (record.voiceDuration != null) {
            Row(
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(Tokens.radiusMd))
                        .background(Tokens.colorBgPage)
                        .padding(horizontal = Tokens.spacingCompact, vertical = 10.dp), // tokens-ignore: Figma 시안 고유 수치
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
            ) {
                Box(
                    modifier =
                        Modifier
                            .size(10.dp)
                            .clip(CircleShape)
                            .background(Tokens.colorBorderBrand),
                )
                Text(
                    text = "음성 메시지 ${record.voiceDuration}",
                    fontFamily = semiBoldFont,
                    fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                    fontSize = Tokens.fontSizeLabel,
                    color = Tokens.colorTextPrimary,
                )
            }
        }

        Text(
            text = record.body,
            fontFamily = regularFont,
            fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
            fontSize = Tokens.fontSizeSubhead,
            lineHeight = 20.sp,
            color = Tokens.colorTextPrimary,
            maxLines = 3,
            overflow = TextOverflow.Ellipsis,
        )
    }
}
