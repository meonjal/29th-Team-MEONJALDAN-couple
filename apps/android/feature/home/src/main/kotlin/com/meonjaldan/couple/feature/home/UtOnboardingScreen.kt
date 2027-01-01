package com.meonjaldan.couple.feature.home

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.components.CharacterAvatar
import com.meonjaldan.couple.core.designsystem.components.WobblyRoundedRectShape
import com.meonjaldan.couple.core.designsystem.generated.Tokens
import com.meonjaldan.couple.core.designsystem.rememberCoupleFontFamily
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/**
 * 미션 1: 온보딩 설문 8문항(Figma 594:8712~594:9031) → 캐릭터 결과 화면(Figma 594:9844).
 * 결과 화면에서는 자동 이동하지 않고 '홈으로 가기' 버튼으로 진입한다.
 */
@Composable
fun UtOnboardingScreen(
    onFinish: () -> Unit,
    onSkip: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val questions = UtSampleData.onboardingQuestions
    var currentStep by remember { mutableIntStateOf(0) }
    val selectedAnswers = remember { mutableStateMapOf<Int, AttachmentCharacterType>() }
    var highlightedOptionIndex by remember { mutableStateOf<Int?>(null) }
    var isAdvancing by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val isResultStep = currentStep >= questions.size

    val gaeguBoldFont = rememberCoupleFontFamily(CoupleFontFamily.GaeguBold)
    val titleFont = rememberCoupleFontFamily(CoupleFontFamily.MemomentKkukkukk)
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val mediumFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    val regularFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardRegular)

    Column(
        modifier =
            modifier
                .fillMaxSize()
                .background(Tokens.colorBgPage)
                .statusBarsPadding()
                .navigationBarsPadding()
                .padding(horizontal = Tokens.spacingMl, vertical = Tokens.spacingCompact),
    ) {
        // 상단 바: 좌측 < 뒤로가기(1번에서는 숨김), 중앙 1 / 8, 우측 "건너뛰기"
        Box(
            modifier = Modifier.fillMaxWidth().height(40.dp),
        ) {
            if (currentStep > 0) {
                Box(
                    modifier =
                        Modifier
                            .align(Alignment.CenterStart)
                            .size(36.dp)
                            .clip(RoundedCornerShape(Tokens.radiusFull))
                            .semantics { contentDescription = "이전 질문" }
                            .clickable(enabled = !isAdvancing, role = Role.Button) {
                                highlightedOptionIndex = null
                                currentStep = (currentStep - 1).coerceAtLeast(0)
                            },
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
            }

            Text(
                text = if (!isResultStep) "${currentStep + 1} / ${questions.size}" else "캐릭터 결과",
                fontFamily = mediumFont,
                fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                fontSize = Tokens.fontSizeBody,
                color = Tokens.colorTextPrimary,
                modifier = Modifier.align(Alignment.Center),
            )

            if (!isResultStep) {
                Text(
                    text = "건너뛰기",
                    fontFamily = mediumFont,
                    fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                    fontSize = Tokens.fontSizeSubhead,
                    color = Tokens.colorTextSecondary,
                    modifier =
                        Modifier
                            .align(Alignment.CenterEnd)
                            .clip(RoundedCornerShape(Tokens.radiusSm))
                            .clickable(role = Role.Button, onClick = onSkip)
                            .padding(horizontal = Tokens.spacingSm, vertical = Tokens.spacingXs),
                )
            }
        }

        if (!isResultStep) {
            val question = questions[currentStep]
            val progressFraction = (currentStep + 1).toFloat() / questions.size.toFloat()
            val questionCardShape =
                remember(currentStep) {
                    WobblyRoundedRectShape(
                        cornerRadius = Tokens.radiusXxl,
                        amplitude = 1.dp,
                        wavelength = 6.5.dp,
                        seed = 2.1f + currentStep * 0.7f,
                    )
                }

            Spacer(modifier = Modifier.height(Tokens.spacingSm))

            // 진행 바: 트랙 #e4e4e7, 채움 Tokens.colorBorderBrand (#4aa7ef)
            Box(
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .height(6.dp)
                        .clip(RoundedCornerShape(Tokens.radiusFull))
                        .background(Tokens.colorBgMuted),
            ) {
                Box(
                    modifier =
                        Modifier
                            .fillMaxWidth(progressFraction)
                            .height(6.dp)
                            .clip(RoundedCornerShape(Tokens.radiusFull))
                            .background(Tokens.colorBorderBrand),
                )
            }

            Spacer(modifier = Modifier.height(Tokens.spacingMd))

            // 파란 손그림 질문 카드 + 우상단 모서리에 캐릭터 미니 아바타 빼꼼
            Box(modifier = Modifier.fillMaxWidth()) {
                Column(
                    modifier =
                        Modifier
                            .fillMaxWidth()
                            .padding(top = 26.dp) // tokens-ignore: Figma 시안 고유 수치
                            .clip(questionCardShape)
                            .background(Tokens.colorBgSurface)
                            .border(width = 2.dp, color = Tokens.colorBorderBrand, shape = questionCardShape)
                            .padding(horizontal = Tokens.spacingMl, vertical = 22.dp), // tokens-ignore: Figma 시안 고유 수치
                    verticalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
                ) {
                    Text(
                        text = "Q${question.number}",
                        fontFamily = gaeguBoldFont,
                        fontWeight = CoupleFontFamily.GaeguBold.defaultWeight,
                        fontSize = Tokens.fontSizeHeading,
                        color = Tokens.colorTextBrand,
                    )
                    Text(
                        text = question.question,
                        fontFamily = titleFont,
                        fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
                        fontSize = 24.sp, // tokens-ignore: Figma 시안 고유 수치
                        lineHeight = 32.sp,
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
                        size = 56.dp,
                        isPrimary = true,
                    )
                }
            }

            Spacer(modifier = Modifier.height(Tokens.spacingLg))

            // 선택지 4개: 라디오 동그라미 없이 깔끔한 흰색 둥근 카드 (cornerRadius 16, padding 18)
            Column(
                modifier = Modifier.fillMaxWidth(),
                verticalArrangement = Arrangement.spacedBy(Tokens.spacingCompact),
            ) {
                question.options.forEachIndexed { optionIndex, option ->
                    val isHighlighted = highlightedOptionIndex == optionIndex
                    val borderColor = if (isHighlighted) Tokens.colorBorderBrand else Tokens.colorBgSurface
                    val bgColor =
                        if (isHighlighted) {
                            Tokens.colorSkyAlpha25.copy(
                                alpha = 0.2f,
                            )
                        } else {
                            Tokens.colorBgSurface
                        }
                    val cardShape = RoundedCornerShape(Tokens.radiusLg)

                    Box(
                        modifier =
                            Modifier
                                .fillMaxWidth()
                                .clip(cardShape)
                                .background(bgColor)
                                .border(width = 2.dp, color = borderColor, shape = cardShape)
                                .clickable(enabled = !isAdvancing, role = Role.Button) {
                                    isAdvancing = true
                                    highlightedOptionIndex = optionIndex
                                    selectedAnswers[currentStep] = option.type
                                    scope.launch {
                                        delay(180L)
                                        highlightedOptionIndex = null
                                        currentStep += 1
                                        isAdvancing = false
                                    }
                                }.padding(18.dp), // tokens-ignore: Figma 시안 고유 수치
                    ) {
                        Text(
                            text = option.text,
                            fontFamily = mediumFont,
                            fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                            fontSize = Tokens.fontSizeBody,
                            lineHeight = 22.sp,
                            color = Tokens.colorTextPrimary,
                        )
                    }
                }
            }

            Spacer(modifier = Modifier.weight(1f))

            Text(
                text = "정답은 없어요. 떠오르는 대로 골라주세요",
                fontFamily = regularFont,
                fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                fontSize = Tokens.fontSizeLabel,
                color = Tokens.colorTextSecondary,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth().padding(bottom = Tokens.spacingMd),
            )
        } else {
            val result =
                remember(selectedAnswers.toMap()) {
                    calculateOnboardingResult(selectedAnswers)
                }
            val primary = result.primaryType
            val resultCardShape =
                remember {
                    WobblyRoundedRectShape(
                        cornerRadius = Tokens.radiusXxl,
                        amplitude = 1.dp,
                        wavelength = 6.5.dp,
                        seed = 2.7f,
                    )
                }

            Column(
                modifier =
                    Modifier
                        .weight(1f)
                        .fillMaxWidth()
                        .verticalScroll(rememberScrollState()),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.Center,
            ) {
                Spacer(modifier = Modifier.height(Tokens.spacingSm))

                Box(
                    modifier =
                        Modifier
                            .clip(RoundedCornerShape(Tokens.radiusFull))
                            .background(Tokens.colorSkyAlpha25)
                            .padding(horizontal = Tokens.spacingMd, vertical = Tokens.spacingXs),
                ) {
                    Text(
                        text = "${primary.typeLabel} · ${result.primaryPercent}%",
                        fontFamily = semiBoldFont,
                        fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                        fontSize = Tokens.fontSizeLabel,
                        color = Tokens.colorTextBrand,
                    )
                }

                Spacer(modifier = Modifier.height(Tokens.spacingSm))

                Text(
                    text = "${primary.displayName} (${primary.typeLabel})",
                    fontFamily = titleFont,
                    fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
                    fontSize = Tokens.fontSizeDisplay,
                    color = Tokens.colorTextPrimary,
                    textAlign = TextAlign.Center,
                )

                Spacer(modifier = Modifier.height(Tokens.spacingXs))

                Text(
                    text = primary.headline,
                    fontFamily = mediumFont,
                    fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                    fontSize = Tokens.fontSizeSubhead,
                    color = Tokens.colorTextSecondary,
                    textAlign = TextAlign.Center,
                )

                Spacer(modifier = Modifier.height(Tokens.spacingSm))

                CharacterAvatar(
                    assetKey = "character_me",
                    size = 200.dp,
                    isPrimary = true,
                )

                Spacer(modifier = Modifier.height(Tokens.spacingSm))

                Column(
                    modifier =
                        Modifier
                            .fillMaxWidth()
                            .clip(resultCardShape)
                            .background(Tokens.colorBgSurface)
                            .border(width = 2.dp, color = Tokens.colorBorderBrand, shape = resultCardShape)
                            .padding(Tokens.spacingMl),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(Tokens.spacingCompact),
                ) {
                    Text(
                        text = primary.description,
                        fontFamily = regularFont,
                        fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
                        fontSize = Tokens.fontSizeSubhead,
                        lineHeight = 22.sp,
                        color = Tokens.colorTextPrimary,
                        textAlign = TextAlign.Center,
                    )

                    Row(
                        horizontalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
                    ) {
                        primary.tags.forEach { tag ->
                            Box(
                                modifier =
                                    Modifier
                                        .clip(RoundedCornerShape(Tokens.radiusFull))
                                        .background(Tokens.colorBgPage)
                                        // tokens-ignore: Figma 시안 고유 수치
                                        .padding(horizontal = 10.dp, vertical = Tokens.spacingXs),
                            ) {
                                Text(
                                    text = tag,
                                    fontFamily = mediumFont,
                                    fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
                                    fontSize = Tokens.fontSizeCaption,
                                    color = Tokens.colorTextSecondary,
                                )
                            }
                        }
                    }

                    // 4유형 지수(%) 바
                    Column(
                        modifier = Modifier.fillMaxWidth().padding(top = Tokens.spacingXs),
                        verticalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
                    ) {
                        AttachmentCharacterType.entries.forEach { type ->
                            val percent = result.percentages[type] ?: 0
                            val isPrimary = type == primary
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
                            ) {
                                Text(
                                    text = "${type.displayName}(${type.typeLabel})",
                                    fontFamily = if (isPrimary) semiBoldFont else regularFont,
                                    fontWeight =
                                        if (isPrimary) {
                                            CoupleFontFamily.PretendardSemiBold.defaultWeight
                                        } else {
                                            CoupleFontFamily.PretendardRegular.defaultWeight
                                        },
                                    fontSize = Tokens.fontSizeCaption,
                                    color = if (isPrimary) Tokens.colorTextPrimary else Tokens.colorTextSecondary,
                                    modifier = Modifier.width(88.dp),
                                )
                                Box(
                                    modifier =
                                        Modifier
                                            .weight(1f)
                                            .height(8.dp)
                                            .clip(RoundedCornerShape(Tokens.radiusFull))
                                            .background(Tokens.colorBgMuted),
                                ) {
                                    Box(
                                        modifier =
                                            Modifier
                                                .fillMaxWidth((percent / 100f).coerceIn(0f, 1f))
                                                .height(8.dp)
                                                .clip(RoundedCornerShape(Tokens.radiusFull))
                                                .background(
                                                    if (isPrimary) Tokens.colorBorderBrand else Tokens.colorNeutral500,
                                                ),
                                    )
                                }
                                Text(
                                    text = "$percent%",
                                    fontFamily = if (isPrimary) semiBoldFont else regularFont,
                                    fontWeight =
                                        if (isPrimary) {
                                            CoupleFontFamily.PretendardSemiBold.defaultWeight
                                        } else {
                                            CoupleFontFamily.PretendardRegular.defaultWeight
                                        },
                                    fontSize = Tokens.fontSizeCaption,
                                    color = if (isPrimary) Tokens.colorTextBrand else Tokens.colorTextSecondary,
                                    textAlign = TextAlign.End,
                                    modifier = Modifier.width(34.dp),
                                )
                            }
                        }
                    }
                }

                Spacer(modifier = Modifier.height(Tokens.spacingLg))
            }

            // 하단 "홈으로 가기" 버튼 (자동 이동 금지)
            Box(
                modifier =
                    Modifier
                        .fillMaxWidth()
                        .padding(bottom = Tokens.spacingSm)
                        .clip(RoundedCornerShape(14.dp)) // tokens-ignore: Figma 시안 고유 수치
                        .background(Tokens.colorBgInverse)
                        .clickable(role = Role.Button, onClick = onFinish)
                        .padding(vertical = Tokens.spacingMd),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = "홈으로 가기",
                    fontFamily = semiBoldFont,
                    fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
                    fontSize = Tokens.fontSizeBody,
                    color = Tokens.colorTextInverse,
                )
            }
        }
    }
}
