package com.meonjaldan.couple.feature.home

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.draggable
import androidx.compose.foundation.gestures.rememberDraggableState
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.zIndex
import com.meonjaldan.couple.core.designsystem.CoupleFontFamily
import com.meonjaldan.couple.core.designsystem.R
import com.meonjaldan.couple.core.designsystem.components.BottomNavBar
import com.meonjaldan.couple.core.designsystem.components.BottomNavTab
import com.meonjaldan.couple.core.designsystem.components.CharacterAvatar
import com.meonjaldan.couple.core.designsystem.components.CoupleButton
import com.meonjaldan.couple.core.designsystem.components.RecordSheet
import com.meonjaldan.couple.core.designsystem.components.RecordSheetItem
import com.meonjaldan.couple.core.designsystem.components.RecordSheetQuestionState
import com.meonjaldan.couple.core.designsystem.components.SpeechBubble
import com.meonjaldan.couple.core.designsystem.components.TopNavBar
import com.meonjaldan.couple.core.designsystem.generated.Tokens
import com.meonjaldan.couple.core.designsystem.rememberCoupleFontFamily
import kotlin.math.roundToInt

@Composable
fun HomeRoute(
    viewModel: HomeViewModel,
    onNotificationTap: () -> Unit = {},
    onMenuTap: () -> Unit = {},
    onSelectTab: (BottomNavTab) -> Unit = {},
    onFabTap: () -> Unit = {},
    onHighlightTap: (HomeHighlight) -> Unit = {},
    onRecordAction: (HomeRecordAction) -> Unit = {},
    onQuestionAction: (TodayQuestionAction) -> Unit = {},
) {
    val state by viewModel.state.collectAsState()
    val selectedTab by viewModel.selectedTab.collectAsState()
    val isRecordMenuExpanded by viewModel.isRecordMenuExpanded.collectAsState()
    val questionCard by viewModel.questionCard.collectAsState()
    LaunchedEffect(viewModel) { viewModel.loadIfNeeded() }

    HomeScreen(
        state = state,
        selectedTab = selectedTab,
        isRecordMenuExpanded = isRecordMenuExpanded,
        sheetQuestion = questionCard.toSheetState(viewModel.partnerName),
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
        onQuestionAction = {
            viewModel.selectQuestionAction()?.let(onQuestionAction)
        },
        onHighlightTap = {
            viewModel.consumeHighlight()?.let(onHighlightTap)
        },
    )
}

private fun TodayQuestionCardState.toSheetState(partnerName: String): RecordSheetQuestionState =
    when (this) {
        TodayQuestionCardState.Loading -> RecordSheetQuestionState.Loading
        TodayQuestionCardState.Hidden -> RecordSheetQuestionState.Hidden
        is TodayQuestionCardState.Loaded -> RecordSheetQuestionState.Loaded(question.card(partnerName))
    }

@Composable
fun HomeScreen(
    state: HomeUiState,
    selectedTab: BottomNavTab,
    onRetry: () -> Unit,
    isRecordMenuExpanded: Boolean = false,
    sheetQuestion: RecordSheetQuestionState = RecordSheetQuestionState.Hidden,
    onNotificationTap: () -> Unit = {},
    onMenuTap: () -> Unit = {},
    onSelectTab: (BottomNavTab) -> Unit = {},
    onFabTap: () -> Unit = {},
    onCloseRecordMenu: (HomeRecordMenuCloseMethod) -> Unit = {},
    onRecordAction: (HomeRecordAction) -> Unit = {},
    onQuestionAction: () -> Unit = {},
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
            onCloseRecordMenu(HomeRecordMenuCloseMethod.Back)
        }

        AnimatedVisibility(
            visible = isRecordMenuExpanded,
            enter = fadeIn(),
            exit = fadeOut(),
        ) {
            Box(
                modifier =
                    Modifier
                        .fillMaxSize()
                        .background(Tokens.colorBgDim)
                        .semantics { contentDescription = "남기기 시트 닫기" }
                        .clickable(
                            interactionSource = remember { MutableInteractionSource() },
                            indication = null,
                            role = Role.Button,
                            onClick = { onCloseRecordMenu(HomeRecordMenuCloseMethod.Dim) },
                        ),
            )
        }

        AnimatedVisibility(
            visible = isRecordMenuExpanded,
            modifier = Modifier.align(Alignment.BottomCenter),
            enter = slideInVertically(initialOffsetY = { it }),
            exit = slideOutVertically(targetOffsetY = { it }),
        ) {
            HomeRecordSheet(
                question = sheetQuestion,
                onDragClose = { onCloseRecordMenu(HomeRecordMenuCloseMethod.Drag) },
                onQuestionAction = onQuestionAction,
                onRecordAction = onRecordAction,
            )
        }
    }
}

@Composable
private fun HomeRecordSheet(
    question: RecordSheetQuestionState,
    onDragClose: () -> Unit,
    onQuestionAction: () -> Unit,
    onRecordAction: (HomeRecordAction) -> Unit,
) {
    val density = LocalDensity.current
    val closeThresholdPx = with(density) { 80.dp.toPx() }
    var dragOffset by remember { mutableFloatStateOf(0f) }
    val animatedOffset by animateFloatAsState(targetValue = dragOffset, label = "recordSheetDrag")
    val items = remember { HomeRecordAction.entries.map { it.toSheetItem() } }

    RecordSheet(
        question = question,
        items = items,
        onQuestionAction = onQuestionAction,
        onSelectItem = { item ->
            HomeRecordAction.entries.firstOrNull { it.analyticsValue == item.id }?.let(onRecordAction)
        },
        modifier =
            Modifier
                .offset { IntOffset(0, animatedOffset.roundToInt()) }
                .draggable(
                    orientation = Orientation.Vertical,
                    state = rememberDraggableState { delta -> dragOffset = (dragOffset + delta).coerceAtLeast(0f) },
                    onDragStopped = { velocity ->
                        // 시트를 충분히 끌었거나 빠르게 내렸으면 닫는다.
                        if (dragOffset > closeThresholdPx || velocity > 1500f) onDragClose()
                        dragOffset = 0f
                    },
                ),
    )
}

private fun HomeRecordAction.toSheetItem(): RecordSheetItem {
    val (iconRes, iconSize) =
        when (this) {
            HomeRecordAction.Photo -> R.drawable.ic_record_camera to 32.dp
            HomeRecordAction.Doodle -> R.drawable.ic_record_doodle to 28.dp
            HomeRecordAction.Text -> R.drawable.ic_record_write to 24.dp
            HomeRecordAction.Voice -> R.drawable.ic_record_voice to 28.dp
        }
    return RecordSheetItem(
        id = analyticsValue,
        title = title,
        iconRes = iconRes,
        iconSize = iconSize,
        accessibilityLabel = contentDescription,
    )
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
