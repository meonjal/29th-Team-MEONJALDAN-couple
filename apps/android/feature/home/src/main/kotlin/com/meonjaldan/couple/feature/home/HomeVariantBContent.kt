package com.meonjaldan.couple.feature.home

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.R
import com.meonjaldan.couple.core.designsystem.components.WobblyRoundedRectShape
import com.meonjaldan.couple.core.designsystem.generated.Tokens
import com.meonjaldan.couple.core.designsystem.rememberCoupleFontFamily
import kotlinx.coroutines.delay

private val VoiceWaveformHeightsDp = listOf(7, 13, 13, 18, 10, 16, 18, 16, 8, 13, 6)
private const val VOICE_TOTAL_SECONDS = 24
private const val DEFAULT_MY_DESK_NAME = "짱구"
private const val DEFAULT_MY_QUESTION_ANSWER =
    "너랑 데이트 하러 가는 모든 순간이 설레 꺆 >< 가는 길에 네 카톡 하나 오면 혼자 웃고"
private const val DEFAULT_PARTNER_QUESTION_ANSWER =
    "퇴근하고 너 만나러 가는 지하철 안! 창문에 비친 내 얼굴이 웃고 있어서 깜짝 놀랐잖아 ㅋㅋ"

/**
 * 홈 상단(TopNavBar 아래) A/B 시안 전환 세그먼트 토글.
 */
@Composable
fun HomeVariantToggle(
    selectedVariant: HomeVariant,
    onSelectVariant: (HomeVariant) -> Unit,
    modifier: Modifier = Modifier,
) {
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val mediumFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)

    Row(
        modifier =
            modifier
                .fillMaxWidth()
                .padding(horizontal = Tokens.spacingMl, vertical = Tokens.spacingXs),
        horizontalArrangement = Arrangement.Center,
    ) {
        Row(
            modifier =
                Modifier
                    .clip(RoundedCornerShape(Tokens.radiusFull))
                    .background(Tokens.colorBgMuted)
                    .padding(Tokens.spacingXs),
            horizontalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
        ) {
            HomeVariant.entries.forEach { variant ->
                val isSelected = variant == selectedVariant
                Box(
                    modifier =
                        Modifier
                            .clip(RoundedCornerShape(Tokens.radiusFull))
                            .background(if (isSelected) Tokens.colorBgSurface else Tokens.colorBgMuted)
                            .clickable(role = Role.Tab) { onSelectVariant(variant) }
                            .padding(horizontal = Tokens.spacingMd, vertical = Tokens.spacingXs),
                    contentAlignment = Alignment.Center,
                ) {
                    Text(
                        text = variant.label,
                        fontFamily = if (isSelected) semiBoldFont else mediumFont,
                        fontWeight =
                            if (isSelected) {
                                CoupleFontFamily.PretendardSemiBold.defaultWeight
                            } else {
                                CoupleFontFamily.PretendardMedium.defaultWeight
                            },
                        fontSize = Tokens.fontSizeCaption,
                        color = if (isSelected) Tokens.colorTextPrimary else Tokens.colorTextSecondary,
                    )
                }
            }
        }
    }
}

/**
 * 시안 B: 책상 위 기록 (Figma 918:7846 1:1 구현 — 실제 피그마 사진 리소스 적용).
 * 상단 2열(음성 알약 + 폴라로이드) + 가운데 오늘의 질문 카드 + 하단 2열(폴라로이드 + 집 낙서) + UT 기록 개수 필터.
 */
