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
import androidx.compose.foundation.layout.BoxScope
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
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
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
import com.meonjaldan.couple.core.designsystem.components.CoupleToast
import com.meonjaldan.couple.core.designsystem.components.EmotionCallOverlay
import com.meonjaldan.couple.core.designsystem.components.EmotionOption
import com.meonjaldan.couple.core.designsystem.components.EmotionReplySheet
import com.meonjaldan.couple.core.designsystem.components.RecordSheet
import com.meonjaldan.couple.core.designsystem.components.RecordSheetItem
import com.meonjaldan.couple.core.designsystem.components.RecordSheetQuestionState
import com.meonjaldan.couple.core.designsystem.components.SpeechBubble
import com.meonjaldan.couple.core.designsystem.components.TopNavBar
import com.meonjaldan.couple.core.designsystem.generated.Tokens
import com.meonjaldan.couple.core.designsystem.rememberCoupleFontFamily
import kotlinx.coroutines.delay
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
    val latestReceivedEmotion by viewModel.latestReceivedEmotion.collectAsState()
    val emotionCallState by viewModel.emotionCallState.collectAsState()
    val isEmotionReplySheetPresented by viewModel.isEmotionReplySheetPresented.collectAsState()
    val isSendingEmotion by viewModel.isSendingEmotion.collectAsState()
    val repliedEmotionBubbleText by viewModel.repliedEmotionBubbleText.collectAsState()
    val toast by viewModel.toast.collectAsState()
    val showOnboarding by viewModel.showOnboarding.collectAsState()
    val homeVariant by viewModel.homeVariant.collectAsState()
    val variantBFilter by viewModel.variantBFilter.collectAsState()
    val diaryRecords by viewModel.diaryRecords.collectAsState()
    val activeUtSheet by viewModel.activeUtSheet.collectAsState()
    val currentTodayQuestion by viewModel.currentTodayQuestion.collectAsState()
    val myTodayAnswer by viewModel.myTodayAnswer.collectAsState()
    val myTodayAnswerHasPhoto by viewModel.myTodayAnswerHasPhoto.collectAsState()
    val selectedQuestionReactions by viewModel.selectedQuestionReactions.collectAsState()
    val questionComments by viewModel.questionComments.collectAsState()
    LaunchedEffect(viewModel) { viewModel.loadIfNeeded() }

    LaunchedEffect(toast?.id) {
        if (toast != null) {
            delay(2500L)
            viewModel.dismissToast()
        }
    }

    val unreadEmotion = latestReceivedEmotion?.takeIf { it.isUnread }
    val activeBubble = viewModel.activeBubble(state, latestReceivedEmotion, repliedEmotionBubbleText)

    HomeScreen(
        state = state,
        selectedTab = selectedTab,
        isRecordMenuExpanded = isRecordMenuExpanded,
        sheetQuestion = questionCard.toSheetState(viewModel.partnerName),
        unreadEmotion = unreadEmotion,
        activeBubble = activeBubble,
        emotionCallState = emotionCallState,
        isEmotionReplySheetPresented = isEmotionReplySheetPresented,
        isSendingEmotion = isSendingEmotion,
        toast = toast,
        showOnboarding = showOnboarding,
        homeVariant = homeVariant,
        variantBFilter = variantBFilter,
        diaryRecords = diaryRecords,
        activeUtSheet = activeUtSheet,
        currentTodayQuestion = currentTodayQuestion,
        myTodayAnswer = myTodayAnswer,
        myTodayAnswerHasPhoto = myTodayAnswerHasPhoto,
        selectedQuestionReactions = selectedQuestionReactions,
        questionComments = questionComments,
        onRetry = viewModel::load,
        onNotificationTap = onNotificationTap,
        onMenuTap = {
            viewModel.openUtSettings()
            onMenuTap()
        },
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
                viewModel.handleRecordActionForUt(action)
                onRecordAction(action)
            }
        },
        onQuestionAction = {
            viewModel.selectQuestionAction()?.let { action ->
                viewModel.handleTodayQuestionAction(action)
                onQuestionAction(action)
            }
        },
        onHighlightTap = {
            viewModel.consumeHighlight()?.let { highlight ->
                viewModel.openPartnerLatestRecord(highlight.targetId)
                onHighlightTap(highlight)
            }
        },
        onPartnerAvatarTap = viewModel::openEmotionCall,
        onOpenEmotionReplySheet = viewModel::openEmotionReplySheet,
        onSendEmotionFromCall = viewModel::sendEmotionFromCall,
        onCloseEmotionCall = viewModel::closeEmotionCall,
        onSendEmotionFromReplySheet = viewModel::sendEmotionFromReplySheet,
        onCloseEmotionReplySheet = viewModel::closeEmotionReplySheet,
        onCompleteOnboarding = viewModel::completeOnboarding,
        onReplayOnboarding = viewModel::openOnboarding,
        onSelectHomeVariant = viewModel::selectHomeVariant,
        onSelectVariantBFilter = viewModel::selectVariantBFilter,
        onRecordTap = viewModel::openRecordDetail,
        onGoToTodayQuestion = viewModel::openTodayQuestionFromDetail,
        onSubmitTodayQuestionAnswer = viewModel::submitTodayQuestionAnswer,
        onToggleQuestionReaction = viewModel::toggleQuestionReaction,
        onAddQuestionComment = viewModel::addQuestionComment,
        onResetTodayQuestion = viewModel::resetTodayQuestionForUt,
        onSubmitPhotoRecord = viewModel::submitPhotoRecord,
        onCloseUtSheet = viewModel::closeUtSheet,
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
    unreadEmotion: EmotionItem? = null,
    activeBubble: HomeBubbleContent? =
        (state as? HomeUiState.Loaded)?.summary?.latestHighlight?.let { HomeBubbleContent.Highlight(it) },
    emotionCallState: EmotionCallState = EmotionCallState.Closed,
    isEmotionReplySheetPresented: Boolean = false,
    isSendingEmotion: Boolean = false,
    toast: HomeToast? = null,
    showOnboarding: Boolean = false,
    homeVariant: HomeVariant = HomeVariant.VariantA,
    variantBFilter: VariantBRecordFilter = VariantBRecordFilter.All,
    diaryRecords: List<UtDiaryRecord> = emptyList(),
    activeUtSheet: UtActiveSheet = UtActiveSheet.None,
    currentTodayQuestion: TodayQuestion =
        TodayQuestion(
            number = 23,
            content = "요즘 나를 가장 설레게 하는 순간은 언제야?",
            myAnswered = false,
            partnerAnswered = true,
        ),
    myTodayAnswer: String? = null,
    myTodayAnswerHasPhoto: Boolean = true,
    selectedQuestionReactions: Set<String> = emptySet(),
    questionComments: List<UtQuestionComment> = emptyList(),
    onNotificationTap: () -> Unit = {},
    onMenuTap: () -> Unit = {},
    onSelectTab: (BottomNavTab) -> Unit = {},
    onFabTap: () -> Unit = {},
    onCloseRecordMenu: (HomeSheetCloseMethod) -> Unit = {},
    onRecordAction: (HomeRecordAction) -> Unit = {},
    onQuestionAction: () -> Unit = {},
    onHighlightTap: () -> Unit = {},
    onPartnerAvatarTap: () -> Unit = {},
    onOpenEmotionReplySheet: () -> Unit = {},
    onSendEmotionFromCall: (EmotionType) -> Unit = {},
    onCloseEmotionCall: (EmotionCallCloseMethod) -> Unit = {},
    onSendEmotionFromReplySheet: (EmotionType) -> Unit = {},
    onCloseEmotionReplySheet: (HomeSheetCloseMethod) -> Unit = {},
    onCompleteOnboarding: () -> Unit = {},
    onReplayOnboarding: () -> Unit = {},
    onSelectHomeVariant: (HomeVariant) -> Unit = {},
    onSelectVariantBFilter: (VariantBRecordFilter) -> Unit = {},
    onRecordTap: (UtDiaryRecord) -> Unit = {},
    onGoToTodayQuestion: () -> Unit = {},
    onSubmitTodayQuestionAnswer: (String, Boolean) -> Unit = { _, _ -> },
    onToggleQuestionReaction: (String) -> Unit = {},
    onAddQuestionComment: (String) -> Unit = {},
    onResetTodayQuestion: () -> Unit = {},
    onSubmitPhotoRecord: (List<UtPhotoAsset>, String, Boolean) -> Unit = { _, _, _ -> },
    onCloseUtSheet: () -> Unit = {},
) {
    val unreadCount = (state as? HomeUiState.Loaded)?.summary?.unreadNotificationCount ?: 0
    val loadedSummary = (state as? HomeUiState.Loaded)?.summary
    val myName = loadedSummary?.myName ?: UtSampleData.MY_NAME
    val partnerName = loadedSummary?.partnerName ?: UtSampleData.PARTNER_NAME
    val partnerAssetKey = loadedSummary?.partnerCharacterAssetKey ?: "character_partner"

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

            if (selectedTab == BottomNavTab.Home && state is HomeUiState.Loaded) {
                HomeVariantToggle(
                    selectedVariant = homeVariant,
                    onSelectVariant = onSelectHomeVariant,
                )
            }

            Box(
                modifier = Modifier.weight(1f).fillMaxWidth(),
                contentAlignment = Alignment.Center,
            ) {
                if (selectedTab == BottomNavTab.Record) {
                    UtRecordTabContent(
                        partnerName = partnerName,
                        records = diaryRecords,
                        onRecordTap = onRecordTap,
                        myName = myName,
                        onQuestionTap = onGoToTodayQuestion,
                    )
                } else {
                    when (state) {
                        HomeUiState.Loading -> {
                            HomeLoadingContent()
                        }

                        is HomeUiState.Loaded -> {
                            when (homeVariant) {
                                HomeVariant.VariantA -> {
                                    HomeLoadedContent(
                                        summary = state.summary,
                                        unreadEmotion = unreadEmotion,
                                        activeBubble = activeBubble,
                                        onPartnerAvatarTap = onPartnerAvatarTap,
                                        onOpenEmotionReplySheet = onOpenEmotionReplySheet,
                                        onHighlightTap = onHighlightTap,
                                    )
                                }

                                HomeVariant.VariantB -> {
                                    HomeVariantBContent(
                                        partnerName = state.summary.partnerName,
                                        daysTogether = state.summary.daysTogether,
                                        records = diaryRecords,
                                        selectedFilter = variantBFilter,
                                        onSelectFilter = onSelectVariantBFilter,
                                        onRecordTap = onRecordTap,
                                        todayQuestion = currentTodayQuestion,
                                        myTodayAnswer = myTodayAnswer,
                                        onQuestionTap = onGoToTodayQuestion,
                                    )
                                }
                            }
                        }

                        HomeUiState.Failed -> {
                            HomeFailedContent(onRetry = onRetry)
                        }
                    }
                }
            }

            BottomNavBar(
                selectedTab = selectedTab,
                onSelectTab = onSelectTab,
                onFabTap = onFabTap,
            )
        }

        BackHandler(enabled = emotionCallState.isPresented) {
            onCloseEmotionCall(EmotionCallCloseMethod.Back)
        }

        BackHandler(enabled = isEmotionReplySheetPresented && !emotionCallState.isPresented) {
            onCloseEmotionReplySheet(HomeSheetCloseMethod.Back)
        }

        BackHandler(enabled = activeUtSheet !is UtActiveSheet.None && !emotionCallState.isPresented) {
            onCloseUtSheet()
        }

        BackHandler(
            enabled =
                isRecordMenuExpanded && activeUtSheet is UtActiveSheet.None && !isEmotionReplySheetPresented &&
                    !emotionCallState.isPresented,
        ) {
            onCloseRecordMenu(HomeSheetCloseMethod.Back)
        }

        HomeDraggableSheetOverlay(
            visible = isRecordMenuExpanded,
            dismissDescription = "남기기 시트 닫기",
            dragLabel = "recordSheetDrag",
            onDismiss = onCloseRecordMenu,
        ) { sheetModifier ->
            val items = remember { HomeRecordAction.entries.map { it.toSheetItem() } }
            RecordSheet(
                question = sheetQuestion,
                items = items,
                onQuestionAction = onQuestionAction,
                onSelectItem = { item ->
                    HomeRecordAction.entries.firstOrNull { it.analyticsValue == item.id }?.let(onRecordAction)
                },
                modifier = sheetModifier,
            )
        }

        HomeDraggableSheetOverlay(
            visible = isEmotionReplySheetPresented,
            dismissDescription = "감정 답장 시트 닫기",
            dragLabel = "emotionReplySheetDrag",
            onDismiss = onCloseEmotionReplySheet,
        ) { sheetModifier ->
            val receivedType = unreadEmotion?.type
            val options =
                remember(receivedType) {
                    EmotionType.entries.map { type ->
                        EmotionOption(
                            id = type.apiValue,
                            label = type.displayLabel(receivedType),
                            iconRes = type.iconRes,
                            accessibilityLabel = type.accessibilityLabel,
                        )
                    }
                }
            EmotionReplySheet(
                title = "${partnerName}에게 나도 마음 보내기",
                options = options,
                highlightedId = receivedType?.apiValue,
                isSending = isSendingEmotion,
                onSelectOption = { option ->
                    EmotionType.entries.firstOrNull { it.apiValue == option.id }?.let(onSendEmotionFromReplySheet)
                },
                modifier = sheetModifier,
            )
        }

        AnimatedVisibility(
            visible = emotionCallState.isPresented,
            enter = fadeIn(),
            exit = fadeOut(),
        ) {
            HomeEmotionCallOverlay(
                partnerName = partnerName,
                partnerAssetKey = partnerAssetKey,
                emotionCallState = emotionCallState,
                isSending = isSendingEmotion,
                onSelectEmotion = onSendEmotionFromCall,
                onClose = { onCloseEmotionCall(EmotionCallCloseMethod.Button) },
            )
        }

        val isBottomUtSheet =
            activeUtSheet is UtActiveSheet.RecordDetail || activeUtSheet is UtActiveSheet.Settings
        var lastBottomUtSheet by remember { mutableStateOf<UtActiveSheet>(UtActiveSheet.None) }
        if (isBottomUtSheet) {
            lastBottomUtSheet = activeUtSheet
        }
        HomeDraggableSheetOverlay(
            visible = isBottomUtSheet,
            dismissDescription = "시트 닫기",
            dragLabel = "utSheetDrag",
            onDismiss = { onCloseUtSheet() },
        ) { sheetModifier ->
            when (val sheet = lastBottomUtSheet) {
                is UtActiveSheet.RecordDetail -> {
                    UtRecordDetailSheet(
                        record = sheet.record,
                        hasAnsweredTodayQuestion = currentTodayQuestion.myAnswered,
                        onGoToTodayQuestion = onGoToTodayQuestion,
                        onDismiss = onCloseUtSheet,
                        modifier = sheetModifier,
                    )
                }

                UtActiveSheet.Settings -> {
                    UtSettingsSheet(
                        selectedVariant = homeVariant,
                        onReplayOnboarding = onReplayOnboarding,
                        onSelectVariant = onSelectHomeVariant,
                        onResetTodayQuestion = onResetTodayQuestion,
                        onDismiss = onCloseUtSheet,
                        modifier = sheetModifier,
                    )
                }

                UtActiveSheet.QuestionAnswer,
                UtActiveSheet.QuestionReveal,
                UtActiveSheet.PhotoCompose,
                UtActiveSheet.None,
                -> {
                    Unit
                }
            }
        }

        val isFullScreenUtModal =
            activeUtSheet is UtActiveSheet.QuestionAnswer ||
                activeUtSheet is UtActiveSheet.QuestionReveal ||
                activeUtSheet is UtActiveSheet.PhotoCompose
        var lastFullScreenUtModal by remember { mutableStateOf<UtActiveSheet>(UtActiveSheet.None) }
        if (isFullScreenUtModal) {
            lastFullScreenUtModal = activeUtSheet
        }
        AnimatedVisibility(
            visible = isFullScreenUtModal,
            modifier = Modifier.zIndex(15f),
            enter = slideInVertically(initialOffsetY = { it }) + fadeIn(),
            exit = slideOutVertically(targetOffsetY = { it }) + fadeOut(),
        ) {
            when (lastFullScreenUtModal) {
                UtActiveSheet.QuestionAnswer -> {
                    TodayQuestionAnswerScreen(
                        question = currentTodayQuestion,
                        partnerName = partnerName,
                        onSubmitAnswer = onSubmitTodayQuestionAnswer,
                        onDismiss = onCloseUtSheet,
                    )
                }

                UtActiveSheet.QuestionReveal -> {
                    TodayQuestionRevealScreen(
                        question = currentTodayQuestion,
                        myName = myName,
                        partnerName = partnerName,
                        myAnswer = myTodayAnswer ?: "너랑 데이트 하러 가는 모든 순간이 설레 꺆 ><",
                        myAnswerHasPhoto = myTodayAnswerHasPhoto,
                        partnerAnswer = UtSampleData.PARTNER_TODAY_ANSWER,
                        selectedReactions = selectedQuestionReactions,
                        comments = questionComments,
                        onToggleReaction = onToggleQuestionReaction,
                        onSubmitComment = onAddQuestionComment,
                        onDismiss = onCloseUtSheet,
                    )
                }

                UtActiveSheet.PhotoCompose -> {
                    PhotoComposeScreen(
                        todayQuestion = currentTodayQuestion,
                        onSubmitPhoto = onSubmitPhotoRecord,
                        onDismiss = onCloseUtSheet,
                    )
                }

                is UtActiveSheet.RecordDetail,
                UtActiveSheet.Settings,
                UtActiveSheet.None,
                -> {
                    Unit
                }
            }
        }

        AnimatedVisibility(
            visible = showOnboarding,
            modifier = Modifier.zIndex(20f),
            enter = fadeIn(),
            exit = fadeOut(),
        ) {
            UtOnboardingScreen(
                onFinish = onCompleteOnboarding,
                onSkip = onCompleteOnboarding,
            )
        }

        var lastToast by remember { mutableStateOf<HomeToast?>(null) }
        if (toast != null) {
            lastToast = toast
        }
        AnimatedVisibility(
            visible = toast != null,
            modifier =
                Modifier
                    .align(Alignment.BottomCenter)
                    .padding(horizontal = Tokens.spacingMl, vertical = Tokens.spacingXl)
                    .zIndex(10f),
            enter = fadeIn() + slideInVertically(initialOffsetY = { it / 2 }),
            exit = fadeOut() + slideOutVertically(targetOffsetY = { it / 2 }),
        ) {
            lastToast?.let { activeToast ->
                CoupleToast(
                    message = activeToast.message,
                    style = activeToast.style,
                )
            }
        }
    }
}

