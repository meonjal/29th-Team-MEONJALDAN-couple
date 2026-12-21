package com.meonjaldan.couple.feature.home

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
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
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.zIndex
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.R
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
    onRecordAction: (HomeRecordAction) -> Unit = {},
) {
    val state by viewModel.state.collectAsState()
    val selectedTab by viewModel.selectedTab.collectAsState()
    val isRecordMenuExpanded by viewModel.isRecordMenuExpanded.collectAsState()
    LaunchedEffect(viewModel) { viewModel.loadIfNeeded() }

    HomeScreen(
        state = state,
        selectedTab = selectedTab,
        isRecordMenuExpanded = isRecordMenuExpanded,
        onRetry = viewModel::load,
        onNotificationTap = onNotificationTap,
        onMenuTap = onMenuTap,
        onSelectTab = { tab ->
            viewModel.selectTab(tab)
            onSelectTab(tab)
        },
        onFabTap = {
            if (viewModel.tapFab()) {
                onFabTap()
            }
        },
        onCloseRecordMenu = viewModel::closeRecordMenu,
        onRecordAction = { action ->
            if (viewModel.selectRecordAction(action)) {
                onRecordAction(action)
            }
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
    isRecordMenuExpanded: Boolean = false,
    onNotificationTap: () -> Unit = {},
    onMenuTap: () -> Unit = {},
    onSelectTab: (BottomNavTab) -> Unit = {},
    onFabTap: () -> Unit = {},
    onCloseRecordMenu: (HomeRecordMenuCloseMethod) -> Unit = {},
    onRecordAction: (HomeRecordAction) -> Unit = {},
    onHighlightTap: () -> Unit = {},
) {
    val unreadCount = (state as? HomeUiState.Loaded)?.summary?.unreadNotificationCount ?: 0

    Box(modifier = Modifier.fillMaxSize()) {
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

        BackHandler(enabled = isRecordMenuExpanded) {
            onCloseRecordMenu(HomeRecordMenuCloseMethod.Dim)
        }

        AnimatedVisibility(
            visible = isRecordMenuExpanded,
            enter = fadeIn(),
            exit = fadeOut(),
        ) {
            HomeRecordSpeedDialOverlay(
                onDismiss = onCloseRecordMenu,
                onSelectAction = onRecordAction,
            )
        }
    }
}

@Composable
private fun HomeRecordSpeedDialOverlay(
    onDismiss: (HomeRecordMenuCloseMethod) -> Unit,
    onSelectAction: (HomeRecordAction) -> Unit,
) {
    Box(
        modifier =
            Modifier
                .fillMaxSize()
                .background(Tokens.colorBgDim)
                .semantics { contentDescription = "기록 메뉴 닫기" }
                .clickable(
                    interactionSource = remember { MutableInteractionSource() },
                    indication = null,
                    role = Role.Button,
                    onClick = { onDismiss(HomeRecordMenuCloseMethod.Dim) },
                ),
        contentAlignment = Alignment.BottomEnd,
    ) {
        Column(
            modifier =
                Modifier
                    .navigationBarsPadding()
                    .padding(end = Tokens.spacingCompact, bottom = Tokens.spacingSm),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(Tokens.spacingCompact),
        ) {
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(Tokens.spacingSm),
            ) {
                HomeRecordAction.entries.forEach { action ->
                    val (iconRes, iconWidth, iconHeight) =
                        when (action) {
                            HomeRecordAction.Question -> Triple(R.drawable.ic_record_question, 30.dp, 27.dp)
                            HomeRecordAction.Write -> Triple(R.drawable.ic_record_write, 28.dp, 28.dp)
                            HomeRecordAction.Doodle -> Triple(R.drawable.ic_record_doodle, 28.dp, 28.dp)
                            HomeRecordAction.Camera -> Triple(R.drawable.ic_record_camera, 32.dp, 32.dp)
                        }

                    Box(
                        modifier =
                            Modifier
                                .size(60.dp)
                                .shadow(
                                    elevation = 4.dp,
                                    shape = CircleShape,
                                    ambientColor = Tokens.colorShadowFab,
                                    spotColor = Tokens.colorShadowFab,
                                ).clip(CircleShape)
                                .background(Tokens.colorBgSubtle)
                                .semantics { contentDescription = action.contentDescription }
                                .clickable(role = Role.Button) { onSelectAction(action) },
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(
                            painter = painterResource(id = iconRes),
                            contentDescription = null,
                            tint = Tokens.colorIconPrimary,
                            modifier = Modifier.size(width = iconWidth, height = iconHeight),
                        )
                    }
                }
            }

            Box(
                modifier =
                    Modifier
                        .size(60.dp)
                        .clip(CircleShape)
                        .background(Tokens.colorBgInverse)
                        .semantics { contentDescription = "기록 메뉴 닫기" }
                        .clickable(role = Role.Button) { onDismiss(HomeRecordMenuCloseMethod.Chevron) },
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    painter = painterResource(id = R.drawable.ic_chevron_down),
                    contentDescription = null,
                    tint = Tokens.colorIconInverse,
                    modifier = Modifier.size(24.dp),
                )
            }
        }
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
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
                Text(
                    text = "함께한 지 D+${summary.daysTogether}",
                    fontFamily = titleFont,
                    fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
                    fontSize = Tokens.fontSizeTitle,
                    color = Tokens.colorTextTitle,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
            }
        }

        Spacer(modifier = Modifier.weight(1f))

        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(-Tokens.spacingCompact),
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
                        ctaEnabled = false,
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
