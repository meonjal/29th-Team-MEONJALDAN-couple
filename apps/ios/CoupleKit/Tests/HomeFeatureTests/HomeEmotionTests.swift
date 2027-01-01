import Foundation
import Testing

@testable import HomeFeature

private final class RecordingTracker: AnalyticsTracking, @unchecked Sendable {
  struct Entry: Equatable {
    let event: String
    let properties: [String: String]
  }

  var entries: [Entry] = []

  func track(event: String, properties: [String: String]) {
    entries.append(Entry(event: event, properties: properties))
  }
}

private final class StubEmotionFetcher: EmotionFetching, @unchecked Sendable {
  var latestResult: Result<LatestEmotions, Error> = .success(
    LatestEmotions(latestReceived: nil, latestSent: nil)
  )
  var sendHandler: (@Sendable (EmotionType, UUID?) async throws -> EmotionItem)?
  var readIds: [UUID] = []
  var sentCalls: [(EmotionType, UUID?)] = []

  func fetchLatestEmotions() async throws -> LatestEmotions {
    try latestResult.get()
  }

  func sendEmotion(type: EmotionType, replyToId: UUID?) async throws -> EmotionItem {
    sentCalls.append((type, replyToId))
    if let sendHandler {
      return try await sendHandler(type, replyToId)
    }
    return EmotionItem(
      id: UUID(),
      type: type,
      senderId: UUID(),
      replyToId: replyToId,
      createdAt: Date(),
      readAt: nil
    )
  }

  func markEmotionRead(id: UUID) async throws -> EmotionItem {
    readIds.append(id)
    return EmotionItem(
      id: id,
      type: .missYou,
      senderId: UUID(),
      replyToId: nil,
      createdAt: Date(),
      readAt: Date()
    )
  }
}

private struct DummyError: Error {}

@MainActor
struct HomeEmotionTests {
  private func makeUnread(type: EmotionType = .missYou) -> EmotionItem {
    EmotionItem(
      id: UUID(),
      type: type,
      senderId: UUID(),
      replyToId: nil,
      createdAt: Date(),
      readAt: nil
    )
  }

  @Test func opensSendCallWhenNoUnreadAndTransitionsToSentWithResend() async {
    let fetcher = StubEmotionFetcher()
    let tracker = RecordingTracker()
    let vm = HomeViewModel(emotionFetcher: fetcher, analytics: tracker)
    await vm.load()

    await vm.openEmotionCall()
    #expect(vm.emotionCallState == .send)
    #expect(
      tracker.entries.last == .init(event: "emotion_call_opened", properties: ["mode": "send"]))