@Composable
fun HomeVariantBContent(
    partnerName: String,
    daysTogether: Int,
    records: List<UtDiaryRecord>,
    selectedFilter: VariantBRecordFilter,
    onSelectFilter: (VariantBRecordFilter) -> Unit,
    onRecordTap: (UtDiaryRecord) -> Unit,
    modifier: Modifier = Modifier,
    myName: String = DEFAULT_MY_DESK_NAME,
    todayQuestion: TodayQuestion =
        TodayQuestion(
            number = 23,
            content = "요즘 나를 가장 설레게 하는 순간은 언제야?",
            myAnswered = false,
            partnerAnswered = true,
        ),
    myTodayAnswer: String? = null,
    onQuestionTap: () -> Unit = {},
) {
    val scrollState = rememberScrollState()

    val voiceRecord =
        remember(records, partnerName) {
            records.firstOrNull { it.category == UtRecordCategory.Voice }
                ?: UtDiaryRecord(
                    id = "desk-voice-024",
                    authorName = partnerName,
                    isMine = false,
                    category = UtRecordCategory.Voice,
                    title = "오늘의 음성 기록",
                    body = "목소리 듣고 싶어서 짧게 남겼어. 오늘도 좋은 하루 보내!",
                    emotionTags = listOf("설렘"),
                    timestampLabel = "방금 전",
                    voiceDuration = "0:24",
                )
        }
    val hillPhotoRecord =
        remember(records, partnerName) {
            UtDiaryRecord(
                id = "desk-photo-hill",
                authorName = partnerName,
                isMine = false,
                category = UtRecordCategory.Photo,
                title = "여기 어딘지 맞혀봐",
                body = "산책하다가 하늘이 너무 예뻐서 네 생각나서 찍었어!",
                emotionTags = listOf("설렘", "추억"),
                timestampLabel = "오늘 오후 2:10",
                photoResIds = listOf(R.drawable.ut_hill),
                locationLabel = "초록 언덕",
            )
        }
    val sheepPhotoRecord =
        remember(records, partnerName) {
            UtDiaryRecord(
                id = "desk-photo-sheep",
                authorName = partnerName,
                isMine = false,
                category = UtRecordCategory.Photo,
                title = "얘 너 닮았어",
                body = "초원 위에서 뛰어노는 양이 딱 너 같아서 찍어뒀어 ㅋㅋ",
                emotionTags = listOf("귀여움", "설렘"),
                timestampLabel = "어제 오후 5:40",
                photoResIds = listOf(R.drawable.ut_sheep),
                locationLabel = "동네 골목",
            )
        }
    val houseDoodleRecord =
        remember(records, myName) {
            UtDiaryRecord(
                id = "desk-doodle-house",
                authorName = myName,
                isMine = true,
                category = UtRecordCategory.Text,
                title = "나중에 이런 집에서 살자",
                body = "파란 지붕에 노란 문, 굴뚝에서 따뜻한 연기가 나는 집에서 같이 살자!",
                emotionTags = listOf("미래", "설렘"),
                timestampLabel = "2일 전",
            )
        }

    val showVoiceCard = selectedFilter == VariantBRecordFilter.Three || selectedFilter == VariantBRecordFilter.All
    val showTopPhotoCard = selectedFilter != VariantBRecordFilter.Zero
    val showBottomLeftCard = selectedFilter == VariantBRecordFilter.Three || selectedFilter == VariantBRecordFilter.All
    val showBottomRightCard = selectedFilter == VariantBRecordFilter.All

    Column(
        modifier =
            modifier
                .fillMaxSize()
                .background(Tokens.colorBgPage)
                .verticalScroll(scrollState)
                .padding(horizontal = Tokens.spacingCompact, vertical = Tokens.spacingSm),
        verticalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
    ) {
        if (showVoiceCard || showTopPhotoCard) {
            Row(
                modifier = Modifier.fillMaxWidth().padding(vertical = Tokens.spacingXs),
                horizontalArrangement = Arrangement.spacedBy(10.dp), // tokens-ignore: Figma 시안 고유 수치
                verticalAlignment = Alignment.CenterVertically,
            ) {
                if (showVoiceCard) {
                    DeskVoicePillCard(
                        onCardClick = { onRecordTap(voiceRecord) },
                        modifier = Modifier.weight(1f),
                    )
                } else {
                    Spacer(modifier = Modifier.weight(1f))
                }

                if (showTopPhotoCard) {
                    DeskPolaroidCard(
                        caption = "여기 어딘지 맞혀봐",
                        rotationDegrees = -4f,
                        onClick = { onRecordTap(hillPhotoRecord) },
                        modifier = Modifier.weight(1f),
                    ) {
                        Image(
                            painter = painterResource(id = R.drawable.ut_hill),
                            contentDescription = "여기 어딘지 맞혀봐",
                            contentScale = ContentScale.Crop,
                            modifier = Modifier.fillMaxSize(),
                        )
                    }
                } else {
                    Spacer(modifier = Modifier.weight(1f))
                }
            }
        }

        DeskQuestionCard(
            myName = myName,
            partnerName = partnerName,
            todayQuestion = todayQuestion,
            myTodayAnswer = myTodayAnswer,
            onClick = onQuestionTap,
        )

        if (selectedFilter == VariantBRecordFilter.Zero) {
            DeskEmptyHintCard(
                partnerName = partnerName,
                daysTogether = daysTogether,
            )
        }

        if (showBottomLeftCard || showBottomRightCard) {
            Row(
                // tokens-ignore: Figma 시안 고유 수치
                modifier = Modifier.fillMaxWidth().padding(top = Tokens.spacingXs, bottom = 6.dp),
                horizontalArrangement = Arrangement.spacedBy(Tokens.spacingMd),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                if (showBottomLeftCard) {
                    DeskPolaroidCard(
                        caption = "얘 너 닮았어",
                        rotationDegrees = -6f,
                        onClick = { onRecordTap(sheepPhotoRecord) },
                        modifier = Modifier.weight(1f),
                    ) {
                        Image(
                            painter = painterResource(id = R.drawable.ut_sheep),
                            contentDescription = "얘 너 닮았어",
                            contentScale = ContentScale.Crop,
                            modifier = Modifier.fillMaxSize(),
                        )
                    }
                } else {
                    Spacer(modifier = Modifier.weight(1f))
                }

                if (showBottomRightCard) {
                    DeskPolaroidCard(
                        caption = "나중에 이런 집에서 살자",
                        rotationDegrees = 3f,
                        onClick = { onRecordTap(houseDoodleRecord) },
                        modifier = Modifier.weight(1f),
                    ) {
                        HouseDoodleArtwork(modifier = Modifier.fillMaxSize())
                    }
                } else {
                    Spacer(modifier = Modifier.weight(1f))
                }
            }
        }

        VariantBCompactFilterRow(
            selectedFilter = selectedFilter,
            onSelectFilter = onSelectFilter,
        )
    }
}

