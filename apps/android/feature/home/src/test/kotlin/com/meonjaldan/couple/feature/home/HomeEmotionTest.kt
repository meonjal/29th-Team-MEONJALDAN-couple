package com.meonjaldan.couple.feature.home

import com.meonjaldan.couple.core.designsystem.components.CoupleToastStyle
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.delay
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import java.time.OffsetDateTime
import java.util.UUID

@OptIn(ExperimentalCoroutinesApi::class)
class HomeEmotionTest {
    private val testDispatcher = StandardTestDispatcher()

    @Before
    fun setUp() {
        Dispatchers.setMain(testDispatcher)
    }

    @After
    fun tearDown() {
        Dispatchers.resetMain()
    }

    private class RecordingTracker : AnalyticsTracker {
        val entries = mutableListOf<Pair<String, Map<String, String>>>()

        override fun track(
            event: String,
            properties: Map<String, String>,
        ) {
            entries += event to properties
        }
    }

    private class StubEmotionRepository(
        var latestProvider: suspend () -> LatestEmotions = { LatestEmotions(null, null) },
        var sendHandler: (suspend (EmotionType, UUID?) -> EmotionItem)? = null,
    ) : EmotionRepository {
        val readIds = mutableListOf<UUID>()
        val sentCalls = mutableListOf<Pair<EmotionType, UUID?>>()

        override suspend fun fetchLatestEmotions(): LatestEmotions = latestProvider()

        override suspend fun sendEmotion(
            type: EmotionType,
            replyToId: UUID?,
        ): EmotionItem {
            sentCalls += type to replyToId
            sendHandler?.let { return it(type, replyToId) }
            return EmotionItem(
                id = UUID.randomUUID(),
                type = type,
                senderId = UUID.randomUUID(),
                replyToId = replyToId,
                createdAt = OffsetDateTime.now(),
                readAt = null,
            )
        }

        override suspend fun markEmotionRead(id: UUID): EmotionItem {
            readIds += id
            return EmotionItem(
                id = id,
                type = EmotionType.MISS_YOU,
                senderId = UUID.randomUUID(),
                replyToId = null,
                createdAt = OffsetDateTime.now(),
                readAt = OffsetDateTime.now(),
            )
        }
    }

    private fun makeUnread(type: EmotionType = EmotionType.MISS_YOU): EmotionItem =
        EmotionItem(
            id = UUID.randomUUID(),
            type = type,
            senderId = UUID.randomUUID(),
            replyToId = null,
            createdAt = OffsetDateTime.now(),
            readAt = null,
        )

    @Test
    fun `미확인 수신 감정이 없으면 send로 열고 전송 후 연속 재전송이 가능하다`() =
        runTest {
            val repo = StubEmotionRepository()
            val tracker = RecordingTracker()
            val vm = HomeViewModel(PreviewHomeFetcher(), emotionRepository = repo, analytics = tracker)
            vm.load()
            advanceUntilIdle()

            vm.openEmotionCall()
            assertEquals(EmotionCallState.Send, vm.emotionCallState.value)
            assertEquals("emotion_call_opened" to mapOf("mode" to "send"), tracker.entries.last())

            vm.sendEmotionFromCall(EmotionType.LOVE)
            advanceUntilIdle()
            assertEquals(EmotionCallState.Sent(EmotionType.LOVE), vm.emotionCallState.value)
            assertEquals(1, repo.sentCalls.size)
            assertEquals(
                "emotion_sent" to
                    mapOf(
                        "emotion_type" to "love",
                        "source" to "call_send",
                        "is_same_as_received" to "false",
                    ),
                tracker.entries.last(),
            )

            vm.sendEmotionFromCall(EmotionType.UPSET)
            advanceUntilIdle()
            assertEquals(EmotionCallState.Sent(EmotionType.UPSET), vm.emotionCallState.value)
            assertEquals(2, repo.sentCalls.size)

            vm.closeEmotionCall(EmotionCallCloseMethod.Button)
            assertEquals(EmotionCallState.Closed, vm.emotionCallState.value)
            assertEquals(
                "emotion_call_closed" to mapOf("close_method" to "button", "did_send" to "true"),
                tracker.entries.last(),
            )
        }

