package com.meonjaldan.couple.feature.home

import com.meonjaldan.couple.core.designsystem.components.RecordSheetQuestion
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.UnconfinedTestDispatcher
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

private data class Event(
    val name: String,
    val properties: Map<String, String>,
)

private class Spy : AnalyticsTracker {
    val events = mutableListOf<Event>()

    override fun track(
        event: String,
        properties: Map<String, String>,
    ) {
        events += Event(event, properties)
    }
}

private fun question(
    my: Boolean,
    partner: Boolean,
) = TodayQuestion(
    number = 23,
    content = "요즘 나를 가장 설레게 하는 순간은 언제야?",
    myAnswered = my,
    partnerAnswered = partner,
)

private fun summary(partnerName: String = "수지") =
    HomeSummary(
        myName = "짱구",
        partnerName = partnerName,
        daysTogether = 100,
        unreadNotificationCount = 0,
        myCharacterAssetKey = "character_me",
        partnerCharacterAssetKey = "character_partner",
        latestHighlight = null,
    )

class TodayQuestionCardTest {
    @Test
    fun `답변 상태에 따라 안내 문구와 버튼이 바뀐다`() {
        data class Case(
            val my: Boolean,
            val partner: Boolean,
            val line: String,
            val title: String,
            val style: RecordSheetQuestion.ActionStyle,
            val action: TodayQuestionAction,
        )
        val primary = RecordSheetQuestion.ActionStyle.Primary
        listOf(
            Case(false, false, "#23 아직 아무도 답하지 않았어요", "답하기", primary, TodayQuestionAction.Answer),
            Case(false, true, "#23 수지가 먼저 답했어요!", "답하기", primary, TodayQuestionAction.Answer),
            Case(true, false, "#23 수지는 아직 고민 중이에요", "콕 찌르기", primary, TodayQuestionAction.Nudge),
            Case(
                true,
                true,
                "#23 둘 다 답했어요!",
                "보러가기",
                RecordSheetQuestion.ActionStyle.Secondary,
                TodayQuestionAction.View,
            ),
        ).forEach { case ->
            val q = question(case.my, case.partner)
            val card = q.card("수지")
            assertEquals(case.line, "#${card.number} ${card.status}")
            assertEquals(case.title, card.actionTitle)
            assertEquals(case.style, card.actionStyle)
            assertEquals(case.action, q.action)
        }
    }

    @Test
    fun `받침 있는 이름은 이가와 은을 붙인다`() {
        assertEquals("지민이가 먼저 답했어요!", question(my = false, partner = true).status("지민"))
        assertEquals("지민은 아직 고민 중이에요", question(my = true, partner = false).status("지민"))
    }
}

@OptIn(ExperimentalCoroutinesApi::class)
class HomeRecordSheetTest {
    @Before
    fun setUp() = Dispatchers.setMain(UnconfinedTestDispatcher())

    @After
    fun tearDown() = Dispatchers.resetMain()

    @Test
    fun `FAB로 시트를 열면 카드가 Loading이고 질문을 받으면 Loaded가 된다`() {
        val pending = CompletableDeferred<TodayQuestion>()
        val viewModel = HomeViewModel(fetcher = { summary() }, questionFetcher = { pending.await() })

        assertTrue(viewModel.tapFab())
        assertEquals(TodayQuestionCardState.Loading, viewModel.questionCard.value)

        pending.complete(question(my = false, partner = true))
        assertEquals(TodayQuestionCardState.Loaded(question(my = false, partner = true)), viewModel.questionCard.value)
    }

    @Test
    fun `질문 API가 실패하면 카드를 숨기고 시트는 열린 채다`() {
        val viewModel = HomeViewModel(fetcher = { summary() }, questionFetcher = { error("404") })

        viewModel.tapFab()

        assertEquals(TodayQuestionCardState.Hidden, viewModel.questionCard.value)
        assertTrue(viewModel.isRecordMenuExpanded.value)
        assertTrue(viewModel.selectRecordAction(HomeRecordAction.Voice))
    }