@Composable
private fun DeskVoicePillCard(
    onCardClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    var isPlaying by remember { mutableStateOf(false) }
    var elapsedSeconds by remember { mutableIntStateOf(0) }

    LaunchedEffect(isPlaying) {
        if (!isPlaying) return@LaunchedEffect
        while (isPlaying && elapsedSeconds < VOICE_TOTAL_SECONDS) {
            delay(1000L)
            elapsedSeconds += 1
        }
        if (elapsedSeconds >= VOICE_TOTAL_SECONDS) {
            isPlaying = false
            elapsedSeconds = 0
        }
    }

    val activeBars =
        if (!isPlaying && elapsedSeconds == 0) {
            0
        } else {
            ((elapsedSeconds.toFloat() / VOICE_TOTAL_SECONDS) * VoiceWaveformHeightsDp.size)
                .toInt()
                .coerceIn(1, VoiceWaveformHeightsDp.size)
        }

    val displayTime =
        if (!isPlaying && elapsedSeconds == 0) {
            "0:24"
        } else {
            val remaining = (VOICE_TOTAL_SECONDS - elapsedSeconds).coerceAtLeast(0)
            "0:%02d".format(remaining)
        }

    val cardShape = RoundedCornerShape(Tokens.radiusXl)

    Row(
        modifier =
            modifier
                .graphicsLayer { rotationZ = 5f }
                .shadow(
                    elevation = 8.dp,
                    shape = cardShape,
                    ambientColor = Tokens.colorBlackAlpha10,
                    spotColor = Tokens.colorBlackAlpha10,
                ).clip(cardShape)
                .background(Tokens.colorBgSurface)
                .clickable(role = Role.Button, onClick = onCardClick)
                .padding(Tokens.spacingCompact),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(6.dp), // tokens-ignore: Figma 시안 고유 수치
    ) {
        Box(
            modifier =
                Modifier
                    .size(32.dp)
                    .clip(CircleShape)
                    .background(Tokens.colorBgInverse)
                    .semantics {
                        contentDescription = if (isPlaying) "음성 기록 일시정지" else "음성 기록 재생"
                    }.clickable(role = Role.Button) {
                        if (!isPlaying && elapsedSeconds >= VOICE_TOTAL_SECONDS) {
                            elapsedSeconds = 0
                        }
                        isPlaying = !isPlaying
                    },
            contentAlignment = Alignment.Center,
        ) {
            Canvas(modifier = Modifier.size(12.dp)) {
                if (isPlaying) {
                    val barWidth = size.width * 0.28f
                    val gap = size.width * 0.22f
                    val startX = (size.width - (barWidth * 2f + gap)) / 2f
                    drawRoundRect(
                        color = Tokens.colorIconInverse,
                        topLeft = Offset(startX, size.height * 0.1f),
                        size = Size(barWidth, size.height * 0.8f),
                        cornerRadius = CornerRadius(2f, 2f),
                    )
                    drawRoundRect(
                        color = Tokens.colorIconInverse,
                        topLeft = Offset(startX + barWidth + gap, size.height * 0.1f),
                        size = Size(barWidth, size.height * 0.8f),
                        cornerRadius = CornerRadius(2f, 2f),
                    )
                } else {
                    val triangle =
                        Path().apply {
                            moveTo(size.width * 0.22f, size.height * 0.12f)
                            lineTo(size.width * 0.88f, size.height * 0.5f)
                            lineTo(size.width * 0.22f, size.height * 0.88f)
                            close()
                        }
                    drawPath(path = triangle, color = Tokens.colorIconInverse)
                }
            }
        }

        Row(
            modifier = Modifier.weight(1f),
            // tokens-ignore: Figma 시안 고유 수치
            horizontalArrangement = Arrangement.spacedBy(3.dp, Alignment.CenterHorizontally),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            VoiceWaveformHeightsDp.forEachIndexed { index, barHeight ->
                val barColor =
                    if (index < activeBars) {
                        Tokens.colorBorderBrand
                    } else {
                        Tokens.colorTextPrimary.copy(alpha = 0.28f)
                    }
                Box(
                    modifier =
                        Modifier
                            .width(3.dp)
                            .height(barHeight.dp)
                            .clip(RoundedCornerShape(1.5.dp)) // tokens-ignore: Figma 시안 고유 수치
                            .background(barColor),
                )
            }
        }

        Text(
            text = displayTime,
            fontFamily = semiBoldFont,
            fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
            fontSize = Tokens.fontSizeCaption,
            color = Tokens.colorTextPrimary,
            maxLines = 1,
            softWrap = false,
        )
    }
}

