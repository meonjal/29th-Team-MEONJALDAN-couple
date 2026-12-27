import DesignSystem
import SwiftUI

public struct HomeView: View {
  @State private var viewModel: HomeViewModel
  private let onNotificationTap: () -> Void
  private let onMenuTap: () -> Void
  private let onSelectTab: (BottomNavTab) -> Void
  private let onFabTap: () -> Void
  private let onHighlightTap: (HomeHighlight) -> Void
  private let onRecordAction: (HomeRecordAction) -> Void
  private let onQuestionAction: (TodayQuestionAction) -> Void
  @State private var sheetDragOffset: CGFloat = 0
  @State private var replySheetDragOffset: CGFloat = 0
  @State private var callElapsedSeconds: Int = 0

  public init(
    viewModel: HomeViewModel = HomeViewModel(),
    onNotificationTap: @escaping () -> Void = {},
    onMenuTap: @escaping () -> Void = {},
    onSelectTab: @escaping (BottomNavTab) -> Void = { _ in },
    onFabTap: @escaping () -> Void = {},
    onHighlightTap: @escaping (HomeHighlight) -> Void = { _ in },
    onRecordAction: @escaping (HomeRecordAction) -> Void = { _ in },
    onQuestionAction: @escaping (TodayQuestionAction) -> Void = { _ in }
  ) {
    _viewModel = State(initialValue: viewModel)
    self.onNotificationTap = onNotificationTap
    self.onMenuTap = onMenuTap
    self.onSelectTab = onSelectTab
    self.onFabTap = onFabTap
    self.onHighlightTap = onHighlightTap
    self.onRecordAction = onRecordAction
    self.onQuestionAction = onQuestionAction
  }

  public var body: some View {
    ZStack {
      VStack(spacing: 0) {
        TopNavBar(
          unreadNotificationCount: unreadNotificationCount,
          onNotificationTap: onNotificationTap,
          onMenuTap: onMenuTap
        )

        content
          .frame(maxWidth: .infinity, maxHeight: .infinity)

        BottomNavBar(
          selectedTab: viewModel.selectedTab,
          onSelectTab: { tab in
            viewModel.selectTab(tab)
            onSelectTab(tab)
          },
          onFabTap: {
            let expanded = withAnimation(.spring(duration: 0.22)) {
              viewModel.tapFab()
            }
            if expanded {
              sheetDragOffset = 0
              onFabTap()
              Task { await viewModel.loadTodayQuestion() }
            }
          }
        )
      }
      .background(Tokens.colorBgPage.ignoresSafeArea())

      if viewModel.isRecordMenuExpanded {
        Tokens.colorBgDim
          .ignoresSafeArea()
          .contentShape(Rectangle())
          .onTapGesture { closeSheet(.dim) }
          .accessibilityLabel("남기기 시트 닫기")
          .accessibilityAddTraits(.isButton)
          .transition(.opacity)
          .zIndex(1)

        recordSheet
          .transition(.move(edge: .bottom))
          .zIndex(2)
      }

      if viewModel.isEmotionReplySheetPresented {
        Tokens.colorBgDim
          .ignoresSafeArea()
          .contentShape(Rectangle())
          .onTapGesture { closeReplySheet(.dim) }
          .accessibilityLabel("감정 답장 시트 닫기")
          .accessibilityAddTraits(.isButton)
          .transition(.opacity)
          .zIndex(3)

        emotionReplySheet
          .transition(.move(edge: .bottom))
          .zIndex(4)
      }

      if viewModel.emotionCallState.isPresented {
        emotionCallOverlay
          .transition(.opacity)
          .zIndex(5)
      }

      if let toast = viewModel.toast {
        VStack {
          Spacer()
          CoupleToast(message: toast.message, style: toast.style)
            .padding(.horizontal, Tokens.spacingMl)
            .padding(.bottom, Tokens.spacingXl)
        }
        .allowsHitTesting(false)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .zIndex(6)
      }
    }
    .task { await viewModel.load() }
    .task(id: viewModel.emotionCallState.isPresented) {
      guard viewModel.emotionCallState.isPresented else {
        callElapsedSeconds = 0
        return
      }
      callElapsedSeconds = 0
      while !Task.isCancelled {
        try? await Task.sleep(for: .seconds(1))
        guard !Task.isCancelled else { break }
        callElapsedSeconds += 1
      }
    }
    .task(id: viewModel.toast?.id) {
      guard let toastId = viewModel.toast?.id else { return }
      try? await Task.sleep(for: .milliseconds(2500))
      guard !Task.isCancelled, viewModel.toast?.id == toastId else { return }
      withAnimation(.easeOut(duration: 0.2)) {
        viewModel.dismissToast()
      }
    }
  }

