package com.meonjaldan.couple.feature.home

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.meonjaldan.couple.core.designsystem.components.BottomNavTab
import com.meonjaldan.couple.core.network.generated.apis.HomeApi
import com.meonjaldan.couple.core.network.generated.models.HomeHighlightResponse
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.launch

enum class HomeHighlightType {
    DIARY,
    HEART,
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

class LiveHomeFetcher(
    private val api: HomeApi,
) : HomeFetcher {
    override suspend fun fetchHome(): HomeSummary {
        val response = api.getHome()
        val data = response.body()?.data ?: error("Home fetch failed: ${response.code()}")
        val highlight =
            data.latestHighlight?.let { item ->
                HomeHighlight(
                    type =
                        when (item.type) {
                            HomeHighlightResponse.Type.DIARY -> HomeHighlightType.DIARY
                            HomeHighlightResponse.Type.HEART -> HomeHighlightType.HEART
                        },
                    message = item.message,
                    ctaLabel = item.ctaLabel,
                    targetId = item.targetId,
                )
            }
        return HomeSummary(
            myName = data.myName,
            partnerName = data.partnerName,
            daysTogether = data.daysTogether,
            unreadNotificationCount = data.unreadNotificationCount,
            myCharacterAssetKey = data.myCharacterAssetKey,
            partnerCharacterAssetKey = data.partnerCharacterAssetKey,
            latestHighlight = highlight,
        )
    }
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
) : ViewModel() {
    private val _state = MutableStateFlow<HomeUiState>(HomeUiState.Loading)
    val state: StateFlow<HomeUiState> = _state.asStateFlow()

    private val _selectedTab = MutableStateFlow(BottomNavTab.Home)
    val selectedTab: StateFlow<BottomNavTab> = _selectedTab.asStateFlow()

    fun load() {
        viewModelScope.launch {
            _state.value = HomeUiState.Loading
            _state.value =
                runCatching { fetcher.fetchHome() }
                    .fold(
                        onSuccess = { HomeUiState.Loaded(it) },
                        onFailure = { HomeUiState.Failed },
                    )
        }
    }

    fun selectTab(tab: BottomNavTab) {
        _selectedTab.value = tab
    }

    /** 말풍선 바로가기 진입 시 최신 소식을 읽음 처리(로컬 상태에서 제거)하고 이동 대상을 반환한다. */
    fun consumeHighlight(): HomeHighlight? {
        val current = _state.value as? HomeUiState.Loaded ?: return null
        val highlight = current.summary.latestHighlight ?: return null
        _state.value = HomeUiState.Loaded(current.summary.copy(latestHighlight = null))
        return highlight
    }
}