@Composable
private fun DeskPolaroidCard(
    caption: String,
    rotationDegrees: Float,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    artwork: @Composable () -> Unit,
) {
    val mediumFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    val cardShape = RoundedCornerShape(Tokens.radiusSm)

    Column(
        modifier =
            modifier
                .graphicsLayer { rotationZ = rotationDegrees }
                .aspectRatio(4f / 3f)
                .shadow(
                    elevation = 8.dp,
                    shape = cardShape,
                    ambientColor = Tokens.colorBlackAlpha10,
                    spotColor = Tokens.colorBlackAlpha10,
                ).clip(cardShape)
                .background(Tokens.colorBgSurface)
                .clickable(role = Role.Button, onClick = onClick)
                .padding(Tokens.spacingSm),
        verticalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
    ) {
        Box(
            modifier =
                Modifier
                    .fillMaxWidth()
                    .weight(1f)
                    .clip(RoundedCornerShape(4.dp)), // tokens-ignore: Figma 시안 고유 수치
        ) {
            artwork()
        }

        Text(
            text = caption,
            fontFamily = mediumFont,
            fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
            fontSize = Tokens.fontSizeSubhead,
            color = Tokens.colorTextTitle,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}

@Composable
private fun DeskQuestionCard(
    myName: String,
    partnerName: String,
    todayQuestion: TodayQuestion,
    myTodayAnswer: String?,
    onClick: () -> Unit,
) {
    val titleFont = rememberCoupleFontFamily(CoupleFontFamily.MemomentKkukkukk)
    val questionShape =
        remember {
            WobblyRoundedRectShape(
                cornerRadius = 25.dp, // tokens-ignore: Figma 시안 고유 수치
                amplitude = 1.dp,
                wavelength = 6.5.dp,
                seed = 3.2f,
            )
        }
    val shadowShape = RoundedCornerShape(25.dp) // tokens-ignore: Figma 시안 고유 수치

    val formattedQuestionTitle =
        remember(todayQuestion.content) {
            if (todayQuestion.content == "요즘 나를 가장 설레게 하는 순간은 언제야?") {
                "요즘 나를 가장 설레게\n하는 순간은 언제야?"
            } else {
                todayQuestion.content
            }
        }

    val myAnswerText =
        if (todayQuestion.myAnswered) {
            myTodayAnswer?.takeIf { it.isNotBlank() } ?: DEFAULT_MY_QUESTION_ANSWER
        } else {
            "아직 답하지 않았어요 · 눌러서 답하기"
        }

    Column(
        modifier =
            Modifier
                .fillMaxWidth()
                .shadow(
                    elevation = 16.dp,
                    shape = shadowShape,
                    ambientColor = Tokens.colorBlackAlpha10,
                    spotColor = Tokens.colorBlackAlpha10,
                ).clip(questionShape)
                .background(Tokens.colorBgSurface)
                .border(width = 2.5.dp, color = Tokens.colorBorderBrand, shape = questionShape)
                .clickable(role = Role.Button, onClick = onClick)
                .padding(15.dp), // tokens-ignore: Figma 시안 고유 수치
        verticalArrangement = Arrangement.spacedBy(Tokens.spacingCompact),
    ) {
        Text(
            text = formattedQuestionTitle,
            fontFamily = titleFont,
            fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
            fontSize = 24.sp, // tokens-ignore: Figma 시안 고유 수치
            lineHeight = 32.sp,
            color = Tokens.colorTextPrimary,
        )

        Column(
            verticalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
        ) {
            DeskQuestionAnswerRow(
                dotColor = Tokens.colorBgInverse,
                authorLabel = "$myName (나)",
                answerText = myAnswerText,
                isPlaceholder = !todayQuestion.myAnswered,
            ) {
                Image(
                    painter = painterResource(id = R.drawable.ut_date),
                    contentDescription = "$myName 답변 사진",
                    contentScale = ContentScale.Crop,
                    modifier = Modifier.fillMaxSize(),
                )
            }

            DeskQuestionAnswerRow(
                dotColor = Tokens.colorBorderBrand,
                authorLabel = partnerName,
                answerText = DEFAULT_PARTNER_QUESTION_ANSWER,
                isPlaceholder = false,
            ) {
                Image(
                    painter = painterResource(id = R.drawable.ut_sheep),
                    contentDescription = "$partnerName 답변 사진",
                    contentScale = ContentScale.Crop,
                    modifier = Modifier.fillMaxSize(),
                )
            }
        }
    }
}

@Composable
private fun DeskQuestionAnswerRow(
    dotColor: Color,
    authorLabel: String,
    answerText: String,
    isPlaceholder: Boolean,
    thumbnail: @Composable () -> Unit,
) {
    val mediumFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)

    Row(
        modifier =
            Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(15.dp)) // tokens-ignore: Figma 시안 고유 수치
                .background(Tokens.colorBgSubtle)
                .padding(15.dp), // tokens-ignore: Figma 시안 고유 수치
        horizontalArrangement = Arrangement.spacedBy(15.dp), // tokens-ignore: Figma 시안 고유 수치
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(
            modifier = Modifier.weight(1f),
            verticalArrangement = Arrangement.spacedBy(6.dp), // tokens-ignore: Figma 시안 고유 수치
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp), // tokens-ignore: Figma 시안 고유 수치
            ) {
                Box(
                    modifier =
                        Modifier
                            .size(16.dp)
                            .clip(CircleShape)
                            .background(dotColor),
                )
                Text(
                    text = authorLabel,
                    fontFamily = mediumFont,
                    fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                    fontSize = Tokens.fontSizeSubhead,
                    color = Tokens.colorTextTitle,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
            }

            Text(
                text = answerText,
                fontFamily = mediumFont,
                fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                fontSize = Tokens.fontSizeBody,
                lineHeight = 22.sp,
                color = if (isPlaceholder) Tokens.colorTextSecondary else Tokens.colorTextTitle,
                maxLines = 2,
                overflow = TextOverflow.Ellipsis,
            )
        }

        Box(
            modifier =
                Modifier
                    .size(60.dp)
                    .clip(RoundedCornerShape(Tokens.radiusSm)),
        ) {
            thumbnail()
        }
    }
}