  private var unreadNotificationCount: Int {
    if case .loaded(let summary) = viewModel.state {
      return summary.unreadNotificationCount
    }
    return 0
  }

  @ViewBuilder
  private var content: some View {
    switch viewModel.state {
    case .loading:
      loadingView
    case .loaded(let summary):
      loadedView(summary)
    case .failed:
      failedView
    }
  }

  private var loadingView: some View {
    VStack(spacing: Tokens.spacingMd) {
      ProgressView()
        .tint(Tokens.colorIconPrimary)
      Text("홈 정보를 불러오는 중이에요")
        .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeSubhead))
        .foregroundStyle(Tokens.colorTextSecondary)
    }
    .padding(Tokens.spacingLg)
  }

  private func loadedView(_ summary: HomeSummary) -> some View {
    VStack(spacing: Tokens.spacingLg) {
      HStack(alignment: .top) {
        let unreadEmotion = viewModel.unreadReceivedEmotion
        Button {
          Task { await viewModel.openEmotionCall() }
        } label: {
          VStack(spacing: Tokens.spacingXs) {
            CharacterAvatarView(
              assetKey: summary.partnerCharacterAssetKey,
              size: 64,
              isPrimary: false,
              isHighlighted: unreadEmotion != nil,
              badgeIconName: unreadEmotion?.type.iconName
            )
            Text("\(summary.partnerName)♥")
              .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeCaption))
              .foregroundStyle(Tokens.colorTextTitle)
              .lineLimit(1)
              .truncationMode(.tail)
          }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
          unreadEmotion.map { "\(summary.partnerName)이 보낸 \($0.type.label) 확인하기" }
            ?? "\(summary.partnerName)에게 마음 보내기"
        )

        Spacer()

        VStack(alignment: .trailing, spacing: Tokens.spacingXs) {
          Text("\(summary.myName) ♥ \(summary.partnerName)")
            .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeSubtitle))
            .foregroundStyle(Tokens.colorTextTitle)
            .lineLimit(1)
          Text("함께한 지 D+\(summary.daysTogether)")
            .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeTitle))
            .foregroundStyle(Tokens.colorTextTitle)
            .lineLimit(1)
        }
      }
      .padding(.horizontal, Tokens.spacingMl)
      .padding(.top, Tokens.spacingSm)

      Spacer()

      VStack(spacing: -Tokens.spacingCompact) {
        ZStack {
          switch viewModel.activeBubble {
          case .receivedEmotion(_, let message, let ctaLabel):
            SpeechBubble(message: message, ctaLabel: ctaLabel) {
              replySheetDragOffset = 0
              withAnimation(.spring(duration: 0.22)) {
                viewModel.openEmotionReplySheet()
              }
            }
            .padding(.horizontal, Tokens.spacingMl)
          case .repliedEmotion(let message):
            SpeechBubble(message: message)
              .padding(.horizontal, Tokens.spacingMl)
          case .highlight(let highlight):
            SpeechBubble(
              message: highlight.message,
              ctaLabel: highlight.ctaLabel
            ) {
              if let consumed = viewModel.consumeHighlight() {
                onHighlightTap(consumed)
              }
            }
            .padding(.horizontal, Tokens.spacingMl)
          case nil:
            SpeechBubble(message: " ", ctaLabel: " ") {}
              .padding(.horizontal, Tokens.spacingMl)
              .hidden()
              .allowsHitTesting(false)
              .accessibilityHidden(true)
          }
        }
        .zIndex(1)

        CharacterAvatarView(
          assetKey: summary.myCharacterAssetKey,
          size: 312,
          isPrimary: true
        )
      }

      Spacer()
    }
  }

  private var recordSheet: some View {
    VStack(spacing: 0) {
      Spacer(minLength: 0)
      RecordSheet(
        question: sheetQuestion,
        items: HomeRecordAction.allCases.map(\.sheetItem),
        onQuestionAction: {
          let action = withAnimation(.spring(duration: 0.2)) {
            viewModel.selectQuestionAction()
          }
          if let action {
            onQuestionAction(action)
          }
        },
        onSelectItem: { item in
          guard let action = HomeRecordAction(rawValue: item.id) else { return }
          let selected = withAnimation(.spring(duration: 0.2)) {
            viewModel.selectRecordAction(action)
          }
          if selected {
            onRecordAction(action)
          }
        }
      )
      .offset(y: sheetDragOffset)
      .gesture(
        DragGesture()
          .onChanged { value in
            sheetDragOffset = max(0, value.translation.height)
          }
          .onEnded { value in
            // 시트를 충분히 끌었거나 빠르게 내렸으면 닫는다.
            if value.translation.height > 80 || value.predictedEndTranslation.height > 200 {
              closeSheet(.drag)
            } else {
              withAnimation(.spring(duration: 0.2)) { sheetDragOffset = 0 }
            }
          }
      )
    }
    .ignoresSafeArea(edges: .bottom)
  }

  private var sheetQuestion: RecordSheetQuestionState {
    switch viewModel.questionCard {
    case .loading: .loading
    case .hidden: .hidden
    case .loaded(let question): .loaded(question.card(partnerName: viewModel.partnerName))
    }
  }

  private func closeSheet(_ method: HomeRecordMenuCloseMethod) {
    withAnimation(.spring(duration: 0.2)) {
      viewModel.closeRecordMenu(method: method)
    }
  }

  private var emotionCallOverlay: some View {
    let partnerAssetKey: String =
      if case .loaded(let summary) = viewModel.state {
        summary.partnerCharacterAssetKey
      } else {
        "character_partner"
      }
    let receivedType: EmotionType? =
      if case .receivedCall(let item) = viewModel.emotionCallState { item.type } else { nil }
    let selectedType: EmotionType? =
      if case .sent(let type) = viewModel.emotionCallState { type } else { nil }
    let subtitle: String =
      switch viewModel.emotionCallState {
      case .sent:
        "\(viewModel.partnerName)에게 마음이 전해졌어요"
      case .receivedCall(let item):
        "\(viewModel.partnerName)가 '\(item.type.label)'를 보냈어요"
      case .send, .closed:
        "\(viewModel.partnerName)에게 마음을 보내보세요"
      }
    let bubbleText: String? =
      switch viewModel.emotionCallState {
      case .sent(let type):
        "\(type.label) \(type.emoji)"
      case .receivedCall(let item):
        "\(item.type.label) \(item.type.emoji)"
      case .send, .closed:
        nil
      }
    let options = EmotionType.allCases.map { type in
      EmotionCallOption(
        id: type.rawValue,
        label: type.displayLabel(receivedType: receivedType),
        iconName: type.iconName,
        accessibilityLabel: type.accessibilityLabel
      )
    }
    return EmotionCallOverlay(
      partnerName: viewModel.partnerName,
      partnerAssetKey: partnerAssetKey,
      elapsedText: formattedElapsed(callElapsedSeconds),
      subtitle: subtitle,
      bubbleText: bubbleText,
      options: options,
      selectedId: selectedType?.rawValue,
      highlightedId: receivedType?.rawValue,
      isSending: viewModel.isSendingEmotion,
      onSelectOption: { option in
        guard let type = EmotionType(rawValue: option.id) else { return }
        Task { await viewModel.sendEmotionFromCall(type) }
      },
      onClose: {
        withAnimation(.easeOut(duration: 0.2)) {
          viewModel.closeEmotionCall(method: .button)
        }
      }
    )
  }

  private var emotionReplySheet: some View {
    let receivedType = viewModel.unreadReceivedEmotion?.type
    let options = EmotionType.allCases.map { type in
      EmotionReplyOption(
        id: type.rawValue,
        label: type.displayLabel(receivedType: receivedType),
        iconName: type.iconName,
        accessibilityLabel: type.accessibilityLabel
      )
    }
    return VStack(spacing: 0) {
      Spacer(minLength: 0)
      EmotionReplySheet(
        title: "\(viewModel.partnerName)에게 나도 마음 보내기",
        options: options,
        highlightedId: receivedType?.rawValue,
        isSending: viewModel.isSendingEmotion,
        onSelectOption: { option in
          guard let type = EmotionType(rawValue: option.id) else { return }
          Task { await viewModel.sendEmotionFromReplySheet(type) }
        }
      )
      .offset(y: replySheetDragOffset)
      .gesture(
        DragGesture()
          .onChanged { value in
            replySheetDragOffset = max(0, value.translation.height)
          }
          .onEnded { value in
            if value.translation.height > 80 || value.predictedEndTranslation.height > 200 {
              closeReplySheet(.drag)
            } else {
              withAnimation(.spring(duration: 0.2)) { replySheetDragOffset = 0 }
            }
          }
      )
    }
    .ignoresSafeArea(edges: .bottom)
  }

  private func closeReplySheet(_ method: HomeRecordMenuCloseMethod) {
    withAnimation(.spring(duration: 0.2)) {
      viewModel.closeEmotionReplySheet(method: method)
    }
  }

  private func formattedElapsed(_ seconds: Int) -> String {
    let minutes = seconds / 60
    let secs = seconds % 60
    return String(format: "%02d : %02d", minutes, secs)
  }

  private var failedView: some View {
    VStack(spacing: Tokens.spacingLg) {
      Text("홈 정보를 불러오지 못했어요")
        .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeBody))
        .foregroundStyle(Tokens.colorTextPrimary)
      Text("네트워크 연결을 확인한 뒤 다시 시도해 주세요.")
        .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeSubhead))
        .foregroundStyle(Tokens.colorTextSecondary)
        .multilineTextAlignment(.center)
      CoupleButton("다시 확인") {
        Task { await viewModel.load() }
      }
      .frame(maxWidth: 220)
    }
    .padding(Tokens.spacingLg)
  }
}

extension HomeRecordAction {
  var sheetItem: RecordSheetItem {
    switch self {
    case .photo:
      RecordSheetItem(
        id: rawValue, title: title, iconName: "ic_record_camera",
        fallbackSystemName: "camera.fill", iconSize: 32, accessibilityLabel: accessibilityTitle)
    case .doodle:
      RecordSheetItem(
        id: rawValue, title: title, iconName: "ic_record_doodle",
        fallbackSystemName: "scribble.variable", iconSize: 28,
        accessibilityLabel: accessibilityTitle)
    case .text:
      RecordSheetItem(
        id: rawValue, title: title, iconName: "ic_record_write",
        fallbackSystemName: "doc.text.fill", iconSize: 24, accessibilityLabel: accessibilityTitle)
    case .voice:
      RecordSheetItem(
        id: rawValue, title: title, iconName: "ic_record_voice",
        fallbackSystemName: "mic.fill", iconSize: 28, accessibilityLabel: accessibilityTitle)
    }
  }
}