    await vm.sendEmotionFromCall(.love)
    #expect(vm.emotionCallState == .sent(.love))
    #expect(fetcher.sentCalls.count == 1)
    #expect(fetcher.sentCalls[0].0 == .love)
    #expect(fetcher.sentCalls[0].1 == nil)
    #expect(
      tracker.entries.last
        == .init(
          event: "emotion_sent",
          properties: [
            "emotion_type": "love",
            "source": "call_send",
            "is_same_as_received": "false",
          ]
        )
    )

    // sent 상태에서 다른 감정 버튼을 누르면 바로 재전송된다.
    await vm.sendEmotionFromCall(.upset)
    #expect(vm.emotionCallState == .sent(.upset))
    #expect(fetcher.sentCalls.count == 2)
    #expect(fetcher.sentCalls[1].0 == .upset)

    vm.closeEmotionCall(method: .button)
    #expect(vm.emotionCallState == .closed)
    #expect(
      tracker.entries.last
        == .init(
          event: "emotion_call_closed",
          properties: ["close_method": "button", "did_send": "true"]
        )
    )
  }

  @Test func opensReceivedCallMarksReadAndSendsReplyWithReplyToId() async {
    let unread = makeUnread(type: .missYou)
    let fetcher = StubEmotionFetcher()
    fetcher.latestResult = .success(LatestEmotions(latestReceived: unread, latestSent: nil))
    let tracker = RecordingTracker()
    let vm = HomeViewModel(emotionFetcher: fetcher, analytics: tracker)
    await vm.load()

    // 미확인 수신 감정이 일기 하이라이트보다 우선 표시된다.
    if case .receivedEmotion(let item, let message, let cta) = vm.activeBubble {
      #expect(item.id == unread.id)
      #expect(message.contains("'보고싶어'"))
      #expect(cta == "나도 보내기")
    } else {
      Issue.record("Expected receivedEmotion bubble")
    }

    await vm.openEmotionCall()
    #expect(vm.emotionCallState == .receivedCall(unread))
    #expect(fetcher.readIds == [unread.id])
    #expect(vm.unreadReceivedEmotion == nil)
    #expect(
      tracker.entries.last
        == .init(event: "emotion_call_opened", properties: ["mode": "received"])
    )

    await vm.sendEmotionFromCall(.missYou)
    #expect(vm.emotionCallState == .sent(.missYou))
    #expect(fetcher.sentCalls.first?.1 == unread.id)
    #expect(
      tracker.entries.last
        == .init(
          event: "emotion_sent",
          properties: [
            "emotion_type": "miss_you",
            "source": "call_reply",
            "is_same_as_received": "true",
          ]
        )
    )
  }

  @Test func replySheetSuccessUpdatesBubbleToastAndClearsBadge() async {
    let unread = makeUnread(type: .missYou)
    let fetcher = StubEmotionFetcher()
    fetcher.latestResult = .success(LatestEmotions(latestReceived: unread, latestSent: nil))
    let tracker = RecordingTracker()
    let vm = HomeViewModel(emotionFetcher: fetcher, analytics: tracker)
    await vm.load()

    vm.openEmotionReplySheet()
    #expect(vm.isEmotionReplySheetPresented)
    #expect(
      tracker.entries.last
        == .init(
          event: "emotion_reply_sheet_opened",
          properties: ["received_emotion_type": "miss_you"]
        )
    )

    await vm.sendEmotionFromReplySheet(.missYou)
    #expect(!vm.isEmotionReplySheetPresented)
    #expect(vm.unreadReceivedEmotion == nil)
    #expect(vm.activeBubble == .repliedEmotion(message: "나도 '보고싶어 🥺' 보냈어!"))
    #expect(vm.toast?.message == "수지에게 '보고싶어'를 보냈어요")
    #expect(vm.toast?.style == .success)
    #expect(fetcher.sentCalls.first?.1 == unread.id)
    #expect(
      tracker.entries.last
        == .init(
          event: "emotion_sent",
          properties: [
            "emotion_type": "miss_you",
            "source": "reply_sheet",
            "is_same_as_received": "true",
          ]
        )
    )
  }

  @Test func replySheetFailureKeepsSheetShowsErrorToastAndTracksEvent() async {
    let unread = makeUnread(type: .love)
    let fetcher = StubEmotionFetcher()
    fetcher.latestResult = .success(LatestEmotions(latestReceived: unread, latestSent: nil))
    fetcher.sendHandler = { _, _ in throw DummyError() }
    let tracker = RecordingTracker()
    let vm = HomeViewModel(emotionFetcher: fetcher, analytics: tracker)
    await vm.load()

    vm.openEmotionReplySheet()
    await vm.sendEmotionFromReplySheet(.sorry)

    #expect(vm.isEmotionReplySheetPresented)
    #expect(vm.unreadReceivedEmotion?.id == unread.id)
    #expect(vm.toast?.style == .error)
    #expect(vm.toast?.message == "마음을 보내지 못했어요. 다시 시도해 주세요.")
    #expect(
      tracker.entries.last
        == .init(
          event: "emotion_send_failed",
          properties: ["emotion_type": "sorry", "source": "reply_sheet"]
        )
    )
  }

  @Test func replySheetDuplicateTapWhileSendingIsIgnored() async {
    let unread = makeUnread(type: .missYou)
    let fetcher = StubEmotionFetcher()
    fetcher.latestResult = .success(LatestEmotions(latestReceived: unread, latestSent: nil))
    fetcher.sendHandler = { type, replyToId in
      try? await Task.sleep(for: .milliseconds(50))
      return EmotionItem(
        id: UUID(),
        type: type,
        senderId: UUID(),
        replyToId: replyToId,
        createdAt: Date(),
        readAt: nil
      )
    }
    let vm = HomeViewModel(emotionFetcher: fetcher)
    await vm.load()
    vm.openEmotionReplySheet()

    async let first: Void = vm.sendEmotionFromReplySheet(.missYou)
    async let second: Void = vm.sendEmotionFromReplySheet(.love)
    _ = await (first, second)

    #expect(fetcher.sentCalls.count == 1)
    #expect(fetcher.sentCalls[0].0 == .missYou)
    #expect(fetcher.sentCalls[0].1 == unread.id)
  }

  @Test func replySheetCloseTracksCloseMethod() async {
    let unread = makeUnread(type: .love)
    let fetcher = StubEmotionFetcher()
    fetcher.latestResult = .success(LatestEmotions(latestReceived: unread, latestSent: nil))
    let tracker = RecordingTracker()
    let vm = HomeViewModel(emotionFetcher: fetcher, analytics: tracker)
    await vm.load()

    vm.openEmotionReplySheet()
    vm.closeEmotionReplySheet(method: .dim)
    #expect(!vm.isEmotionReplySheetPresented)
    #expect(
      tracker.entries.last
        == .init(event: "emotion_reply_sheet_closed", properties: ["close_method": "dim"])
    )
  }

  @Test func sendFailureRecoversStateShowsErrorToastAndTracksEvent() async {
    let fetcher = StubEmotionFetcher()
    fetcher.sendHandler = { _, _ in throw DummyError() }
    let tracker = RecordingTracker()
    let vm = HomeViewModel(emotionFetcher: fetcher, analytics: tracker)
    await vm.load()

    await vm.openEmotionCall()
    await vm.sendEmotionFromCall(.sorry)

    #expect(vm.emotionCallState == .send)
    #expect(vm.toast?.style == .error)
    #expect(vm.toast?.message == "마음을 보내지 못했어요. 다시 시도해 주세요.")
    #expect(
      tracker.entries.last
        == .init(
          event: "emotion_send_failed",
          properties: ["emotion_type": "sorry", "source": "call_send"]
        )
    )
  }

  @Test func homeLoadsNormallyWhenEmotionFetchFails() async {
    let fetcher = StubEmotionFetcher()
    fetcher.latestResult = .failure(DummyError())
    let vm = HomeViewModel(emotionFetcher: fetcher)

    await vm.load()

    if case .loaded = vm.state {
      #expect(vm.unreadReceivedEmotion == nil)
      if case .highlight = vm.activeBubble {
        // 기존 일기 하이라이트가 정상 표시된다.
      } else {
        Issue.record("Expected highlight bubble fallback")
      }
    } else {
      Issue.record("Expected loaded state even when emotion fetch fails")
    }
  }

  @Test func duplicateTapWhileSendingIsIgnored() async {
    let fetcher = StubEmotionFetcher()
    fetcher.sendHandler = { type, replyToId in
      try? await Task.sleep(for: .milliseconds(50))
      return EmotionItem(
        id: UUID(),
        type: type,
        senderId: UUID(),
        replyToId: replyToId,
        createdAt: Date(),
        readAt: nil
      )
    }
    let vm = HomeViewModel(emotionFetcher: fetcher)
    await vm.load()
    await vm.openEmotionCall()

    async let first: Void = vm.sendEmotionFromCall(.love)
    async let second: Void = vm.sendEmotionFromCall(.sorry)
    _ = await (first, second)

    #expect(fetcher.sentCalls.count == 1)
    #expect(fetcher.sentCalls[0].0 == .love)
  }

  @Test func closingCallWhileSendingDoesNotReopenOverlay() async {
    let fetcher = StubEmotionFetcher()
    fetcher.sendHandler = { type, replyToId in
      try? await Task.sleep(for: .milliseconds(50))
      return EmotionItem(
        id: UUID(),
        type: type,
        senderId: UUID(),
        replyToId: replyToId,
        createdAt: Date(),
        readAt: nil
      )
    }
    let vm = HomeViewModel(emotionFetcher: fetcher)
    await vm.load()
    await vm.openEmotionCall()

    let sendTask = Task { await vm.sendEmotionFromCall(.love) }
    try? await Task.sleep(for: .milliseconds(10))
    vm.closeEmotionCall(method: .button)
    await sendTask.value

    #expect(vm.emotionCallState == .closed)
    #expect(vm.latestSentEmotion?.type == .love)
  }

  @Test func closingCallWithoutSendingTracksDidSendFalse() async {
    let fetcher = StubEmotionFetcher()
    let tracker = RecordingTracker()
    let vm = HomeViewModel(emotionFetcher: fetcher, analytics: tracker)
    await vm.load()

    await vm.openEmotionCall()
    vm.closeEmotionCall(method: .button)

    #expect(vm.emotionCallState == .closed)
    #expect(
      tracker.entries.last
        == .init(
          event: "emotion_call_closed",
          properties: ["close_method": "button", "did_send": "false"]
        )
    )
  }

  @Test func displayLabelPrefixesOnlyMatchingReceivedEmotion() {
    #expect(EmotionType.missYou.displayLabel(receivedType: .missYou) == "나도 보고싶어")
    #expect(EmotionType.love.displayLabel(receivedType: .missYou) == "사랑해")
    #expect(EmotionType.sorry.displayLabel(receivedType: nil) == "미안해")
  }
}
