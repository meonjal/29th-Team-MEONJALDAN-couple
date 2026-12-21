package com.meonjaldan.couple.feature.home

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.meonjaldan.couple.core.designsystem.components.BottomNavTab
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

enum class HomeRecordMenuCloseMethod(
    val analyticsValue: String,
) {
    Dim("dim"),
    Chevron("chevron"),
}

enum class HomeRecordAction(
    val analyticsValue: String,
    val contentDescription: String,
) {
    Question("question", "오늘의 질문 기록"),
    Write("write", "글쓰기"),
    Doodle("doodle", "낙서하기"),
    Camera("camera", "사진 찍기"),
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
    private val analytics: AnalyticsTracker = NoopAnalyticsTracker,
) : ViewModel() {
    private val _state = MutableStateFlow<HomeUiState>(HomeUiState.Loading)
    val state: StateFlow<HomeUiState> = _state.asStateFlow()

    private val _selectedTab = MutableStateFlow(BottomNavTab.Home)
    val selectedTab: StateFlow<BottomNavTab> = _selectedTab.asStateFlow()

    private val _isRecordMenuExpanded = MutableStateFlow(false)
    val isRecordMenuExpanded: StateFlow<Boolean> = _isRecordMenuExpanded.asStateFlow()

    private var hasTrackedHomeViewed = false
    private var loadJob: Job? = null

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

    fun tapFab(): Boolean {
        if (_isRecordMenuExpanded.value) return false
        _isRecordMenuExpanded.value = true
        analytics.track(
            event = "home_fab_clicked",
            properties = mapOf("selected_tab" to _selectedTab.value.analyticsValue),
        )
        return true
    }

    fun closeRecordMenu(method: HomeRecordMenuCloseMethod = HomeRecordMenuCloseMethod.Chevron) {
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
}

private val BottomNavTab.analyticsValue: String
    get() =
        when (this) {
            BottomNavTab.Home -> "home"
            BottomNavTab.Record -> "record"
        }