    @Test
    fun `시트를 열 때마다 질문을 다시 부른다`() {
        val answers = ArrayDeque(listOf(question(my = false, partner = false), question(my = true, partner = false)))
        var calls = 0
        val viewModel =
            HomeViewModel(fetcher = { summary() }, questionFetcher = {
                calls++
                answers.removeFirst()
            })

        viewModel.tapFab()
        viewModel.closeRecordMenu(HomeRecordMenuCloseMethod.Dim)
        viewModel.tapFab()

        assertEquals(2, calls)
        assertEquals(TodayQuestionCardState.Loaded(question(my = true, partner = false)), viewModel.questionCard.value)
    }

    @Test
    fun `닫는 방법이 close_method에 기록된다`() {
        HomeRecordMenuCloseMethod.entries.forEach { method ->
            val spy = Spy()
            val viewModel = HomeViewModel(fetcher = { summary() }, analytics = spy)

            viewModel.tapFab()
            viewModel.closeRecordMenu(method)
            viewModel.closeRecordMenu(method)

            assertFalse(viewModel.isRecordMenuExpanded.value)
            assertEquals(
                listOf(Event("home_record_menu_closed", mapOf("close_method" to method.analyticsValue))),
                spy.events.filter { it.name == "home_record_menu_closed" },
            )
        }
        assertEquals(listOf("dim", "drag", "back"), HomeRecordMenuCloseMethod.entries.map { it.analyticsValue })
    }

    @Test
    fun `카드 버튼을 누르면 시트가 닫히고 이벤트가 한 번 기록된다`() {
        val spy = Spy()
        val viewModel =
            HomeViewModel(
                fetcher = { summary() },
                questionFetcher = { question(my = true, partner = false) },
                analytics = spy,
            )
        viewModel.tapFab()

        assertEquals(TodayQuestionAction.Nudge, viewModel.selectQuestionAction())
        assertNull(viewModel.selectQuestionAction())

        assertFalse(viewModel.isRecordMenuExpanded.value)
        assertEquals(
            listOf(Event("today_question_card_clicked", mapOf("action" to "nudge", "question_number" to "23"))),
            spy.events.filter { it.name == "today_question_card_clicked" },
        )
    }

    @Test
    fun `카드가 없으면 카드 버튼은 무시된다`() {
        val spy = Spy()
        val viewModel = HomeViewModel(fetcher = { summary() }, questionFetcher = { error("fail") }, analytics = spy)
        viewModel.tapFab()

        assertNull(viewModel.selectQuestionAction())
        assertTrue(viewModel.isRecordMenuExpanded.value)
        assertTrue(spy.events.none { it.name == "today_question_card_clicked" })
    }

    @Test
    fun `기록 버튼은 사진 낙서 텍스트 음성 순서이고 action 값과 라벨이 있다`() {
        assertEquals(listOf("photo", "doodle", "text", "voice"), HomeRecordAction.entries.map { it.analyticsValue })
        assertEquals(listOf("사진", "낙서", "텍스트", "음성"), HomeRecordAction.entries.map { it.title })
        HomeRecordAction.entries.forEach { action ->
            val spy = Spy()
            val viewModel = HomeViewModel(fetcher = { summary() }, analytics = spy)
            viewModel.tapFab()

            assertTrue(viewModel.selectRecordAction(action))
            assertEquals(
                Event("home_record_action_selected", mapOf("action" to action.analyticsValue)),
                spy.events.last(),
            )
            assertEquals("${action.title} 남기기", action.contentDescription)
        }
    }

    @Test
    fun `홈 요약의 상대 이름을 카드에 쓴다`() {
        val viewModel = HomeViewModel(fetcher = { summary("수지") })
        assertEquals("상대", viewModel.partnerName)
        viewModel.load()
        assertEquals("수지", viewModel.partnerName)
    }
}