@Composable
private fun DeskEmptyHintCard(
    partnerName: String,
    daysTogether: Int,
) {
    val regularFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardRegular)
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)

    Column(
        modifier =
            Modifier
                .fillMaxWidth()
                .clip(RoundedCornerShape(Tokens.radiusLg))
                .background(Tokens.colorBgSurface)
                .padding(horizontal = Tokens.spacingMd, vertical = Tokens.spacingMd),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
    ) {
        Text(
            text = "책상 위에 아직 놓인 기록이 없어요 (D+$daysTogether)",
            fontFamily = semiBoldFont,
            fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
            fontSize = Tokens.fontSizeSubhead,
            color = Tokens.colorTextPrimary,
            textAlign = TextAlign.Center,
        )
        Text(
            text = "아래 + 버튼을 눌러 ${partnerName}에게 첫 번째 기록을 남겨보세요.",
            fontFamily = regularFont,
            fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
            fontSize = Tokens.fontSizeCaption,
            color = Tokens.colorTextSecondary,
            textAlign = TextAlign.Center,
        )
    }
}

@Composable
private fun VariantBCompactFilterRow(
    selectedFilter: VariantBRecordFilter,
    onSelectFilter: (VariantBRecordFilter) -> Unit,
) {
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val mediumFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)

    Row(
        modifier = Modifier.fillMaxWidth().padding(top = Tokens.spacingXxs),
        // tokens-ignore: Figma 시안 고유 수치
        horizontalArrangement = Arrangement.spacedBy(6.dp, Alignment.CenterHorizontally),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        VariantBRecordFilter.entries.forEach { filter ->
            val isSelected = filter == selectedFilter
            Box(
                modifier =
                    Modifier
                        .clip(RoundedCornerShape(Tokens.radiusFull))
                        .background(
                            if (isSelected) Tokens.colorBgInverse else Tokens.colorBgSurface.copy(alpha = 0.72f),
                        ).border(
                            width = 1.dp,
                            color = if (isSelected) Tokens.colorBgInverse else Tokens.colorBgMuted,
                            shape = RoundedCornerShape(Tokens.radiusFull),
                        ).clickable(role = Role.Button) { onSelectFilter(filter) }
                        .padding(horizontal = 10.dp, vertical = 3.dp), // tokens-ignore: Figma 시안 고유 수치
            ) {
                Text(
                    text = filter.label,
                    fontFamily = if (isSelected) semiBoldFont else mediumFont,
                    fontWeight =
                        if (isSelected) {
                            CoupleFontFamily.PretendardSemiBold.defaultWeight
                        } else {
                            CoupleFontFamily.PretendardMedium.defaultWeight
                        },
                    fontSize = Tokens.fontSizeXs,
                    color = if (isSelected) Tokens.colorTextInverse else Tokens.colorTextSecondary,
                )
            }
        }
    }
}

