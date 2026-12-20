package com.meonjaldan.couple.feature.home

import com.meonjaldan.couple.core.designsystem.components.BottomNavTab
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Before
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class HomeViewModelTest {
    @Before
    fun setUp() = Dispatchers.setMain(UnconfinedTestDispatcher())

    @After
    fun tearDown() = Dispatchers.resetMain()

    private fun sampleSummary(
        unreadNotificationCount: Int = 2,
        latestHighlight: HomeHighlight? =
            HomeHighlight(
                type = HomeHighlightType.DIARY,
                message = "서준님이 오늘의 일기를 남겼어요",
                ctaLabel = "읽기",
                targetId = "diary-2026-12-20",
            ),
    ) = HomeSummary(
        myName = "지민",
        partnerName = "서준",
        daysTogether = 128,
        unreadNotificationCount = unreadNotificationCount,
        myCharacterAssetKey = "character_me",
        partnerCharacterAssetKey = "character_partner",
        latestHighlight = latestHighlight,
    )

    @Test
    fun `초기 상태는 Loading이다`() {
        val viewModel = HomeViewModel { sampleSummary() }

        assertEquals(HomeUiState.Loading, viewModel.state.value)
        assertEquals(BottomNavTab.Home, viewModel.selectedTab.value)
    }

    @Test
    fun `홈 요약을 불러오면 Loaded가 된다`() {
        val summary = sampleSummary()
        val viewModel = HomeViewModel { summary }

        viewModel.load()

        assertEquals(HomeUiState.Loaded(summary), viewModel.state.value)
    }

    @Test
    fun `말풍선이 없으면 latestHighlight가 null인 Loaded가 된다`() {
        val summary = sampleSummary(unreadNotificationCount = 0, latestHighlight = null)
        val viewModel = HomeViewModel { summary }

        viewModel.load()

        val loaded = viewModel.state.value as HomeUiState.Loaded
        assertNull(loaded.summary.latestHighlight)
        assertEquals(0, loaded.summary.unreadNotificationCount)
    }

    @Test
    fun `말풍선 진입 시 읽음 처리되어 숨겨지고 대상을 반환한다`() {
        val summary = sampleSummary()
        val viewModel = HomeViewModel { summary }
        viewModel.load()

        val consumed = viewModel.consumeHighlight()

        assertEquals(summary.latestHighlight, consumed)
        assertEquals(HomeUiState.Loaded(summary.copy(latestHighlight = null)), viewModel.state.value)
        assertNull(viewModel.consumeHighlight())
    }

    @Test
    fun `요청이 실패하면 Failed가 되고 재시도 성공 시 Loaded로 복구된다`() {
        val summary = sampleSummary()
        var attempt = 0
        val viewModel =
            HomeViewModel {
                attempt++
                if (attempt == 1) error("network down") else summary
            }

        viewModel.load()
        assertEquals(HomeUiState.Failed, viewModel.state.value)

        viewModel.load()
        assertEquals(HomeUiState.Loaded(summary), viewModel.state.value)
    }

    @Test
    fun `하단 탭을 선택하면 selectedTab이 갱신된다`() {
        val viewModel = HomeViewModel { sampleSummary() }

        viewModel.selectTab(BottomNavTab.Record)

        assertEquals(BottomNavTab.Record, viewModel.selectedTab.value)
    }
}
