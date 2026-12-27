package com.meonjaldan.couple.feature.home

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.meonjaldan.couple.core.designsystem.components.BottomNavTab
import com.meonjaldan.couple.core.designsystem.components.CoupleToastStyle
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

enum class HomeHighlightType {
    DIARY,
    HEART,
}

enum class HomeSheetCloseMethod(
    val analyticsValue: String,
) {
    Dim("dim"),
    Drag("drag"),
    Back("back"),
}

typealias HomeRecordMenuCloseMethod = HomeSheetCloseMethod

enum class HomeRecordAction(
    val analyticsValue: String,
    val title: String,
) {
    Photo("photo", "사진"),
    Doodle("doodle", "낙서"),
    Text("text", "텍스트"),
    Voice("voice", "음성"),
    ;

    val contentDescription: String get() = "$title 남기기"
}

data class HomeHighlight(
    val type: HomeHighlightType,
    val message: String,
    val ctaLabel: String,
    val targetId: String,
)

data class HomeSummary(
    val myName: String,
    val partnerName: String,
    val daysTogether: Int,
    val unreadNotificationCount: Int,
    val myCharacterAssetKey: String,
    val partnerCharacterAssetKey: String,
    val latestHighlight: HomeHighlight?,
)

/** 홈 요약 조회. 테스트에서 가짜 구현으로 바꿀 수 있게 인터페이스로 둔다. */
fun interface HomeFetcher {
    suspend fun fetchHome(): HomeSummary
}

/**
 * 업무 도메인별 API(`users`, `couples`, `notifications`, `activities`)가 준비되기 전까지
 * 홈 화면 개발·검증에 사용하는 로컬 기본 어댑터.
 * 도메인 API가 추가되면 `HomeFetcher`를 구현하는 도메인 조합 어댑터로 교체한다.
 */
class PreviewHomeFetcher : HomeFetcher {
    override suspend fun fetchHome(): HomeSummary =
        HomeSummary(
            myName = "지민",
            partnerName = "서준",
            daysTogether = 128,
            unreadNotificationCount = 2,
            myCharacterAssetKey = "character_me",
            partnerCharacterAssetKey = "character_partner",
            latestHighlight =
                HomeHighlight(
                    type = HomeHighlightType.DIARY,
                    message = "서준님이 오늘의 일기를 남겼어요",
                    ctaLabel = "읽기",
                    targetId = "diary-2026-12-20",
                ),
        )
}

sealed interface HomeUiState {
    data object Loading : HomeUiState

    data class Loaded(
        val summary: HomeSummary,
    ) : HomeUiState

    data object Failed : HomeUiState
}