@Composable
private fun BoxScope.HomeDraggableSheetOverlay(
    visible: Boolean,
    dismissDescription: String,
    dragLabel: String,
    onDismiss: (HomeSheetCloseMethod) -> Unit,
    content: @Composable (Modifier) -> Unit,
) {
    AnimatedVisibility(
        visible = visible,
        enter = fadeIn(),
        exit = fadeOut(),
    ) {
        Box(
            modifier =
                Modifier
                    .fillMaxSize()
                    .background(Tokens.colorBgDim)
                    .semantics { contentDescription = dismissDescription }
                    .clickable(
                        interactionSource = remember { MutableInteractionSource() },
                        indication = null,
                        role = Role.Button,
                        onClick = { onDismiss(HomeSheetCloseMethod.Dim) },
                    ),
        )
    }

    AnimatedVisibility(
        visible = visible,
        modifier = Modifier.align(Alignment.BottomCenter),
        enter = slideInVertically(initialOffsetY = { it }),
        exit = slideOutVertically(targetOffsetY = { it }),
    ) {
        val density = LocalDensity.current
        val closeThresholdPx = with(density) { 80.dp.toPx() }
        var dragOffset by remember { mutableFloatStateOf(0f) }
        val animatedOffset by animateFloatAsState(targetValue = dragOffset, label = dragLabel)

        content(
            Modifier
                .offset { IntOffset(0, animatedOffset.roundToInt()) }
                .draggable(
                    orientation = Orientation.Vertical,
                    state = rememberDraggableState { delta -> dragOffset = (dragOffset + delta).coerceAtLeast(0f) },
                    onDragStopped = { velocity ->
                        // 시트를 충분히 끌었거나 빠르게 내렸으면 닫는다.
                        if (dragOffset > closeThresholdPx || velocity > 1500f) {
                            onDismiss(HomeSheetCloseMethod.Drag)
                        }
                        dragOffset = 0f
                    },
                ),
        )
    }
}