    @Test
    fun `미확인 수신 감정이 있으면 말풍선 우선 표시 및 receivedCall로 열리고 replyToId로 답장한다`() =
        runTest {
            val unread = makeUnread(EmotionType.MISS_YOU)
            val repo = StubEmotionRepository(latestProvider = { LatestEmotions(unread, null) })
            val tracker = RecordingTracker()
            val vm = HomeViewModel(PreviewHomeFetcher(), emotionRepository = repo, analytics = tracker)
            vm.load()
            advanceUntilIdle()

            val bubble = vm.activeBubble() as HomeBubbleContent.ReceivedEmotion
            assertEquals(unread.id, bubble.emotion.id)
            assertEquals("나도 보내기", bubble.ctaLabel)

            vm.openEmotionCall()
            advanceUntilIdle()
            assertEquals(EmotionCallState.ReceivedCall(unread), vm.emotionCallState.value)
            assertEquals(listOf(unread.id), repo.readIds)
            assertNull(vm.unreadReceivedEmotion)
            assertEquals("emotion_call_opened" to mapOf("mode" to "received"), tracker.entries.last())

            vm.sendEmotionFromCall(EmotionType.MISS_YOU)
            advanceUntilIdle()
            assertEquals(EmotionCallState.Sent(EmotionType.MISS_YOU), vm.emotionCallState.value)
            assertEquals(unread.id, repo.sentCalls.first().second)
            assertEquals(
                "emotion_sent" to
                    mapOf(
                        "emotion_type" to "miss_you",
                        "source" to "call_reply",
                        "is_same_as_received" to "true",
                    ),
                tracker.entries.last(),
            )
        }

    @Test
    fun `답장 시트 전송 성공 시 시트가 닫히고 배지 해제와 말풍선과 토스트가 갱신된다`() =
        runTest {
            val unread = makeUnread(EmotionType.MISS_YOU)
            val repo = StubEmotionRepository(latestProvider = { LatestEmotions(unread, null) })
            val tracker = RecordingTracker()
            val vm = HomeViewModel(PreviewHomeFetcher(), emotionRepository = repo, analytics = tracker)
            vm.load()
            advanceUntilIdle()

            vm.openEmotionReplySheet()
            assertTrue(vm.isEmotionReplySheetPresented.value)
            assertEquals(
                "emotion_reply_sheet_opened" to mapOf("received_emotion_type" to "miss_you"),
                tracker.entries.last(),
            )

            vm.sendEmotionFromReplySheet(EmotionType.MISS_YOU)
            advanceUntilIdle()
            assertFalse(vm.isEmotionReplySheetPresented.value)
            assertNull(vm.unreadReceivedEmotion)
            assertEquals(
                HomeBubbleContent.RepliedEmotion("나도 '보고싶어 🥺' 보냈어!"),
                vm.activeBubble(),
            )
            assertEquals("서준에게 '보고싶어'를 보냈어요", vm.toast.value?.message)
            assertEquals(CoupleToastStyle.Success, vm.toast.value?.style)
            assertEquals(unread.id, repo.sentCalls.first().second)
            assertEquals(
                "emotion_sent" to
                    mapOf(
                        "emotion_type" to "miss_you",
                        "source" to "reply_sheet",
                        "is_same_as_received" to "true",
                    ),
                tracker.entries.last(),
            )
        }

    @Test
    fun `답장 시트 전송 실패 시 시트를 유지하고 에러 토스트와 실패 이벤트를 기록한다`() =
        runTest {
            val unread = makeUnread(EmotionType.LOVE)
            val repo =
                StubEmotionRepository(
                    latestProvider = { LatestEmotions(unread, null) },
                    sendHandler = { _, _ -> throw IllegalStateException("fail") },
                )
            val tracker = RecordingTracker()
            val vm = HomeViewModel(PreviewHomeFetcher(), emotionRepository = repo, analytics = tracker)
            vm.load()
            advanceUntilIdle()

            vm.openEmotionReplySheet()
            vm.sendEmotionFromReplySheet(EmotionType.SORRY)
            advanceUntilIdle()

            assertTrue(vm.isEmotionReplySheetPresented.value)
            assertEquals(unread.id, vm.unreadReceivedEmotion?.id)
            assertEquals(CoupleToastStyle.Error, vm.toast.value?.style)
            assertEquals("마음을 보내지 못했어요. 다시 시도해 주세요.", vm.toast.value?.message)
            assertEquals(
                "emotion_send_failed" to mapOf("emotion_type" to "sorry", "source" to "reply_sheet"),
                tracker.entries.last(),
            )
        }