class HomeViewModel(
    private val fetcher: HomeFetcher,
    private val questionFetcher: TodayQuestionFetcher = PreviewTodayQuestionFetcher(),
    private val emotionRepository: EmotionRepository = PreviewEmotionRepository(),
    private val analytics: AnalyticsTracker = NoopAnalyticsTracker,
) : ViewModel() {
    private val _state = MutableStateFlow<HomeUiState>(HomeUiState.Loading)
    val state: StateFlow<HomeUiState> = _state.asStateFlow()

    private val _selectedTab = MutableStateFlow(BottomNavTab.Home)
    val selectedTab: StateFlow<BottomNavTab> = _selectedTab.asStateFlow()

    private val _isRecordMenuExpanded = MutableStateFlow(false)
    val isRecordMenuExpanded: StateFlow<Boolean> = _isRecordMenuExpanded.asStateFlow()

    private val _questionCard = MutableStateFlow<TodayQuestionCardState>(TodayQuestionCardState.Hidden)
    val questionCard: StateFlow<TodayQuestionCardState> = _questionCard.asStateFlow()

    private val _latestReceivedEmotion = MutableStateFlow<EmotionItem?>(null)
    val latestReceivedEmotion: StateFlow<EmotionItem?> = _latestReceivedEmotion.asStateFlow()

    private val _latestSentEmotion = MutableStateFlow<EmotionItem?>(null)
    val latestSentEmotion: StateFlow<EmotionItem?> = _latestSentEmotion.asStateFlow()

    private val _emotionCallState = MutableStateFlow<EmotionCallState>(EmotionCallState.Closed)
    val emotionCallState: StateFlow<EmotionCallState> = _emotionCallState.asStateFlow()

    private val _isEmotionReplySheetPresented = MutableStateFlow(false)
    val isEmotionReplySheetPresented: StateFlow<Boolean> = _isEmotionReplySheetPresented.asStateFlow()

    private val _isSendingEmotion = MutableStateFlow(false)
    val isSendingEmotion: StateFlow<Boolean> = _isSendingEmotion.asStateFlow()

    private val _repliedEmotionBubbleText = MutableStateFlow<String?>(null)
    val repliedEmotionBubbleText: StateFlow<String?> = _repliedEmotionBubbleText.asStateFlow()

    private val _toast = MutableStateFlow<HomeToast?>(null)
    val toast: StateFlow<HomeToast?> = _toast.asStateFlow()

    /** 카드의 상대 이름. 홈 요약을 아직 못 받았으면 "상대"로 쓴다. */
    val partnerName: String
        get() = (_state.value as? HomeUiState.Loaded)?.summary?.partnerName ?: "상대"

    val unreadReceivedEmotion: EmotionItem?
        get() = _latestReceivedEmotion.value?.takeIf { it.isUnread }

    /** 홈 중앙 말풍선 표시 우선순위: 미확인 수신 감정 > 방금 답장 완료 문구 > 기존 일기 하이라이트. */
    fun activeBubble(
        uiState: HomeUiState = _state.value,
        received: EmotionItem? = _latestReceivedEmotion.value,
        repliedText: String? = _repliedEmotionBubbleText.value,
    ): HomeBubbleContent? {
        val unread = received?.takeIf { it.isUnread }
        if (unread != null) {
            val name = (uiState as? HomeUiState.Loaded)?.summary?.partnerName ?: "상대"
            return HomeBubbleContent.ReceivedEmotion(
                emotion = unread,
                message = "${name}가 '${unread.type.label}'를 보냈어!",
                ctaLabel = "나도 보내기",
            )
        }
        if (repliedText != null) {
            return HomeBubbleContent.RepliedEmotion(message = repliedText)
        }
        val highlight = (uiState as? HomeUiState.Loaded)?.summary?.latestHighlight
        return highlight?.let { HomeBubbleContent.Highlight(it) }
    }

    private var hasTrackedHomeViewed = false
    private var didSendInCurrentCall = false
    private var callSessionGeneration = 0L
    private var loadJob: Job? = null
    private var questionJob: Job? = null

    fun loadIfNeeded() {
        if (_state.value is HomeUiState.Loaded || loadJob?.isActive == true) return
        load()
    }

    fun load() {
        loadJob?.cancel()
        loadJob =
            viewModelScope.launch {
                _state.value = HomeUiState.Loading
                _state.value =
                    try {
                        val summary = fetcher.fetchHome()
                        try {
                            val latest = emotionRepository.fetchLatestEmotions()
                            _latestReceivedEmotion.value = latest.latestReceived
                            _latestSentEmotion.value = latest.latestSent
                        } catch (e: CancellationException) {
                            throw e
                        } catch (_: Exception) {
                            // 감정 조회가 실패해도 홈 본체는 정상 표시한다.
                        }
                        if (!hasTrackedHomeViewed) {
                            hasTrackedHomeViewed = true
                            analytics.track(
                                event = "home_viewed",
                                properties =
                                    mapOf(
                                        "days_together" to summary.daysTogether.toString(),
                                        "has_highlight" to (summary.latestHighlight != null).toString(),
                                        "unread_notification_count" to summary.unreadNotificationCount.toString(),
                                    ),
                            )
                        }
                        HomeUiState.Loaded(summary)
                    } catch (e: CancellationException) {
                        throw e
                    } catch (_: Exception) {
                        HomeUiState.Failed
                    }
            }
    }

    fun selectTab(tab: BottomNavTab) {
        if (tab == _selectedTab.value) return
        _selectedTab.value = tab
        analytics.track(
            event = "home_tab_selected",
            properties = mapOf("tab" to tab.analyticsValue),
        )
    }

    /** 시트를 열고 오늘의 질문을 다시 부른다. 실패하면 카드를 숨긴다. */
    fun tapFab(): Boolean {
        if (_isRecordMenuExpanded.value) return false
        _isRecordMenuExpanded.value = true
        analytics.track(
            event = "home_fab_clicked",
            properties = mapOf("selected_tab" to _selectedTab.value.analyticsValue),
        )
        loadTodayQuestion()
        return true
    }

    private fun loadTodayQuestion() {
        questionJob?.cancel()
        _questionCard.value = TodayQuestionCardState.Loading
        questionJob =
            viewModelScope.launch {
                _questionCard.value =
                    try {
                        TodayQuestionCardState.Loaded(questionFetcher.fetchTodayQuestion())
                    } catch (e: CancellationException) {
                        throw e
                    } catch (_: Exception) {
                        TodayQuestionCardState.Hidden
                    }
            }
    }

    /** 카드 버튼. 시트를 닫고 할 일(답하기·콕 찌르기·보러가기)을 돌려준다. 카드가 없으면 null. */
    fun selectQuestionAction(): TodayQuestionAction? {
        if (!_isRecordMenuExpanded.value) return null
        val question = (_questionCard.value as? TodayQuestionCardState.Loaded)?.question ?: return null
        _isRecordMenuExpanded.value = false
        analytics.track(
            event = "today_question_card_clicked",
            properties =
                mapOf(
                    "action" to question.action.analyticsValue,
                    "question_number" to question.number.toString(),
                ),
        )
        return question.action
    }

    fun closeRecordMenu(method: HomeRecordMenuCloseMethod) {
        if (!_isRecordMenuExpanded.value) return
        _isRecordMenuExpanded.value = false
        analytics.track(
            event = "home_record_menu_closed",
            properties = mapOf("close_method" to method.analyticsValue),
        )
    }

    fun selectRecordAction(action: HomeRecordAction): Boolean {
        if (!_isRecordMenuExpanded.value) return false
        _isRecordMenuExpanded.value = false
        analytics.track(
            event = "home_record_action_selected",
            properties = mapOf("action" to action.analyticsValue),
        )
        return true
    }

    /** 말풍선 바로가기 진입 시 최신 소식을 읽음 처리(로컬 상태에서 제거)하고 이동 대상을 반환한다. */
    fun consumeHighlight(): HomeHighlight? {
        val current = _state.value as? HomeUiState.Loaded ?: return null
        val highlight = current.summary.latestHighlight ?: return null
        _state.value = HomeUiState.Loaded(current.summary.copy(latestHighlight = null))
        analytics.track(
            event = "highlight_bubble_clicked",
            properties =
                mapOf(
                    "highlight_type" to highlight.type.name.lowercase(),
                    "target_id" to highlight.targetId,
                ),
        )
        return highlight
    }

    /** 좌상단 상대 캐릭터 카드 탭: 미확인 수신 감정이 있으면 ReceivedCall, 없으면 Send로 연다. */
    fun openEmotionCall() {
        if (_emotionCallState.value.isPresented) return
        callSessionGeneration += 1L
        didSendInCurrentCall = false
        val unread = unreadReceivedEmotion
        if (unread != null) {
            _emotionCallState.value = EmotionCallState.ReceivedCall(unread)
            analytics.track(event = "emotion_call_opened", properties = mapOf("mode" to "received"))
            _latestReceivedEmotion.value = unread.markedRead()
            viewModelScope.launch {
                try {
                    val updated = emotionRepository.markEmotionRead(unread.id)
                    if (_latestReceivedEmotion.value?.id == unread.id) {
                        _latestReceivedEmotion.value = updated
                    }
                } catch (e: CancellationException) {
                    throw e
                } catch (_: Exception) {
                    // 읽음 처리 네트워크 실패는 로컬 낙관적 상태를 유지한다.
                }
            }
        } else {
            _emotionCallState.value = EmotionCallState.Send
            analytics.track(event = "emotion_call_opened", properties = mapOf("mode" to "send"))
        }
    }

    /** 감정 통화 오버레이에서 감정 버튼을 눌렀을 때 전송한다. 요청 중 중복 탭은 무시한다. */
    fun sendEmotionFromCall(type: EmotionType) {
        val previousState = _emotionCallState.value
        if (!previousState.isPresented || _isSendingEmotion.value) return
        val session = callSessionGeneration
        val receivedItem = (previousState as? EmotionCallState.ReceivedCall)?.received
        val source = if (receivedItem != null) EmotionSendSource.CallReply else EmotionSendSource.CallSend
        val isSameAsReceived = receivedItem?.type == type

        _isSendingEmotion.value = true
        viewModelScope.launch {
            try {
                val sent = emotionRepository.sendEmotion(type = type, replyToId = receivedItem?.id)
                _latestSentEmotion.value = sent
                if (receivedItem != null &&
                    _latestReceivedEmotion.value?.id == receivedItem.id &&
                    _latestReceivedEmotion.value?.isUnread == true
                ) {
                    _latestReceivedEmotion.value = receivedItem.markedRead()
                }
                if (session == callSessionGeneration) {
                    didSendInCurrentCall = true
                    _emotionCallState.value = EmotionCallState.Sent(type)
                }
                analytics.track(
                    event = "emotion_sent",
                    properties =
                        mapOf(
                            "emotion_type" to type.analyticsValue,
                            "source" to source.analyticsValue,
                            "is_same_as_received" to isSameAsReceived.toString(),
                        ),
                )
            } catch (e: CancellationException) {
                throw e
            } catch (_: Exception) {
                if (session == callSessionGeneration) {
                    _emotionCallState.value = previousState
                }
                _toast.value =
                    HomeToast(
                        message = "마음을 보내지 못했어요. 다시 시도해 주세요.",
                        style = CoupleToastStyle.Error,
                    )
                analytics.track(
                    event = "emotion_send_failed",
                    properties =
                        mapOf(
                            "emotion_type" to type.analyticsValue,
                            "source" to source.analyticsValue,
                        ),
                )
            } finally {
                _isSendingEmotion.value = false
            }
        }
    }

    fun closeEmotionCall(method: EmotionCallCloseMethod) {
        if (!_emotionCallState.value.isPresented) return
        callSessionGeneration += 1L
        val didSend = didSendInCurrentCall
        _emotionCallState.value = EmotionCallState.Closed
        didSendInCurrentCall = false
        analytics.track(
            event = "emotion_call_closed",
            properties =
                mapOf(
                    "close_method" to method.analyticsValue,
                    "did_send" to didSend.toString(),
                ),
        )
    }

    /** 홈 말풍선 `나도 보내기` 탭 시 답장 바텀시트를 연다. */
    fun openEmotionReplySheet() {
        val unread = unreadReceivedEmotion ?: return
        if (_isEmotionReplySheetPresented.value) return
        _isEmotionReplySheetPresented.value = true
        analytics.track(
            event = "emotion_reply_sheet_opened",
            properties = mapOf("received_emotion_type" to unread.type.analyticsValue),
        )
    }

    /** 답장 바텀시트에서 감정을 선택해 전송한다. 성공 시 시트를 닫고 배지 해제·말풍선·토스트를 갱신한다. */
    fun sendEmotionFromReplySheet(type: EmotionType) {
        if (!_isEmotionReplySheetPresented.value || _isSendingEmotion.value) return
        val unread = unreadReceivedEmotion ?: return
        val isSameAsReceived = unread.type == type

        _isSendingEmotion.value = true
        viewModelScope.launch {
            try {
                val sent = emotionRepository.sendEmotion(type = type, replyToId = unread.id)
                _latestSentEmotion.value = sent
                if (_latestReceivedEmotion.value?.id == unread.id &&
                    _latestReceivedEmotion.value?.isUnread == true
                ) {
                    _latestReceivedEmotion.value = unread.markedRead()
                }
                _isEmotionReplySheetPresented.value = false
                _repliedEmotionBubbleText.value = "나도 '${type.label} ${type.emoji}' 보냈어!"
                _toast.value =
                    HomeToast(
                        message = "${partnerName}에게 '${type.label}'를 보냈어요",
                        style = CoupleToastStyle.Success,
                    )
                analytics.track(
                    event = "emotion_sent",
                    properties =
                        mapOf(
                            "emotion_type" to type.analyticsValue,
                            "source" to EmotionSendSource.ReplySheet.analyticsValue,
                            "is_same_as_received" to isSameAsReceived.toString(),
                        ),
                )
            } catch (e: CancellationException) {
                throw e
            } catch (_: Exception) {
                _toast.value =
                    HomeToast(
                        message = "마음을 보내지 못했어요. 다시 시도해 주세요.",
                        style = CoupleToastStyle.Error,
                    )
                analytics.track(
                    event = "emotion_send_failed",
                    properties =
                        mapOf(
                            "emotion_type" to type.analyticsValue,
                            "source" to EmotionSendSource.ReplySheet.analyticsValue,
                        ),
                )
            } finally {
                _isSendingEmotion.value = false
            }
        }
    }

    fun closeEmotionReplySheet(method: HomeSheetCloseMethod) {
        if (!_isEmotionReplySheetPresented.value) return
        _isEmotionReplySheetPresented.value = false
        analytics.track(
            event = "emotion_reply_sheet_closed",
            properties = mapOf("close_method" to method.analyticsValue),
        )
    }

    fun dismissToast() {
        _toast.value = null
    }
}

private val BottomNavTab.analyticsValue: String
    get() =
        when (this) {
            BottomNavTab.Home -> "home"
            BottomNavTab.Record -> "record"
        }
