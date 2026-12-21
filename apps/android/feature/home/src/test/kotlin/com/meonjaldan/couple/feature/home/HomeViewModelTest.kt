package com.meonjaldan.couple.feature.home

import com.meonjaldan.couple.core.designsystem.components.BottomNavTab
import com.meonjaldan.couple.core.network.generated.apis.HomeApi
import com.meonjaldan.couple.core.network.generated.models.GetHomeApiResponse
import com.meonjaldan.couple.core.network.generated.models.GetHomeResponse
import com.meonjaldan.couple.core.network.generated.models.HomeHighlightResponse
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import retrofit2.Response

private data class TrackedEvent(
    val name: String,
    val properties: Map<String, String>,
)

private class SpyAnalyticsTracker : AnalyticsTracker {
    val events = mutableListOf<TrackedEvent>()

    override fun track(
        event: String,
        properties: Map<String, String>,
    ) {
        events += TrackedEvent(event, properties)
    }
}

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
        val viewModel = HomeViewModel({ sampleSummary() })

        assertEquals(HomeUiState.Loading, viewModel.state.value)
        assertEquals(BottomNavTab.Home, viewModel.selectedTab.value)
    }

    @Test
    fun `홈 요약을 불러오면 Loaded가 된다`() {
        val summary = sampleSummary()
        val viewModel = HomeViewModel({ summary })

        viewModel.load()

        assertEquals(HomeUiState.Loaded(summary), viewModel.state.value)
    }

    @Test
    fun `말풍선이 없으면 latestHighlight가 null인 Loaded가 된다`() {
        val summary = sampleSummary(unreadNotificationCount = 0, latestHighlight = null)
        val viewModel = HomeViewModel({ summary })

        viewModel.load()

        val loaded = viewModel.state.value as HomeUiState.Loaded
        assertNull(loaded.summary.latestHighlight)
        assertEquals(0, loaded.summary.unreadNotificationCount)
    }

    @Test
    fun `말풍선 진입 시 읽음 처리되어 숨겨지고 대상을 반환한다`() {
        val summary = sampleSummary()
        val viewModel = HomeViewModel({ summary })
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
            HomeViewModel({
                attempt++
                if (attempt == 1) error("network down") else summary
            })

        viewModel.load()
        assertEquals(HomeUiState.Failed, viewModel.state.value)

        viewModel.load()
        assertEquals(HomeUiState.Loaded(summary), viewModel.state.value)
    }

    @Test
    fun `하단 탭을 선택하면 selectedTab이 갱신된다`() {
        val viewModel = HomeViewModel({ sampleSummary() })

        viewModel.selectTab(BottomNavTab.Record)

        assertEquals(BottomNavTab.Record, viewModel.selectedTab.value)
    }

    @Test
    fun `최초 Loaded 시 home_viewed가 한 번만 발화된다`() {
        val spy = SpyAnalyticsTracker()
        val summary = sampleSummary()
        var attempt = 0
        val viewModel =
            HomeViewModel(
                fetcher = {
                    attempt++
                    if (attempt == 1) error("network down") else summary
                },
                analytics = spy,
            )

        viewModel.load()
        assertTrue(spy.events.isEmpty())

        viewModel.load()
        viewModel.load()

        assertEquals(
            listOf(
                TrackedEvent(
                    name = "home_viewed",
                    properties =
                        mapOf(
                            "days_together" to "128",
                            "has_highlight" to "true",
                            "unread_notification_count" to "2",
                        ),
                ),
            ),
            spy.events,
        )
    }

    @Test
    fun `말풍선 클릭 시 highlight_bubble_clicked가 중복 없이 발화된다`() {
        val spy = SpyAnalyticsTracker()
        val summary = sampleSummary()
        val viewModel = HomeViewModel(fetcher = { summary }, analytics = spy)
        viewModel.load()

        viewModel.consumeHighlight()
        viewModel.consumeHighlight()

        val bubbleEvents = spy.events.filter { it.name == "highlight_bubble_clicked" }
        assertEquals(
            listOf(
                TrackedEvent(
                    name = "highlight_bubble_clicked",
                    properties =
                        mapOf(
                            "highlight_type" to "diary",
                            "target_id" to "diary-2026-12-20",
                        ),
                ),
            ),
            bubbleEvents,
        )
    }

    @Test
    fun `다른 탭으로 변경될 때만 home_tab_selected가 발화된다`() {
        val spy = SpyAnalyticsTracker()
        val viewModel = HomeViewModel(fetcher = { sampleSummary() }, analytics = spy)

        viewModel.selectTab(BottomNavTab.Home)
        viewModel.selectTab(BottomNavTab.Record)
        viewModel.selectTab(BottomNavTab.Record)
        viewModel.selectTab(BottomNavTab.Home)

        assertEquals(
            listOf(
                TrackedEvent(name = "home_tab_selected", properties = mapOf("tab" to "record")),
                TrackedEvent(name = "home_tab_selected", properties = mapOf("tab" to "home")),
            ),
            spy.events,
        )
    }

    @Test
    fun `FAB 클릭 시 현재 선택된 탭과 함께 home_fab_clicked가 중복 없이 발화된다`() {
        val spy = SpyAnalyticsTracker()
        val viewModel = HomeViewModel(fetcher = { sampleSummary() }, analytics = spy)

        assertTrue(viewModel.tapFab())
        assertFalse(viewModel.tapFab())
        viewModel.closeRecordMenu(HomeRecordMenuCloseMethod.Chevron)
        viewModel.selectTab(BottomNavTab.Record)
        assertTrue(viewModel.tapFab())

        val fabEvents = spy.events.filter { it.name == "home_fab_clicked" }
        assertEquals(
            listOf(
                TrackedEvent(name = "home_fab_clicked", properties = mapOf("selected_tab" to "home")),
                TrackedEvent(name = "home_fab_clicked", properties = mapOf("selected_tab" to "record")),
            ),
            fabEvents,
        )

        val chevronCloseEvents = spy.events.filter { it.name == "home_record_menu_closed" }
        assertEquals(
            listOf(
                TrackedEvent(
                    name = "home_record_menu_closed",
                    properties = mapOf("close_method" to "chevron"),
                ),
            ),
            chevronCloseEvents,
        )
    }

    @Test
    fun `FAB 스피드다이얼 열기 닫기 및 액션 선택 시 상태와 이벤트가 갱신된다`() {
        val spy = SpyAnalyticsTracker()
        val viewModel = HomeViewModel(fetcher = { sampleSummary() }, analytics = spy)

        assertEquals(false, viewModel.isRecordMenuExpanded.value)

        viewModel.tapFab()
        assertEquals(true, viewModel.isRecordMenuExpanded.value)

        viewModel.closeRecordMenu(HomeRecordMenuCloseMethod.Dim)
        viewModel.closeRecordMenu(HomeRecordMenuCloseMethod.Chevron)
        assertEquals(false, viewModel.isRecordMenuExpanded.value)

        assertFalse(viewModel.selectRecordAction(HomeRecordAction.Write))

        viewModel.tapFab()
        assertTrue(viewModel.selectRecordAction(HomeRecordAction.Doodle))
        assertEquals(false, viewModel.isRecordMenuExpanded.value)

        val closedEvents = spy.events.filter { it.name == "home_record_menu_closed" }
        assertEquals(
            listOf(
                TrackedEvent(
                    name = "home_record_menu_closed",
                    properties = mapOf("close_method" to "dim"),
                ),
            ),
            closedEvents,
        )

        val actionEvents = spy.events.filter { it.name == "home_record_action_selected" }
        assertEquals(
            listOf(
                TrackedEvent(
                    name = "home_record_action_selected",
                    properties = mapOf("action" to "doodle"),
                ),
            ),
            actionEvents,
        )
    }

    @Test
    fun `취소 예외 발생 시 Failed로 전이되지 않는다`() {
        val viewModel = HomeViewModel(fetcher = { throw CancellationException("cancelled") })

        viewModel.load()

        assertEquals(HomeUiState.Loading, viewModel.state.value)
    }

    @Test
    fun `LiveHomeFetcher가 DIARY HEART null 응답을 도메인으로 정확히 변환한다`() =
        runTest {
            fun makeApi(highlight: HomeHighlightResponse?): HomeApi =
                object : HomeApi {
                    override suspend fun getHome(): Response<GetHomeApiResponse> =
                        Response.success(
                            GetHomeApiResponse(
                                `data` =
                                    GetHomeResponse(
                                        myName = "지민",
                                        partnerName = "서준",
                                        daysTogether = 128,
                                        unreadNotificationCount = 1,
                                        myCharacterAssetKey = "character_me",
                                        partnerCharacterAssetKey = "character_partner",
                                        latestHighlight = highlight,
                                    ),
                            ),
                        )
                }

            val diary =
                LiveHomeFetcher(
                    makeApi(
                        HomeHighlightResponse(
                            type = HomeHighlightResponse.Type.DIARY,
                            message = "일기",
                            ctaLabel = "읽기",
                            targetId = "d-1",
                        ),
                    ),
                ).fetchHome()
            val heart =
                LiveHomeFetcher(
                    makeApi(
                        HomeHighlightResponse(
                            type = HomeHighlightResponse.Type.HEART,
                            message = "마음",
                            ctaLabel = "나도 보내기",
                            targetId = "h-1",
                        ),
                    ),
                ).fetchHome()
            val empty = LiveHomeFetcher(makeApi(null)).fetchHome()

            assertEquals(HomeHighlightType.DIARY, diary.latestHighlight?.type)
            assertEquals(HomeHighlightType.HEART, heart.latestHighlight?.type)
            assertNull(empty.latestHighlight)
        }

    @Test
    fun `loadIfNeeded는 이미 Loaded면 재요청하지 않고 Failed일 때는 재시도한다`() {
        var calls = 0
        val summary = sampleSummary()
        val viewModel =
            HomeViewModel(
                fetcher = {
                    calls++
                    if (calls == 1) error("temporary failure") else summary
                },
            )

        viewModel.loadIfNeeded()
        assertEquals(1, calls)
        assertEquals(HomeUiState.Failed, viewModel.state.value)

        viewModel.loadIfNeeded()
        assertEquals(2, calls)
        assertEquals(HomeUiState.Loaded(summary), viewModel.state.value)

        viewModel.loadIfNeeded()
        assertEquals(2, calls)
    }
}