/**
 * 하단 우측 낙서 폴라로이드 일러스트:
 * SVG 원본 좌표(viewBox 0 0 151.5 85.625) 기반 — #48A5F0 집, #FFC53D 문, #FF6B6B 연기.
 */
@Composable
private fun HouseDoodleArtwork(modifier: Modifier = Modifier) {
    Canvas(modifier = modifier.background(Tokens.colorBgSubtle)) {
        val vbWidth = 151.5f
        val vbHeight = 85.625f
        val scale = minOf(size.width / vbWidth, size.height / vbHeight) * 0.92f
        val offsetX = (size.width - vbWidth * scale) / 2f
        val offsetY = (size.height - vbHeight * scale) / 2f

        fun sx(x: Float): Float = offsetX + x * scale

        fun sy(y: Float): Float = offsetY + y * scale

        val strokeWidth = (3.4f * scale).coerceAtLeast(1.8.dp.toPx())
        val houseBlue = Color(0xFF48A5F0) // tokens-ignore: Figma 시안 고유 수치
        val doorYellow = Color(0xFFFFC53D) // tokens-ignore: Figma 시안 고유 수치
        val smokeRed = Color(0xFFFF6B6B) // tokens-ignore: Figma 시안 고유 수치

        // 빨간 굴뚝 연기 (#FF6B6B)
        val smoke1 =
            Path().apply {
                moveTo(sx(103f), sy(26f))
                cubicTo(sx(98f), sy(18f), sx(114f), sy(14f), sx(108f), sy(6f))
            }
        drawPath(
            path = smoke1,
            color = smokeRed,
            style = Stroke(width = strokeWidth * 0.9f, cap = StrokeCap.Round),
        )
        val smoke2 =
            Path().apply {
                moveTo(sx(112f), sy(24f))
                cubicTo(sx(117f), sy(18f), sx(125f), sy(15f), sx(122f), sy(8f))
            }
        drawPath(
            path = smoke2,
            color = smokeRed.copy(alpha = 0.85f),
            style = Stroke(width = strokeWidth * 0.75f, cap = StrokeCap.Round),
        )

        // 굴뚝 (#48A5F0)
        val chimney =
            Path().apply {
                moveTo(sx(96f), sy(34f))
                lineTo(sx(96f), sy(27f))
                lineTo(sx(108f), sy(27f))
                lineTo(sx(108f), sy(40f))
            }
        drawPath(
            path = chimney,
            color = houseBlue,
            style = Stroke(width = strokeWidth, cap = StrokeCap.Round, join = StrokeJoin.Round),
        )

        // 노란 문 (#FFC53D)
        val doorLeft = sx(64f)
        val doorTop = sy(56f)
        val doorW = 24f * scale
        val doorH = sy(79f) - doorTop
        drawRoundRect(
            color = doorYellow,
            topLeft = Offset(doorLeft, doorTop),
            size = Size(doorW, doorH),
            cornerRadius = CornerRadius(4f * scale, 4f * scale),
        )
        drawRoundRect(
            color = houseBlue,
            topLeft = Offset(doorLeft, doorTop),
            size = Size(doorW, doorH),
            cornerRadius = CornerRadius(4f * scale, 4f * scale),
            style = Stroke(width = strokeWidth * 0.85f, cap = StrokeCap.Round, join = StrokeJoin.Round),
        )
        drawCircle(
            color = houseBlue,
            radius = 2f * scale,
            center = Offset(doorLeft + doorW * 0.75f, doorTop + doorH * 0.54f),
        )

        // 파란 지붕 & 외벽 (#48A5F0)
        val roof =
            Path().apply {
                moveTo(sx(30f), sy(47f))
                quadraticTo(sx(53f), sy(31f), sx(76f), sy(18f))
                quadraticTo(sx(99f), sy(31f), sx(122f), sy(47f))
                lineTo(sx(32f), sy(46f))
            }
        drawPath(
            path = roof,
            color = houseBlue,
            style = Stroke(width = strokeWidth, cap = StrokeCap.Round, join = StrokeJoin.Round),
        )

        val walls =
            Path().apply {
                moveTo(sx(38f), sy(47f))
                lineTo(sx(38f), sy(79f))
                lineTo(sx(114f), sy(79f))
                lineTo(sx(114f), sy(47f))
            }
        drawPath(
            path = walls,
            color = houseBlue,
            style = Stroke(width = strokeWidth, cap = StrokeCap.Round, join = StrokeJoin.Round),
        )

        // 작은 창문
        drawRoundRect(
            color = houseBlue,
            topLeft = Offset(sx(94f), sy(54f)),
            size = Size(13f * scale, 12f * scale),
            cornerRadius = CornerRadius(2.5f * scale, 2.5f * scale),
            style = Stroke(width = strokeWidth * 0.8f, cap = StrokeCap.Round, join = StrokeJoin.Round),
        )
    }
}

@Composable
internal fun RecordCategoryBadge(category: UtRecordCategory) {
    val mediumFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    Row(
        modifier =
            Modifier
                .clip(RoundedCornerShape(Tokens.radiusFull))
                .background(Tokens.colorBgPage)
                .padding(horizontal = Tokens.spacingSm, vertical = Tokens.spacingXxs),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
    ) {
        Icon(
            painter = painterResource(id = category.iconRes),
            contentDescription = null,
            tint = Tokens.colorIconPrimary,
            modifier = Modifier.size(14.dp),
        )
        Text(
            text = category.label,
            fontFamily = mediumFont,
            fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
            fontSize = Tokens.fontSizeXs,
            color = Tokens.colorTextPrimary,
            maxLines = 1,
        )
    }
}
