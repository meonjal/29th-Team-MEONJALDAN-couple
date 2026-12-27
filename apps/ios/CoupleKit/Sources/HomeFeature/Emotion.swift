import APIClient
import DesignSystem
import Foundation

public enum EmotionType: String, Equatable, Sendable, CaseIterable {
  case love = "LOVE"
  case missYou = "MISS_YOU"
  case sorry = "SORRY"
  case upset = "UPSET"

  public var label: String {
    switch self {
    case .love: "사랑해"
    case .missYou: "보고싶어"
    case .sorry: "미안해"
    case .upset: "속상해"
    }
  }

  public var emoji: String {
    switch self {
    case .love: "😍"
    case .missYou: "🥺"
    case .sorry: "😢"
    case .upset: "😤"
    }
  }

  public var iconName: String {
    switch self {
    case .love: "ic_emotion_love"
    case .missYou: "ic_emotion_miss_you"
    case .sorry: "ic_emotion_sorry"
    case .upset: "ic_emotion_upset"
    }
  }

  public var analyticsValue: String {
    switch self {
    case .love: "love"
    case .missYou: "miss_you"
    case .sorry: "sorry"
    case .upset: "upset"
    }
  }

  public func displayLabel(receivedType: EmotionType?) -> String {
    receivedType == self ? "나도 \(label)" : label
  }

  public var accessibilityLabel: String { "\(label) 보내기" }
}

public struct EmotionItem: Equatable, Sendable {
  public let id: UUID
  public let type: EmotionType
  public let senderId: UUID
  public let replyToId: UUID?
  public let createdAt: Date
  public let readAt: Date?

  public init(
    id: UUID,
    type: EmotionType,
    senderId: UUID,
    replyToId: UUID?,
    createdAt: Date,
    readAt: Date?
  ) {
    self.id = id
    self.type = type
    self.senderId = senderId
    self.replyToId = replyToId
    self.createdAt = createdAt
    self.readAt = readAt
  }

  public var isUnread: Bool { readAt == nil }

  public func markedRead(at date: Date = Date()) -> EmotionItem {
    EmotionItem(
      id: id,
      type: type,
      senderId: senderId,
      replyToId: replyToId,
      createdAt: createdAt,
      readAt: readAt ?? date
    )
  }
}

public struct LatestEmotions: Equatable, Sendable {
  public let latestReceived: EmotionItem?
  public let latestSent: EmotionItem?

  public init(latestReceived: EmotionItem?, latestSent: EmotionItem?) {
    self.latestReceived = latestReceived
    self.latestSent = latestSent
  }
}

public enum EmotionCallState: Equatable, Sendable {
  case closed
  case send
  case sent(EmotionType)
  case receivedCall(EmotionItem)

  public var isPresented: Bool { self != .closed }
}

public enum EmotionSendSource: String, Equatable, Sendable {
  case callSend = "call_send"
  case callReply = "call_reply"
  case replySheet = "reply_sheet"
}

public enum EmotionCallCloseMethod: String, Equatable, Sendable {
  case button
  case back
}

public struct HomeToast: Equatable, Sendable, Identifiable {
  public let id: UUID
  public let message: String
  public let style: CoupleToastStyle

  public init(id: UUID = UUID(), message: String, style: CoupleToastStyle) {
    self.id = id
    self.message = message
    self.style = style
  }
}

public enum HomeBubbleContent: Equatable, Sendable {
  case receivedEmotion(EmotionItem, message: String, ctaLabel: String)
  case repliedEmotion(message: String)
  case highlight(HomeHighlight)
}

/// 감정 조회·전송·확인. 테스트에서 가짜 구현으로 바꿀 수 있게 프로토콜로 둔다.
public protocol EmotionFetching: Sendable {
  func fetchLatestEmotions() async throws -> LatestEmotions
  func sendEmotion(type: EmotionType, replyToId: UUID?) async throws -> EmotionItem
  func markEmotionRead(id: UUID) async throws -> EmotionItem
}

/// 미리보기·서버 없는 개발용 어댑터.
public struct PreviewEmotionFetcher: EmotionFetching {
  private let latest: LatestEmotions

  public init(latest: LatestEmotions = LatestEmotions(latestReceived: nil, latestSent: nil)) {
    self.latest = latest
  }

  public func fetchLatestEmotions() async throws -> LatestEmotions {
    latest
  }

  public func sendEmotion(type: EmotionType, replyToId: UUID?) async throws -> EmotionItem {
    EmotionItem(
      id: UUID(),
      type: type,
      senderId: UUID(),
      replyToId: replyToId,
      createdAt: Date(),
      readAt: nil
    )
  }

  public func markEmotionRead(id: UUID) async throws -> EmotionItem {
    EmotionItem(
      id: id,
      type: latest.latestReceived?.type ?? .love,
      senderId: latest.latestReceived?.senderId ?? UUID(),
      replyToId: nil,
      createdAt: latest.latestReceived?.createdAt ?? Date(),
      readAt: Date()
    )
  }
}

/// 생성된 APIClient로 user-api의 `/api/emotions`를 부르는 어댑터(ADR 0008).
public struct APIEmotionFetcher: EmotionFetching {
  private let userId: UUID

  public init(userId: UUID) {
    self.userId = userId
  }

  public func fetchLatestEmotions() async throws -> LatestEmotions {
    let data = try await EmotionAPI.getLatestEmotion(xUserId: userId).data
    return LatestEmotions(
      latestReceived: data.latestReceived.map(Self.mapItem),
      latestSent: data.latestSent.map(Self.mapItem)
    )
  }

  public func sendEmotion(type: EmotionType, replyToId: UUID?) async throws -> EmotionItem {
    let request = SendEmotionRequest(type: Self.mapRequestType(type), replyToId: replyToId)
    let data = try await EmotionAPI.sendEmotion(
      xUserId: userId,
      sendEmotionRequest: request
    ).data
    return Self.mapItem(data)
  }

  public func markEmotionRead(id: UUID) async throws -> EmotionItem {
    let data = try await EmotionAPI.readEmotion(xUserId: userId, id: id).data
    return Self.mapItem(data)
  }

  private static func mapItem(_ item: EmotionItemResponse) -> EmotionItem {
    let mappedType: EmotionType =
      switch item.type {
      case .love: .love
      case .missYou: .missYou
      case .sorry: .sorry
      case .upset: .upset
      }
    return EmotionItem(
      id: item.id,
      type: mappedType,
      senderId: item.senderId,
      replyToId: item.replyToId,
      createdAt: item.createdAt,
      readAt: item.readAt
    )
  }

  private static func mapRequestType(_ type: EmotionType) -> SendEmotionRequest.ModelType {
    switch type {
    case .love: .love
    case .missYou: .missYou
    case .sorry: .sorry
    case .upset: .upset
    }
  }
}

/// 사용자 ID가 없어 감정 API를 부를 수 없을 때 쓴다.
public struct UnavailableEmotionFetcher: EmotionFetching {
  public struct Unavailable: Error {}

  public init() {}

  public func fetchLatestEmotions() async throws -> LatestEmotions {
    throw Unavailable()
  }

  public func sendEmotion(type: EmotionType, replyToId: UUID?) async throws -> EmotionItem {
    throw Unavailable()
  }

  public func markEmotionRead(id: UUID) async throws -> EmotionItem {
    throw Unavailable()
  }
}