@Composable
private fun HomeEmotionCallOverlay(
    partnerName: String,
    partnerAssetKey: String,
    emotionCallState: EmotionCallState,
    isSending: Boolean,
    onSelectEmotion: (EmotionType) -> Unit,
    onClose: () -> Unit,
) {
    var elapsedSeconds by remember { mutableIntStateOf(0) }
    LaunchedEffect(Unit) {
        elapsedSeconds = 0
        while (true) {
            delay(1000L)
            elapsedSeconds += 1
        }
    }

    val receivedType = (emotionCallState as? EmotionCallState.ReceivedCall)?.received?.type
    val selectedType = (emotionCallState as? EmotionCallState.Sent)?.type
    val subtitle =
        when (emotionCallState) {
            is EmotionCallState.Sent -> {
                "${partnerName}에게 마음이 전해졌어요"
            }

            is EmotionCallState.ReceivedCall -> {
                "${partnerName}가 '${emotionCallState.received.type.label}'를 보냈어요"
            }

            EmotionCallState.Send, EmotionCallState.Closed -> {
                "${partnerName}에게 마음을 보내보세요"
            }
        }
    val bubbleText =
        when (emotionCallState) {
            is EmotionCallState.Sent -> {
                "${emotionCallState.type.label} ${emotionCallState.type.emoji}"
            }

            is EmotionCallState.ReceivedCall -> {
                "${emotionCallState.received.type.label} ${emotionCallState.received.type.emoji}"
            }

            EmotionCallState.Send, EmotionCallState.Closed -> {
                null
            }
        }
    val options =
        remember(receivedType) {
            EmotionType.entries.map { type ->
                EmotionOption(
                    id = type.apiValue,
                    label = type.displayLabel(receivedType),
                    iconRes = type.iconRes,
                    accessibilityLabel = type.accessibilityLabel,
                )
            }
        }
    val minutes = elapsedSeconds / 60
    val secs = elapsedSeconds % 60
    val elapsedText = "%02d : %02d".format(minutes, secs)

    EmotionCallOverlay(
        partnerName = partnerName,
        partnerAssetKey = partnerAssetKey,
        elapsedText = elapsedText,
        subtitle = subtitle,
        bubbleText = bubbleText,
        options = options,
        selectedId = selectedType?.apiValue,
        highlightedId = receivedType?.apiValue,
        isSending = isSending,
        onSelectOption = { option ->
            EmotionType.entries.firstOrNull { it.apiValue == option.id }?.let(onSelectEmotion)
        },
        onClose = onClose,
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
    unreadEmotion: EmotionItem?,
    activeBubble: HomeBubbleContent?,
    onPartnerAvatarTap: () -> Unit,
    onOpenEmotionReplySheet: () -> Unit,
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
            val avatarDescription =
                if (unreadEmotion != null) {
                    "${summary.partnerName}이 보낸 ${unreadEmotion.type.label} 확인하기"
                } else {
                    "${summary.partnerName}에게 마음 보내기"
                }
            Column(
                modifier =
                    Modifier
                        .clearAndSetSemantics { contentDescription = avatarDescription }
                        .clickable(role = Role.Button, onClick = onPartnerAvatarTap),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(Tokens.spacingXs),
            ) {
                CharacterAvatar(
                    assetKey = summary.partnerCharacterAssetKey,
                    size = 64.dp,
                    isPrimary = false,
                    isHighlighted = unreadEmotion != null,
                    badgeIconRes = unreadEmotion?.type?.iconRes,
                )
                Text(
                    text = "${summary.partnerName}♥",
                    fontFamily = titleFont,
                    fontWeight = CoupleFontFamily.MemomentKkukkukk.defaultWeight,
                    fontSize = Tokens.fontSizeCaption,
                    color = Tokens.colorTextTitle,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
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
            when (activeBubble) {
                is HomeBubbleContent.ReceivedEmotion -> {
                    SpeechBubble(
                        message = activeBubble.message,
                        ctaLabel = activeBubble.ctaLabel,
                        onCtaTap = onOpenEmotionReplySheet,
                        modifier = Modifier.padding(horizontal = Tokens.spacingMl).zIndex(1f),
                    )
                }

                is HomeBubbleContent.RepliedEmotion -> {
                    SpeechBubble(
                        message = activeBubble.message,
                        modifier = Modifier.padding(horizontal = Tokens.spacingMl).zIndex(1f),
                    )
                }

                is HomeBubbleContent.Highlight -> {
                    SpeechBubble(
                        message = activeBubble.highlight.message,
                        ctaLabel = activeBubble.highlight.ctaLabel,
                        onCtaTap = onHighlightTap,
                        modifier = Modifier.padding(horizontal = Tokens.spacingMl).zIndex(1f),
                    )
                }

                null -> {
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
