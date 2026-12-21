package com.meonjaldan.couple.feature.home

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.zIndex
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.components.BottomNavBar
import com.meonjaldan.couple.core.designsystem.components.BottomNavTab
import com.meonjaldan.couple.core.designsystem.components.CharacterAvatar
import com.meonjaldan.couple.core.designsystem.components.CoupleButton
import com.meonjaldan.couple.core.designsystem.components.SpeechBubble
import com.meonjaldan.couple.core.designsystem.components.TopNavBar
import com.meonjaldan.couple.core.designsystem.generated.Tokens
import com.meonjaldan.couple.core.designsystem.rememberCoupleFontFamily

@Composable
fun HomeRoute(
    viewModel: HomeViewModel,
    onNotificationTap: () -> Unit = {},
    onMenuTap: () -> Unit = {},
    onSelectTab: (BottomNavTab) -> Unit = {},
    onFabTap: () -> Unit = {},
    onHighlightTap: (HomeHighlight) -> Unit = {},
) {
    val state by viewModel.state.collectAsState()
    val selectedTab by viewModel.selectedTab.collectAsState()
    LaunchedEffect(Unit) { viewModel.load() }

    HomeScreen(
        state = state,
        selectedTab = selectedTab,
        onRetry = viewModel::load,
        onNotificationTap = onNotificationTap,
        onMenuTap = onMenuTap,
        onSelectTab = { tab ->
            viewModel.selectTab(tab)
            onSelectTab(tab)
        },
        onFabTap = {
            viewModel.tapFab()
            onFabTap()
        },
        onHighlightTap = {
            viewModel.consumeHighlight()?.let(onHighlightTap)
        },
    )
}

@Composable
fun HomeScreen(
    state: HomeUiState,
    selectedTab: BottomNavTab,
    onRetry: () -> Unit,
    onNotificationTap: () -> Unit = {},
    onMenuTap: () -> Unit = {},
    onSelectTab: (BottomNavTab) -> Unit = {},
    onFabTap: () -> Unit = {},
    onHighlightTap: () -> Unit = {},
) {
    val unreadCount = (state as? HomeUiState.Loaded)?.summary?.unreadNotificationCount ?: 0

    Column(
        modifier =
            Modifier
                .fillMaxSize()
                .background(Tokens.colorBgPage)
                .statusBarsPadding(),
    ) {
        TopNavBar(
            unreadNotificationCount = unreadCount,
            onNotificationTap = onNotificationTap,
            onMenuTap = onMenuTap,
        )

        Box(
            modifier = Modifier.weight(1f).fillMaxWidth(),
            contentAlignment = Alignment.Center,
        ) {
            when (state) {
                HomeUiState.Loading -> {
                    HomeLoadingContent()
                }

                is HomeUiState.Loaded -> {
                    HomeLoadedContent(
                        summary = state.summary,
                        onHighlightTap = onHighlightTap,
                    )
                }

                HomeUiState.Failed -> {
                    HomeFailedContent(onRetry = onRetry)
                }
            }
        }

        BottomNavBar(
            selectedTab = selectedTab,
            onSelectTab = onSelectTab,
            onFabTap = onFabTap,
        )
    }
}

@Composable
private fun HomeLoadingContent() {
    val bodyFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardMedium)
    Column(
        modifier = Modifier.padding(Tokens.spacingLg),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(Tokens.spacingMd),
    ) {
        CircularProgressIndicator(color = Tokens.colorIconPrimary)
        Text(
            text = "홈 정보를 불러오는 중이에요",
            fontFamily = bodyFont,
            fontWeight = CoupleFontFamily.PretendardMedium.defaultWeight,
            fontSize = Tokens.fontSizeSubhead,
            color = Tokens.colorTextSecondary,
        )
    }
}

@Composable
private fun HomeLoadedContent(
    summary: HomeSummary,
    onHighlightTap: () -> Unit,
) {
    val titleFont = rememberCoupleFontFamily(CoupleFontFamily.MemomentKkukkukk)

    Column(
        modifier = Modifier.fillMaxSize(),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Row(
            modifier =
                Modifier
                    .fillMaxWidth()
                    .padding(horizontal = Tokens.spacingMl, vertical = Tokens.spacingSm),
            verticalAlignment = Alignment.Top,
        ) {
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
            ) {
                CharacterAvatar(
                    assetKey = summary.partnerCharacterAssetKey,
                    size = 64.dp,
                    isPrimary = false,
                )
                Text(
                    text = "${summary.partnerName}♥",
                    fontFamily = titleFont,
                    fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
                    fontSize = Tokens.fontSizeCaption,
                    color = Tokens.colorTextTitle,
                )
            }

            Spacer(modifier = Modifier.weight(1f))

            Column(
                horizontalAlignment = Alignment.End,
                verticalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
            ) {
                Text(
                    text = "${summary.myName} ♥ ${summary.partnerName}",
                    fontFamily = titleFont,
                    fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
                    fontSize = Tokens.fontSizeSubtitle,
                    color = Tokens.colorTextTitle,
                )
                Text(
                    text = "함께한 지 D+${summary.daysTogether}",
                    fontFamily = titleFont,
                    fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
                    fontSize = Tokens.fontSizeTitle,
                    color = Tokens.colorTextTitle,
                )
            }
        }

        Spacer(modifier = Modifier.weight(1f))

        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy((-12).dp),
        ) {
            val highlight = summary.latestHighlight
            if (highlight != null) {
                SpeechBubble(
                    message = highlight.message,
                    ctaLabel = highlight.ctaLabel,
                    onCtaTap = onHighlightTap,
                    modifier = Modifier.padding(horizontal = Tokens.spacingMl).zIndex(1f),
                )
            } else {
                Box(
                    modifier =
                        Modifier
                            .padding(horizontal = Tokens.spacingMl)
                            .alpha(0f)
                            .clearAndSetSemantics {},
                ) {
                    SpeechBubble(
                        message = " ",
                        ctaLabel = " ",
                        onCtaTap = {},
                    )
                }
            }

            CharacterAvatar(
                assetKey = summary.myCharacterAssetKey,
                size = 312.dp,
                isPrimary = true,
            )
        }

        Spacer(modifier = Modifier.weight(1f))
    }
}

@Composable
private fun HomeFailedContent(onRetry: () -> Unit) {
    val semiBoldFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardSemiBold)
    val regularFont = rememberCoupleFontFamily(CoupleFontFamily.PretendardRegular)

    Column(
        modifier = Modifier.padding(Tokens.spacingLg),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(Tokens.spacingLg),
    ) {
        Text(
            text = "홈 정보를 불러오지 못했어요",
            fontFamily = semiBoldFont,
            fontWeight = CoupleFontFamily.PretendardSemiBold.defaultWeight,
            fontSize = Tokens.fontSizeBody,
            color = Tokens.colorTextPrimary,
        )
        Text(
            text = "네트워크 연결을 확인한 뒤 다시 시도해 주세요.",
            fontFamily = regularFont,
            fontWeight = CoupleFontFamily.PretendardRegular.defaultWeight,
            fontSize = Tokens.fontSizeSubhead,
            color = Tokens.colorTextSecondary,
            textAlign = TextAlign.Center,
        )
        CoupleButton(
            text = "다시 확인",
            onClick = onRetry,
            modifier = Modifier.widthIn(max = 220.dp),
        )
    }
}