    @Test
    fun `답장 시트 전송 중 중복 탭은 무시된다`() =
        runTest {
            val unread = makeUnread(EmotionType.MISS_YOU)
            val repo =
                StubEmotionRepository(
                    latestProvider = { LatestEmotions(unread, null) },
                    sendHandler = { type, replyToId ->
                        delay(100)
                        EmotionItem(
                            id = UUID.randomUUID(),
                            type = type,
                            senderId = UUID.randomUUID(),
                            replyToId = replyToId,
                            createdAt = OffsetDateTime.now(),
                            readAt = null,
                        )
                    },
                )
            val vm = HomeViewModel(PreviewHomeFetcher(), emotionRepository = repo)
            vm.load()
            advanceUntilIdle()
            vm.openEmotionReplySheet()

            vm.sendEmotionFromReplySheet(EmotionType.MISS_YOU)
            vm.sendEmotionFromReplySheet(EmotionType.LOVE)
            advanceUntilIdle()

            assertEquals(1, repo.sentCalls.size)
            assertEquals(EmotionType.MISS_YOU, repo.sentCalls.first().first)
            assertEquals(unread.id, repo.sentCalls.first().second)
        }

    @Test
    fun `답장 시트를 전송 없이 닫으면 close_method가 기록된다`() =
        runTest {
            val unread = makeUnread(EmotionType.LOVE)
            val repo = StubEmotionRepository(latestProvider = { LatestEmotions(unread, null) })
            val tracker = RecordingTracker()
            val vm = HomeViewModel(PreviewHomeFetcher(), emotionRepository = repo, analytics = tracker)
            vm.load()
            advanceUntilIdle()

            vm.openEmotionReplySheet()
            vm.closeEmotionReplySheet(HomeRecordMenuCloseMethod.Back)
            assertFalse(vm.isEmotionReplySheetPresented.value)
            assertEquals(
                "emotion_reply_sheet_closed" to mapOf("close_method" to "back"),
                tracker.entries.last(),
            )
        }

    @Test
    fun `전송 실패 시 상태 복구와 에러 토스트와 실패 이벤트가 기록된다`() =
        runTest {
            val repo =
                StubEmotionRepository(
                    sendHandler = { _, _ -> throw IllegalStateException("fail") },
                )
            val tracker = RecordingTracker()
            val vm = HomeViewModel(PreviewHomeFetcher(), emotionRepository = repo, analytics = tracker)
            vm.load()
            advanceUntilIdle()

            vm.openEmotionCall()
            vm.sendEmotionFromCall(EmotionType.SORRY)
            advanceUntilIdle()

            assertEquals(EmotionCallState.Send, vm.emotionCallState.value)
            assertEquals(CoupleToastStyle.Error, vm.toast.value?.style)
            assertEquals("마음을 보내지 못했어요. 다시 시도해 주세요.", vm.toast.value?.message)
            assertEquals(
                "emotion_send_failed" to mapOf("emotion_type" to "sorry", "source" to "call_send"),
                tracker.entries.last(),
            )
        }

    @Test
    fun `홈 감정 조회가 실패해도 홈 화면 본체는 정상 로드된다`() =
        runTest {
            val repo = StubEmotionRepository(latestProvider = { throw IllegalStateException("network") })
            val vm = HomeViewModel(PreviewHomeFetcher(), emotionRepository = repo)
            vm.load()
            advanceUntilIdle()

            assertTrue(vm.state.value is HomeUiState.Loaded)
            assertNull(vm.unreadReceivedEmotion)
            assertTrue(vm.activeBubble() is HomeBubbleContent.Highlight)
        }

