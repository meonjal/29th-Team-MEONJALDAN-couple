import DesignSystem
import SwiftUI

public struct HomeView: View {
  @Environment(\.scenePhase) private var scenePhase
  @AppStorage("ut.nextComparisonStartsWithB") private var nextStartsWithB = false
  @State private var measurement: UTMeasurement?
  @State private var attribution = UTTapProbe.Attribution()
  @State private var comparison: HomeComparison?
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
  @State private var detailSheetDragOffset: CGFloat = 0
  @State private var settingsSheetDragOffset: CGFloat = 0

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
          partnerAssetKey: viewModel.selectedTab == .home && visibleVariant == .variantB
            ? "character_partner" : nil,
          unreadNotificationCount: unreadNotificationCount,
          onPartnerTap: { Task { await viewModel.openEmotionCall() } },
          onNotificationTap: onNotificationTap,
          onMenuTap: {
            attribution.mark("settings")
            settingsSheetDragOffset = 0
            withAnimation(.spring(duration: 0.22)) {
              viewModel.openUTSettings()
            }
            onMenuTap()
          }
        )

        content
          .frame(maxWidth: .infinity, maxHeight: .infinity)

        BottomNavBar(
          selectedTab: viewModel.selectedTab,
          onSelectTab: { tab in
            if tab == .record {
              attribution.mark("record")
              if measurement?.result.order != nil { measurement?.result.recordTabs += 1 }
            }
            viewModel.selectTab(tab)
            onSelectTab(tab)
          },
          onFabTap: {
            let expanded = withAnimation(.spring(duration: 0.22)) {
              viewModel.tapFab()
            }
            if expanded {
              attribution.mark("compose")
              if measurement?.result.order != nil { measurement?.result.recordStarts += 1 }
              sheetDragOffset = 0
              onFabTap()
              Task { await viewModel.loadTodayQuestion() }
            }
          }
        )
      }
      .background(Tokens.colorBgPage.ignoresSafeArea())
      .allowsHitTesting(comparison == nil && !viewModel.isOnboardingPresented)
      .accessibilityHidden(
        comparison != nil || viewModel.isOnboardingPresented || viewModel.isUTSettingsPresented
          || viewModel.isRecordMenuExpanded || viewModel.selectedRecordForDetail != nil
          || viewModel.todayQuestionSheetMode != nil || viewModel.composer != nil
          || viewModel.isEmotionReplySheetPresented || viewModel.emotionCallState.isPresented
      )

      if let comparison {
        Color.clear
          .accessibilityElement(children: .ignore)
          .accessibilityLabel(comparison.current.title)
          .accessibilityIdentifier("home.comparison")
      }

      if viewModel.isRecordMenuExpanded {
        sheetOverlay(
          dismissLabel: "남기기 시트 닫기",
          dragOffset: $sheetDragOffset,
          dimZIndex: 1,
          sheetZIndex: 2,
          onDismiss: closeSheet
        ) {
          RecordSheet(
            question: sheetQuestion,
            items: HomeRecordAction.allCases.map(\.sheetItem),
            onQuestionAction: {
              let action = withAnimation(.spring(duration: 0.2)) {
                viewModel.selectQuestionAction()
              }
              if let action {
                withAnimation(.easeInOut(duration: 0.22)) {
                  viewModel.openTodayQuestion(for: action)
                }
                onQuestionAction(action)
              }
            },
            onSelectItem: { item in
              guard let action = HomeRecordAction(rawValue: item.id) else { return }
              let selected = withAnimation(.spring(duration: 0.2)) {
                viewModel.selectRecordAction(action)
              }
              if selected {
                withAnimation(.easeInOut(duration: 0.22)) {
                  viewModel.openComposer(action)
                }
                onRecordAction(action)
              }
            }
          )
        }
      }

      if viewModel.isEmotionReplySheetPresented {
        sheetOverlay(
          dismissLabel: "감정 답장 시트 닫기",
          dragOffset: $replySheetDragOffset,
          dimZIndex: 3,
          sheetZIndex: 4,
          onDismiss: closeReplySheet
        ) {
          emotionReplySheetContent
        }
      }

      if viewModel.emotionCallState.isPresented {
        emotionCallOverlay
          .transition(.opacity)
          .zIndex(5)
      }

      if let record = viewModel.selectedRecordForDetail {
        sheetOverlay(
          dismissLabel: "기록 상세 시트 닫기",
          dragOffset: $detailSheetDragOffset,
          dimZIndex: 6,
          sheetZIndex: 7,
          onDismiss: { _ in
            withAnimation(.spring(duration: 0.2)) {
              viewModel.closeRecordDetail()
            }
          }
        ) {
          UTRecordDetailSheet(
            record: record,
            hasAnsweredTodayQuestion: viewModel.hasAnsweredTodayQuestion,
            onOpenTodayQuestion: {
              withAnimation(.easeInOut(duration: 0.22)) {
                viewModel.openTodayQuestionFromDetail()
              }
            },
            onClose: {
              withAnimation(.spring(duration: 0.2)) {
                viewModel.closeRecordDetail()
              }
            }
          )
        }
      }

      if let questionMode = viewModel.todayQuestionSheetMode {
        UTTodayQuestionSheet(
          question: viewModel.currentTodayQuestion,
          partnerName: viewModel.partnerName,
          mode: questionMode,
          myAnswer: viewModel.myTodayQuestionAnswer,
          partnerAnswer: viewModel.partnerTodayQuestionAnswer,
          selectedReactions: viewModel.selectedQuestionReactions,
          comments: viewModel.todayQuestionComments,
          attachedPhotos: viewModel.myAnswerRecord?.localPhotos ?? [],
          onSubmitAnswer: { answer, photo in
            withAnimation(.spring(duration: 0.25)) {
              viewModel.submitTodayQuestionAnswer(answer, image: photo)
              if viewModel.hasAnsweredTodayQuestion { measurement?.result.answered = true }
            }
          },
          onToggleReaction: { reaction in
            viewModel.toggleQuestionReaction(reaction)
          },
          onSendComment: { comment in
            viewModel.addQuestionComment(comment)
          },
          onClose: {
            withAnimation(.easeInOut(duration: 0.2)) {
              viewModel.closeTodayQuestionSheet()
            }
          }
        )
        .transition(.move(edge: .trailing).combined(with: .opacity))
        .zIndex(9)
      }

      if let mode = viewModel.composer {
        UTPhotoComposeSheet(
          mode: mode,
          todayQuestionPrompt: viewModel.currentTodayQuestion.content,
          canAnswer: !viewModel.hasAnsweredTodayQuestion,
          onSubmit: { photos, caption, asTodayQuestionAnswer in
            guard viewModel.composer != nil else { return }
            withAnimation(.spring(duration: 0.25)) {
              viewModel.submitPhotoRecords(
                photos: [],
                caption: caption,
                asTodayQuestionAnswer: asTodayQuestionAnswer,
                localPhotos: photos
              )
              if viewModel.composer == nil {
                measurement?.result.posted = true
                if asTodayQuestionAnswer { measurement?.result.answered = true }
              }
            }
          },
          onClose: {
            withAnimation(.easeInOut(duration: 0.2)) {
              viewModel.closePhotoCompose()
            }
          }
        )
        .transition(.move(edge: .trailing).combined(with: .opacity))
        .zIndex(11)
      }

      if viewModel.isUTSettingsPresented {
        sheetOverlay(
          dismissLabel: "UT 설정 시트 닫기",
          dragOffset: $settingsSheetDragOffset,
          dimZIndex: 12,
          sheetZIndex: 13,
          onDismiss: { _ in
            withAnimation(.spring(duration: 0.2)) {
              viewModel.closeUTSettings()
            }
          }
        ) {
          UTSettingsSheet(
            currentVariant: viewModel.homeVariant,
            recordFilter: viewModel.variantBRecordFilter,
            onSelectFilter: viewModel.selectVariantBFilter,
            onReplayOnboarding: {
              withAnimation(.easeInOut(duration: 0.25)) {
                viewModel.replayOnboarding()
              }
            },
            measurement: measurement,
            onMeasure: {
              measurement = UTMeasurement()
              viewModel.replayOnboarding()
            },
            onReset: {
              Task {
                await viewModel.resetSession()
                if viewModel.isOnboardingPresented { measurement = nil }
              }
            },
            onCompare: {
              viewModel.selectHomeVariant(.variantA)
              comparison = HomeComparison(first: nextStartsWithB ? .variantB : .variantA)
            },
            onSelectVariant: { variant in
              withAnimation(.easeInOut(duration: 0.2)) {
                viewModel.selectHomeVariant(variant)
              }
            },
            onClose: {
              withAnimation(.spring(duration: 0.2)) {
                viewModel.closeUTSettings()
              }
            }
          )
        }
      }

      if viewModel.isOnboardingPresented {
        UTOnboardingView(
          onComplete: { result in
            withAnimation(.easeInOut(duration: 0.25)) {
              viewModel.completeOnboarding(result: result)
              if !viewModel.isOnboardingPresented { measurement?.result.onboarding = true }
            }
          },
          onSkip: {
            withAnimation(.easeInOut(duration: 0.25)) {
              viewModel.skipOnboarding()
            }
          }
        )
        .id(viewModel.onboardingSessionId)
        .transition(.opacity)
        .zIndex(14)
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
        .zIndex(15)
      }
    }
    #if canImport(UIKit)
      .background {
        UTTapProbe(
          enabled: comparison == nil && viewModel.canSwitchHomeVariant,
          variant: viewModel.homeVariant, measurement: measurement, attribution: attribution)
        HomeVariantGesture(isEnabled: comparison == nil && viewModel.canSwitchHomeVariant) {
          withAnimation(.easeInOut(duration: 0.2)) {
            viewModel.toggleHomeVariant()
          }
        }
      }
    #endif
    .task { await viewModel.load() }
    .onChange(of: scenePhase) { _, phase in
      measurement?.active(phase == .active && comparison == nil)
      if phase != .active { comparison?.pause(at: ProcessInfo.processInfo.systemUptime) }
    }
    .task(id: comparison != nil && scenePhase == .active) {
      while comparison != nil && scenePhase == .active && !Task.isCancelled {
        comparison?.resume(at: ProcessInfo.processInfo.systemUptime)
        guard let delay = comparison?.remaining else { return }
        do { try await Task.sleep(for: .seconds(delay)) } catch { return }
        guard !Task.isCancelled, scenePhase == .active else { return }
        if comparison?.advance(at: ProcessInfo.processInfo.systemUptime) == true {
          if let first = comparison?.first { measurement?.begin(first: first) }
          comparison = nil
          nextStartsWithB.toggle()
        }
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

  private var visibleVariant: HomeVariant {
    comparison?.current ?? viewModel.homeVariant
  }

  private var unreadNotificationCount: Int {
    if case .loaded(let summary) = viewModel.state {
      return summary.unreadNotificationCount
    }
    return 0
  }

  @ViewBuilder
  private var content: some View {
    if viewModel.selectedTab == .record {
      UTJournalView(
        records: viewModel.journalRecords,
        selectedDay: viewModel.selectedDiaryDay,
        onSelectDay: { day in
          viewModel.selectDiaryDay(day)
        },
        onSelectRecord: { record in
          detailSheetDragOffset = 0
          withAnimation(.spring(duration: 0.22)) {
            viewModel.openRecordDetail(record)
          }
        },
        onTapQuestion: { record in
          detailSheetDragOffset = 0
          withAnimation(.easeInOut(duration: 0.22)) {
            if record.id == viewModel.myAnswerRecord?.id {
              viewModel.openTodayQuestion(for: .view)
            } else {
              viewModel.openRecordDetail(record)
            }
          }
        }
      )
    } else {
      switch viewModel.state {
      case .loading:
        loadingView
      case .loaded(let summary):
        switch visibleVariant {
        case .variantA:
          loadedView(summary)
        case .variantB:
          UTHomeVariantBView(
            summary: summary,
            selectedFilter: comparison == nil ? viewModel.variantBRecordFilter : .all,
            records: comparison == nil
              ? viewModel.filteredVariantBRecords : UTSampleData.initialRecords,
            questionContent: comparison == nil
              ? viewModel.currentTodayQuestion.content : UTSampleData.todayQuestionContent,
            myAnswer: comparison == nil
              ? viewModel.myTodayQuestionAnswer
              : "너랑 데이트 하러 가는 모든 순간이 설레 꺅 >< 가는 길에 네 카톡 하나 오면 혼자 웃고",
            myPhoto: comparison == nil ? viewModel.myAnswerRecord?.localPhotos.first : nil,
            isComparing: comparison != nil,
            onSelectRecord: { record in
              if !record.isMine { attribution.mark("news") }
              detailSheetDragOffset = 0
              withAnimation(.spring(duration: 0.22)) {
                viewModel.openRecordDetail(record)
              }
            },
            onTapQuestion: {
              withAnimation(.easeInOut(duration: 0.22)) {
                viewModel.openTodayQuestion(
                  for: viewModel.hasAnsweredTodayQuestion ? .view : .answer
                )
              }
            }
          )
        }
      case .failed:
        failedView
      }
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
                attribution.mark("news")
                detailSheetDragOffset = 0
                withAnimation(.spring(duration: 0.22)) {
                  viewModel.openHighlightDetail(targetId: consumed.targetId)
                }
                onHighlightTap(consumed)
              }
            }
            .accessibilityIdentifier("home.highlight")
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

  @ViewBuilder
  private func sheetOverlay<SheetContent: View>(
    dismissLabel: String,
    dragOffset: Binding<CGFloat>,
    dimZIndex: Double,
    sheetZIndex: Double,
    onDismiss: @escaping (HomeSheetCloseMethod) -> Void,
    @ViewBuilder content: () -> SheetContent
  ) -> some View {
    Tokens.colorBgDim
      .ignoresSafeArea()
      .contentShape(Rectangle())
      .onTapGesture { onDismiss(.dim) }
      .accessibilityLabel(dismissLabel)
      .accessibilityAddTraits(.isButton)
      .transition(.opacity)
      .zIndex(dimZIndex)

    VStack(spacing: 0) {
      Spacer(minLength: 0)
      content()
        .offset(y: dragOffset.wrappedValue)
        .gesture(
          DragGesture()
            .onChanged { value in
              dragOffset.wrappedValue = max(0, value.translation.height)
            }
            .onEnded { value in
              // 시트를 충분히 끌었거나 빠르게 내렸으면 닫는다.
              if value.translation.height > 80 || value.predictedEndTranslation.height > 200 {
                onDismiss(.drag)
              } else {
                withAnimation(.spring(duration: 0.2)) { dragOffset.wrappedValue = 0 }
              }
            }
        )
    }
    .ignoresSafeArea(edges: .bottom)
    .transition(.move(edge: .bottom))
    .zIndex(sheetZIndex)
  }

  private var sheetQuestion: RecordSheetQuestionState {
    switch viewModel.questionCard {
    case .loading: .loading
    case .hidden: .hidden
    case .loaded(let question): .loaded(question.card(partnerName: viewModel.partnerName))
    }
  }

  private func closeSheet(_ method: HomeSheetCloseMethod) {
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
      EmotionOption(
        id: type.rawValue,
        label: type.displayLabel(receivedType: receivedType),
        iconName: type.iconName,
        accessibilityLabel: type.accessibilityLabel
      )
    }
    return TimedEmotionCallOverlay(
      partnerName: viewModel.partnerName,
      partnerAssetKey: partnerAssetKey,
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

  private var emotionReplySheetContent: some View {
    let receivedType = viewModel.unreadReceivedEmotion?.type
    let options = EmotionType.allCases.map { type in
      EmotionOption(
        id: type.rawValue,
        label: type.displayLabel(receivedType: receivedType),
        iconName: type.iconName,
        accessibilityLabel: type.accessibilityLabel
      )
    }
    return EmotionReplySheet(
      title: "\(viewModel.partnerName)에게 나도 마음 보내기",
      options: options,
      highlightedId: receivedType?.rawValue,
      isSending: viewModel.isSendingEmotion,
      onSelectOption: { option in
        guard let type = EmotionType(rawValue: option.id) else { return }
        Task { await viewModel.sendEmotionFromReplySheet(type) }
      }
    )
  }

  private func closeReplySheet(_ method: HomeSheetCloseMethod) {
    withAnimation(.spring(duration: 0.2)) {
      viewModel.closeEmotionReplySheet(method: method)
    }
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

private struct TimedEmotionCallOverlay: View {
  let partnerName: String
  let partnerAssetKey: String
  let subtitle: String
  let bubbleText: String?
  let options: [EmotionOption]
  let selectedId: String?
  let highlightedId: String?
  let isSending: Bool
  let onSelectOption: (EmotionOption) -> Void
  let onClose: () -> Void
  @State private var elapsedSeconds: Int = 0

  var body: some View {
    EmotionCallOverlay(
      partnerName: partnerName,
      partnerAssetKey: partnerAssetKey,
      elapsedText: formattedElapsed(elapsedSeconds),
      subtitle: subtitle,
      bubbleText: bubbleText,
      options: options,
      selectedId: selectedId,
      highlightedId: highlightedId,
      isSending: isSending,
      onSelectOption: onSelectOption,
      onClose: onClose
    )
    .task {
      elapsedSeconds = 0
      while !Task.isCancelled {
        try? await Task.sleep(for: .seconds(1))
        guard !Task.isCancelled else { break }
        elapsedSeconds += 1
      }
    }
  }

  private func formattedElapsed(_ seconds: Int) -> String {
    let minutes = seconds / 60
    let secs = seconds % 60
    return String(format: "%02d : %02d", minutes, secs)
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