    @Test
    fun `전송 중 중복 탭은 무시된다`() =
        runTest {
            val repo =
                StubEmotionRepository(
                    sendHandler = { type, replyToId ->
                        delay(100)
                        EmotionItem(
                            id = UUID.randomUUID(),
                            type = type,
                            senderId = UUID.randomUUID(),
                            replyToId = replyToId,
                            createdAt = OffsetDateTime.now(),
                            readAt = null,
                        )
                    },
                )
            val vm = HomeViewModel(PreviewHomeFetcher(), emotionRepository = repo)
            vm.load()
            advanceUntilIdle()
            vm.openEmotionCall()

            vm.sendEmotionFromCall(EmotionType.LOVE)
            vm.sendEmotionFromCall(EmotionType.SORRY)
            advanceUntilIdle()

            assertEquals(1, repo.sentCalls.size)
            assertEquals(EmotionType.LOVE, repo.sentCalls.first().first)
        }

    @Test
    fun `전송 중 통화 오버레이를 닫으면 응답이 도착해도 다시 열리지 않는다`() =
        runTest {
            val repo =
                StubEmotionRepository(
                    sendHandler = { type, replyToId ->
                        delay(100)
                        EmotionItem(
                            id = UUID.randomUUID(),
                            type = type,
                            senderId = UUID.randomUUID(),
                            replyToId = replyToId,
                            createdAt = OffsetDateTime.now(),
                            readAt = null,
                        )
                    },
                )
            val vm = HomeViewModel(PreviewHomeFetcher(), emotionRepository = repo)
            vm.load()
            advanceUntilIdle()
            vm.openEmotionCall()

            vm.sendEmotionFromCall(EmotionType.LOVE)
            vm.closeEmotionCall(EmotionCallCloseMethod.Button)
            advanceUntilIdle()

            assertEquals(EmotionCallState.Closed, vm.emotionCallState.value)
            assertEquals(EmotionType.LOVE, vm.latestSentEmotion.value?.type)
        }

    @Test
    fun `미전송 상태로 통화 오버레이를 닫으면 did_send false가 기록된다`() =
        runTest {
            val repo = StubEmotionRepository()
            val tracker = RecordingTracker()
            val vm = HomeViewModel(PreviewHomeFetcher(), emotionRepository = repo, analytics = tracker)
            vm.load()
            advanceUntilIdle()

            vm.openEmotionCall()
            vm.closeEmotionCall(EmotionCallCloseMethod.Button)

            assertEquals(EmotionCallState.Closed, vm.emotionCallState.value)
            assertEquals(
                "emotion_call_closed" to mapOf("close_method" to "button", "did_send" to "false"),
                tracker.entries.last(),
            )
        }

    @Test
    fun `displayLabel은 상대가 보낸 감정과 같을 때만 나도 접두사를 붙인다`() {
        assertEquals("나도 보고싶어", EmotionType.MISS_YOU.displayLabel(EmotionType.MISS_YOU))
        assertEquals("사랑해", EmotionType.LOVE.displayLabel(EmotionType.MISS_YOU))
        assertEquals("미안해", EmotionType.SORRY.displayLabel(null))
    }

    @Test
    fun `load 재호출로 이전 감정 조회 코루틴이 취소되면 이전 결과가 상태를 덮어쓰지 않는다`() =
        runTest {
            var calls = 0
            val repo =
                StubEmotionRepository(
                    latestProvider = {
                        calls += 1
                        if (calls == 1) {
                            delay(200)
                            LatestEmotions(makeUnread(EmotionType.SORRY), null)
                        } else {
                            LatestEmotions(makeUnread(EmotionType.LOVE), null)
                        }
                    },
                )
            val tracker = RecordingTracker()
            val vm = HomeViewModel(PreviewHomeFetcher(), emotionRepository = repo, analytics = tracker)

            vm.load()
            runCurrent()
            vm.load()
            advanceUntilIdle()

            assertEquals(EmotionType.LOVE, vm.unreadReceivedEmotion?.type)
            assertEquals(1, tracker.entries.count { it.first == "home_viewed" })
        }
}
