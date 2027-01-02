import DesignSystem
import SwiftUI
import UniformTypeIdentifiers

/// 실제 피그마 사진 자산(`ut_date`, `ut_hill`, `ut_sheep`)을 일관된 카드로 렌더링한다.
struct UTSamplePhotoCard: View {
  let photo: UTSamplePhoto
  let height: CGFloat
  let showsTitleBadge: Bool

  var body: some View {
    ZStack(alignment: .bottomLeading) {
      Color.clear
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .overlay {
          Image(photo.assetName)
            .resizable()
            .scaledToFill()
        }
        .clipped()

      if showsTitleBadge {
        Text(photo.title)
          .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeCaption))
          .foregroundStyle(Tokens.colorTextInverse)
          .padding(.horizontal, Tokens.spacingSm)
          .padding(.vertical, Tokens.spacingXs)
          .background(Capsule().fill(Tokens.colorBlackAlpha45))
          .padding(Tokens.spacingSm)
      }
    }
    .frame(maxWidth: .infinity)
    .frame(height: height)
    .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusMd))
  }
}

/// 기록 상세 바텀시트.
struct UTRecordDetailSheet: View {
  let record: UTJournalRecord
  let hasAnsweredTodayQuestion: Bool
  let onOpenTodayQuestion: () -> Void
  let onClose: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: Tokens.spacingMd) {
      sheetHandle

      HStack {
        if record.authorName == UTSampleData.partnerName {
          CoupleRemoteImage(assetKey: "character_partner") { image in
            image.resizable().scaledToFill()
          } placeholder: {
            Tokens.colorBgPage
          }
          .frame(width: 44, height: 44)
          .clipShape(Circle())
          .overlay(Circle().stroke(Tokens.colorBorderBrand, lineWidth: 1))
          .accessibilityHidden(true)
        }
        VStack(alignment: .leading, spacing: Tokens.spacingXxs) {
          Text(record.isMine ? "내가 남긴 기록" : "\(record.authorName)의 기록")
            .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeHeading))
            .foregroundStyle(Tokens.colorTextPrimary)
          HStack(spacing: Tokens.spacingXs) {
            Text(record.timeLabel)
            if let location = record.locationLabel {
              Text("·")
              Text(location)
            }
          }
          .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeCaption))
          .foregroundStyle(Tokens.colorTextSecondary)
        }
        Spacer()
        Button(action: onClose) {
          CoupleTemplateIcon(assetName: "ic_close", fallbackSystemName: "xmark")
            .foregroundStyle(Tokens.colorIconSecondary)
            .frame(width: 18, height: 18)
            .padding(Tokens.spacingSm)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("닫기")
      }

      if !record.bodyText.isEmpty {
        let bodyText = Text(record.bodyText)
          .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeBody))
          .foregroundStyle(Tokens.colorTextPrimary)
          .lineSpacing(4)
          .fixedSize(horizontal: false, vertical: true)
        ViewThatFits(in: .vertical) {
          bodyText
          ScrollView { bodyText.frame(maxWidth: .infinity, alignment: .leading) }
        }
        .frame(maxHeight: 160, alignment: .topLeading)
        .fixedSize(horizontal: false, vertical: true)
      }

      if !record.localPhotos.isEmpty {
        RecordPhotoStrip(photos: record.localPhotos)
      } else if record.photos.count > 1 {
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: Tokens.spacingSm) {
            ForEach(Array(record.photos.enumerated()), id: \.offset) { _, photo in
              Color.clear
                .frame(width: 210, height: 180)
                .overlay {
                  Image(photo.assetName)
                    .resizable()
                    .scaledToFill()
                }
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusMd))
            }
          }
        }
      } else if let photo = record.samplePhoto {
        ViewThatFits(in: .vertical) {
          UTSamplePhotoCard(photo: photo, height: 266, showsTitleBadge: false)
          UTSamplePhotoCard(photo: photo, height: 176, showsTitleBadge: false)
        }
      }

      if let number = record.questionNumber, let prompt = record.questionPrompt {
        VStack(alignment: .leading, spacing: Tokens.spacingXs) {
          Text("#\(number) 오늘의 질문")
            .font(CoupleFont.font(.gaeguBold, size: Tokens.fontSizeSubhead))
            .foregroundStyle(Tokens.colorTextBrand)
          Text(prompt)
            .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeSubtitle))
            .foregroundStyle(Tokens.colorTextPrimary)
        }
        .padding(Tokens.spacingCompact)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Tokens.radiusMd).fill(Tokens.colorBgPage))
      }

      if let duration = record.voiceDuration {
        HStack(spacing: Tokens.spacingSm) {
          Image(systemName: "waveform")
            .foregroundStyle(Tokens.colorBorderBrand)
          Text("음성 메시지 (\(duration))")
            .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeSubhead))
            .foregroundStyle(Tokens.colorTextPrimary)
        }
        .padding(Tokens.spacingCompact)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Tokens.radiusMd).fill(Tokens.colorSkyAlpha25))
      }

      if !record.emotionTags.isEmpty {
        HStack(spacing: Tokens.spacingSm) {
          ForEach(record.emotionTags, id: \.self) { tag in
            Text("#\(tag)")
              .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeCaption))
              .foregroundStyle(Tokens.colorTextBrand)
              .padding(.horizontal, Tokens.spacingCompact)
              .padding(.vertical, Tokens.spacingXs)
              .background(Capsule().fill(Tokens.colorSkyAlpha25))
          }
        }
      }

      Button(action: onOpenTodayQuestion) {
        Text(hasAnsweredTodayQuestion ? "오늘의 질문 답변 보러 가기" : "오늘의 질문도 답하러 가기")
          .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeBody))
          .foregroundStyle(Tokens.colorTextInverse)
          .frame(maxWidth: .infinity)
          .padding(.vertical, Tokens.spacingMd)
          .background(RoundedRectangle(cornerRadius: Tokens.radiusMd).fill(Tokens.colorBgInverse))
      }
      .buttonStyle(.plain)
      .padding(.top, Tokens.spacingSm)
    }
    .padding(.top, Tokens.spacingCompact)
    .padding(.horizontal, Tokens.spacingMl)
    .padding(.bottom, Tokens.spacingXxl)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(sheetBackground)
  }
}

/// 오늘의 질문 입력(`209:984`) & 수지 답변 공개(`244:1670`) 전체 화면.
struct UTTodayQuestionSheet: View {
  let question: TodayQuestion
  let partnerName: String
  let mode: UTQuestionSheetMode
  let myAnswer: String?
  let partnerAnswer: String
  let selectedReactions: Set<UTQuestionReaction>
  let comments: [String]
  let attachedPhotos: [Data]
  let onSubmitAnswer: (String, Data?) -> Void
  let onToggleReaction: (UTQuestionReaction) -> Void
  let onSendComment: (String) -> Void
  let onClose: () -> Void

  @State private var draftAnswer: String = ""
  @State private var draftPhoto: Data?
  @State private var loadingPhoto = false
  @State private var confirmClose = false
  @State private var commentDraft: String = ""

  private let maxAnswerLength = 100

  private var trimmedDraft: String {
    draftAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private var trimmedComment: String {
    commentDraft.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  var body: some View {
    VStack(spacing: 0) {
      navigationBar(title: "오늘의 질문") {
        if (mode == .compose && (!draftAnswer.isEmpty || draftPhoto != nil))
          || !commentDraft.isEmpty
        {
          confirmClose = true
        } else {
          onClose()
        }
      }

      ScrollView(.vertical, showsIndicators: false) {
        VStack(alignment: .leading, spacing: Tokens.spacingMd) {
          questionHeaderCard
            .padding(.top, Tokens.spacingXxl)

          switch mode {
          case .compose:
            composeContent
          case .reveal:
            revealContent
          }
        }
        .padding(.horizontal, Tokens.spacingCompact)
        .padding(.bottom, Tokens.spacingLg)
      }
      .scrollDismissesKeyboard(.interactively)

      bottomActionBar
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Tokens.colorBgPage.ignoresSafeArea())
    .confirmationDialog("작성한 내용을 지울까요?", isPresented: $confirmClose, titleVisibility: .visible) {
      Button("지우고 나가기", role: .destructive, action: onClose)
      Button("계속 작성하기", role: .cancel) {}
    }
  }

  // MARK: - 상단 파란 손그림 질문 카드

  private var questionHeaderCard: some View {
    let cardShape = WobblyRoundedRectangle(
      cornerRadius: Tokens.radiusXl,
      amplitude: 1.0,
      wavelength: 6.5,
      seed: 3.1
    )

    return VStack(alignment: .leading, spacing: Tokens.spacingSm) {
      Text("#\(question.number) · \(UTSampleData.todayQuestionDateLabel)")
        .font(CoupleFont.font(.gaeguBold, size: Tokens.fontSizeSubhead))
        .foregroundStyle(Tokens.colorTextBrand)

      Text(question.content)
        .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeSubtitle))
        .foregroundStyle(Tokens.colorTextPrimary)
        .lineSpacing(5)
        .fixedSize(horizontal: false, vertical: true)
    }
    .padding(.horizontal, Tokens.spacingMl)
    .padding(.vertical, Tokens.spacingMd)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      cardShape
        .fill(Tokens.colorBgSurface)
        .shadow(color: Tokens.colorBlackAlpha10, radius: 10, x: 0, y: 4)
    )
    .overlay(cardShape.stroke(Tokens.colorBorderBrand, lineWidth: 2))
    .overlay(alignment: .topTrailing) {
      CharacterAvatarView(
        assetKey: "character_partner",
        size: 62,
        isPrimary: true
      )
      .offset(x: -6, y: -34)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
    }
  }

  // MARK: - 입력 모드 (209:984)

  private var composeContent: some View {
    VStack(alignment: .leading, spacing: Tokens.spacingMd) {
      // 파란 자물쇠 배너
      HStack(spacing: Tokens.spacingSm) {
        Image(systemName: "lock.fill")
          .font(.system(size: Tokens.fontSizeSubhead, weight: .semibold))
          .foregroundStyle(Tokens.colorBorderBrand)
        Text("\(partnerName)가 먼저 답했어! 내 답을 남기면 바로 볼 수 있어요")
          .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeLabel))
          .foregroundStyle(Tokens.colorTextPrimary)
          .fixedSize(horizontal: false, vertical: true)
      }
      .padding(.horizontal, Tokens.spacingMd)
      .padding(.vertical, Tokens.spacingCompact)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(
        RoundedRectangle(cornerRadius: Tokens.radiusMd)
          .fill(Tokens.colorBgSurface)
      )

      // 흰 입력 카드
      VStack(alignment: .leading, spacing: Tokens.spacingCompact) {
        TextField(
          "솔직하게 적어주세요! 남기는 순간 둘 다 공개돼요.",
          text: $draftAnswer,
          axis: .vertical
        )
        .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeBody))
        .foregroundStyle(Tokens.colorTextPrimary)
        .lineLimit(5...8)
        .accessibilityIdentifier("question.answer")
        .frame(minHeight: 132, alignment: .topLeading)
        .onChange(of: draftAnswer) { _, newValue in
          if newValue.count > maxAnswerLength {
            draftAnswer = String(newValue.prefix(maxAnswerLength))
          }
        }

        if let draftPhoto {
          ZStack(alignment: .topTrailing) {
            Color.clear
              .frame(width: 92, height: 92)
              .overlay {
                RecordPhoto(data: draftPhoto)
              }
              .clipped()
              .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusSm))

            Button {
              withAnimation(.easeInOut(duration: 0.16)) {
                self.draftPhoto = nil
              }
            } label: {
              Image(systemName: "xmark")
                .font(.system(size: 10, weight: .bold))  // tokens-ignore: Figma 시안 고유 수치
                .foregroundStyle(Tokens.colorIconInverse)
                .frame(width: 20, height: 20)
                .background(Circle().fill(Tokens.colorBgInverse))
            }
            .buttonStyle(.plain)
            .padding(Tokens.spacingXs)
            .accessibilityLabel("첨부 사진 제거")
          }
        }

        Divider()
          .overlay(Tokens.colorBgMuted)

        HStack(spacing: Tokens.spacingSm) {
          RecordPhotosButton(limit: 1, loading: $loadingPhoto, append: { draftPhoto = $0.first }) {
            Label(draftPhoto == nil ? "사진" : "사진 변경", systemImage: "photo")
              .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeLabel))
              .padding(Tokens.spacingCompact)
              .background(Tokens.colorBgPage, in: Capsule())
          }
          .buttonStyle(.plain)

          Spacer()

          Text("\(draftAnswer.count)/\(maxAnswerLength)")
            .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeCaption))
            .foregroundStyle(Tokens.colorTextSecondary)
            .monospacedDigit()
        }
      }
      .padding(Tokens.spacingMd)
      .background(
        RoundedRectangle(cornerRadius: Tokens.radiusLg)
          .fill(Tokens.colorBgSurface)
      )
    }
  }

  // MARK: - 공개 모드 (244:1670)

  private var revealContent: some View {
    VStack(alignment: .leading, spacing: Tokens.spacingMd) {
      // 파란 말풍선 배너
      HStack(spacing: Tokens.spacingSm) {
        Image(systemName: "bubble.left.and.bubble.right.fill")
          .font(.system(size: Tokens.fontSizeSubhead, weight: .semibold))
          .foregroundStyle(Tokens.colorBorderBrand)
        Text("둘 다 답했어요! 기록 탭에 오늘 일기로 저장됐어요")
          .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeLabel))
          .foregroundStyle(Tokens.colorTextPrimary)
          .fixedSize(horizontal: false, vertical: true)
      }
      .padding(.horizontal, Tokens.spacingMd)
      .padding(.vertical, Tokens.spacingCompact)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(
        RoundedRectangle(cornerRadius: Tokens.radiusMd)
          .fill(Tokens.colorBgSurface)
      )

      // 짱구 (나) · 방금 카드
      revealAnswerCard(
        dotColor: Tokens.colorBgInverse,
        authorTitle: "짱구 (나)",
        timeLabel: "방금",
        content: myAnswer ?? "",
        photos: attachedPhotos,
        photoAssetName: nil,
        comments: []
      )

      // 수지 · 30분 전 카드
      revealAnswerCard(
        dotColor: Tokens.colorBorderBrand,
        authorTitle: partnerName,
        timeLabel: "30분 전",
        content: partnerAnswer,
        photoAssetName: "ut_sheep",
        comments: comments
      )

      // 하단 감정 반응 칩 5개
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: Tokens.spacingSm) {
          ForEach(UTQuestionReaction.allCases) { reaction in
            let isSelected = selectedReactions.contains(reaction)
            Button {
              withAnimation(.easeInOut(duration: 0.16)) {
                onToggleReaction(reaction)
              }
            } label: {
              Text(reaction.displayTitle)
                .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeSubhead))
                .foregroundStyle(isSelected ? Tokens.colorTextInverse : Tokens.colorTextPrimary)
                .padding(.horizontal, Tokens.spacingCompact)
                .padding(.vertical, Tokens.spacingSm)
                .background(
                  Capsule().fill(isSelected ? Tokens.colorBgInverse : Tokens.colorBgSurface)
                )
                .overlay(
                  Capsule().stroke(
                    isSelected ? Tokens.colorBgInverse : Tokens.colorBgMuted,
                    lineWidth: 1
                  )
                )
            }
            .buttonStyle(.plain)
          }
        }
      }
    }
  }

  private func revealAnswerCard(
    dotColor: Color,
    authorTitle: String,
    timeLabel: String,
    content: String,
    photos: [Data] = [],
    photoAssetName: String?,
    comments: [String]
  ) -> some View {
    VStack(alignment: .leading, spacing: Tokens.spacingCompact) {
      HStack(spacing: Tokens.spacingSm) {
        Circle()
          .fill(dotColor)
          .frame(width: 10, height: 10)
        Text(authorTitle)
          .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeSubhead))
          .foregroundStyle(Tokens.colorTextPrimary)
        Text("· \(timeLabel)")
          .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeCaption))
          .foregroundStyle(Tokens.colorTextSecondary)
      }

      Text(content)
        .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeBody))
        .foregroundStyle(Tokens.colorTextPrimary)
        .lineSpacing(4)
        .fixedSize(horizontal: false, vertical: true)

      if !photos.isEmpty {
        RecordPhotoStrip(photos: photos)
      } else if let photoAssetName {
        Color.clear
          .frame(maxWidth: .infinity)
          .frame(height: 140)
          .overlay {
            Image(photoAssetName)
              .resizable()
              .scaledToFill()
          }
          .clipped()
          .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusMd))

      }

      if !comments.isEmpty {
        VStack(alignment: .leading, spacing: Tokens.spacingXs) {
          Divider()
            .overlay(Tokens.colorBgMuted)
            .padding(.vertical, Tokens.spacingXs)

          ForEach(Array(comments.enumerated()), id: \.offset) { _, comment in
            HStack(alignment: .top, spacing: Tokens.spacingSm) {
              Text("짱구")
                .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeCaption))
                .foregroundStyle(Tokens.colorTextTitle)
              Text(comment)
                .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeSubhead))
                .foregroundStyle(Tokens.colorTextPrimary)
                .fixedSize(horizontal: false, vertical: true)
            }
          }
        }
      }
    }
    .padding(Tokens.spacingMd)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      RoundedRectangle(cornerRadius: Tokens.radiusLg)
        .fill(Tokens.colorBgSurface)
    )
  }

  // MARK: - 하단 액션 영역

  @ViewBuilder
  private var bottomActionBar: some View {
    switch mode {
    case .compose:
      Button {
        guard !trimmedDraft.isEmpty else { return }
        onSubmitAnswer(trimmedDraft, draftPhoto)
      } label: {
        Text("답변 남기기")
          .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeBody))
          .foregroundStyle(Tokens.colorTextInverse)
          .frame(maxWidth: .infinity)
          .padding(.vertical, Tokens.spacingMd)
          .background(
            Capsule().fill(
              trimmedDraft.isEmpty || loadingPhoto ? Tokens.colorBgDisabled : Tokens.colorBgInverse)
          )
      }
      .buttonStyle(.plain)
      .disabled(trimmedDraft.isEmpty || loadingPhoto)
      .padding(.horizontal, Tokens.spacingCompact)
      .padding(.vertical, Tokens.spacingSm)

    case .reveal:
      HStack(spacing: Tokens.spacingSm) {
        TextField("\(partnerName) 답변에 한마디 남기기...", text: $commentDraft)
          .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeSubhead))
          .foregroundStyle(Tokens.colorTextPrimary)
          .padding(.horizontal, Tokens.spacingMd)
          .padding(.vertical, Tokens.spacingCompact)
          .background(
            Capsule().fill(Tokens.colorBgSurface)
          )
          .overlay(
            Capsule().stroke(Tokens.colorBgMuted, lineWidth: 1)
          )

        Button {
          guard !trimmedComment.isEmpty else { return }
          onSendComment(trimmedComment)
          commentDraft = ""
        } label: {
          Image(systemName: "arrow.up")
            .font(.system(size: Tokens.fontSizeBody, weight: .bold))
            .foregroundStyle(Tokens.colorIconInverse)
            .frame(width: 40, height: 40)
            .background(
              Circle().fill(
                trimmedComment.isEmpty ? Tokens.colorBgDisabled : Tokens.colorBgInverse
              )
            )
        }
        .buttonStyle(.plain)
        .disabled(trimmedComment.isEmpty)
        .accessibilityLabel("한마디 전송")
      }
      .padding(.horizontal, Tokens.spacingMl)
      .padding(.top, Tokens.spacingSm)
      .padding(.bottom, Tokens.spacingLg)
    }
  }
}

/// 사진과 텍스트는 동일한 초안을 사용한다. 마지막 사진을 지워도 글을 보존한다.
struct UTPhotoComposeSheet: View {
  let mode: HomeRecordAction
  let todayQuestionPrompt: String
  let canAnswer: Bool
  let onSubmit: ([Data], String, Bool) -> Void
  let onClose: () -> Void

  @State private var photos: [Data] = []
  @State private var loading = false
  @State private var caption = ""
  @State private var postAsAnswer = false
  @State private var confirmClose = false
  @FocusState private var editing: Bool
  @State private var selectedMode: HomeRecordAction?

  private var isTextMode: Bool {
    photos.isEmpty && (selectedMode ?? mode) == .text
  }

  private var modeTabs: some View {
    HStack(spacing: 0) {
      ForEach(HomeRecordAction.allCases, id: \.rawValue) { action in
        let selected = action == (selectedMode ?? mode)
        let available = action == .photo || action == .text
        Button {
          selectedMode = action
          editing = action == .text
        } label: {
          Text(action.title)
            .font(
              CoupleFont.font(
                selected ? .pretendardSemiBold : .pretendardRegular, size: Tokens.fontSizeBody)
            )
            .foregroundStyle(selected ? Tokens.colorTextPrimary : Tokens.colorTextSecondary)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) {
              if selected {
                Capsule().fill(Tokens.colorTextPrimary).frame(width: 32, height: 4)
              }
            }
        }
        .buttonStyle(.plain)
        .disabled(!available || loading)
        .opacity(available ? 1 : 0.5)
        .accessibilityAddTraits(selected ? .isSelected : [])
      }
    }
  }

  private var captionInput: some View {
    TextField(
      photos.isEmpty ? "오늘 있었던 일을 자유롭게 적어보세요." : "한 줄 남기기 (선택)", text: $caption,
      axis: .vertical
    )
    .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeBody))
    .foregroundStyle(Tokens.colorTextPrimary)
    .focused($editing)
    .lineLimit(isTextMode ? 8...14 : 2...6)
    .padding(Tokens.spacingMd)
    .background(Tokens.colorBgSurface, in: RoundedRectangle(cornerRadius: Tokens.radiusLg))
    .accessibilityIdentifier("record.caption")
  }

  @ViewBuilder
  private var albumButton: some View {
    if photos.count < 4 {
      RecordPhotosButton(limit: 4 - photos.count, loading: $loading, append: { photos += $0 }) {
        Label(
          photos.isEmpty ? "앨범에서 고르기" : "더 추가 (\(photos.count)/4)",
          systemImage: "photo.on.rectangle"
        )
        .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeBody))
        .foregroundStyle(Tokens.colorTextPrimary)
        .frame(maxWidth: .infinity, minHeight: photos.isEmpty && !isTextMode ? 136 : 48)
        .background(
          Tokens.colorBgSurface, in: RoundedRectangle(cornerRadius: Tokens.radiusLg))
      }
      .buttonStyle(.plain)
    }
  }

  private var canSubmit: Bool {
    !loading
      && (!photos.isEmpty || !caption.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
  }

  var body: some View {
    VStack(spacing: 0) {
      navigationBar(title: photos.isEmpty ? "자유롭게 남기기" : "지금 이 순간") {
        if photos.isEmpty && caption.isEmpty { onClose() } else { confirmClose = true }
      }
      if photos.isEmpty { modeTabs }
      ScrollView {
        VStack(alignment: .leading, spacing: Tokens.spacingMd) {
          if !photos.isEmpty {
            RecordPhotoStrip(photos: photos) { index in
              photos.remove(at: index)
              if photos.isEmpty { postAsAnswer = false }
            }
          }
          if isTextMode { captionInput }
          albumButton
          if !isTextMode { captionInput }

          if canAnswer && !photos.isEmpty {
            Toggle(isOn: $postAsAnswer) {
              VStack(alignment: .leading, spacing: Tokens.spacingXs) {
                Text("오늘의 질문 답변으로 올리기")
                  .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeBody))
                Text(todayQuestionPrompt)
                  .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeSubhead))
                  .foregroundStyle(Tokens.colorTextSecondary)
              }
            }
            .tint(Tokens.colorBorderBrand)
            .padding(Tokens.spacingMd)
            .background(Tokens.colorBgSurface, in: RoundedRectangle(cornerRadius: Tokens.radiusLg))
          }
        }
        .padding(Tokens.spacingMd)
      }
      .scrollDismissesKeyboard(.interactively)

      Button {
        guard canSubmit else { return }
        editing = false
        onSubmit(photos, caption, postAsAnswer)
      } label: {
        Text(postAsAnswer ? "답변 남기기" : "올리기")
          .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeBody))
          .foregroundStyle(Tokens.colorTextInverse)
          .frame(maxWidth: .infinity, minHeight: 56)
          .background(canSubmit ? Tokens.colorBgInverse : Tokens.colorBgDisabled, in: Capsule())
      }
      .buttonStyle(.plain)
      .disabled(!canSubmit)
      .padding(.horizontal, Tokens.spacingMl)
      .padding(.vertical, Tokens.spacingSm)
    }
    .background(Tokens.colorBgPage.ignoresSafeArea())
    .onAppear { editing = isTextMode }
    .confirmationDialog("작성한 내용을 지울까요?", isPresented: $confirmClose, titleVisibility: .visible) {
      Button("지우고 나가기", role: .destructive, action: onClose)
      Button("계속 작성하기", role: .cancel) {}
    }
  }
}

/// 홈 상단 설정 아이콘 탭 시 표시되는 UT 진행자용 메뉴 시트.
struct UTSettingsSheet: View {
  let currentVariant: HomeVariant
  let recordFilter: UTRecordCountFilter
  let onSelectFilter: (UTRecordCountFilter) -> Void
  let onReplayOnboarding: () -> Void
  let measurement: UTMeasurement?
  let onMeasure: () -> Void
  @State private var exporting = false
  @State private var exportError = false
  let onReset: () -> Void
  let onCompare: () -> Void
  @State private var confirmingReset = false
  let onSelectVariant: (HomeVariant) -> Void
  let onClose: () -> Void

  var body: some View {
    ViewThatFits(in: .vertical) {
      settings
      ScrollView { settings }
    }
    .background(sheetBackground)
    .fileExporter(
      isPresented: $exporting, document: measurement.map { UTExport(result: $0.result) },
      contentType: .json,
      defaultFilename: "kongdak-\(measurement?.result.id.uuidString.prefix(8) ?? "UT")"
    ) { result in
      if case .failure = result { exportError = true }
    }
    .alert("결과를 저장하지 못했어요.", isPresented: $exportError) { Button("확인") {} }
  }

  private var settings: some View {
    VStack(alignment: .leading, spacing: Tokens.spacingMd) {
      sheetHandle

      HStack {
        Text("UT 진행 설정")
          .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeHeading))
          .foregroundStyle(Tokens.colorTextPrimary)
        Spacer()
        Button(action: onClose) {
          CoupleTemplateIcon(assetName: "ic_close", fallbackSystemName: "xmark")
            .foregroundStyle(Tokens.colorIconSecondary)
            .frame(width: 18, height: 18)
            .padding(Tokens.spacingSm)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("닫기")
      }

      Button(action: onReplayOnboarding) {
        HStack {
          Image(systemName: "sparkles")
            .foregroundStyle(Tokens.colorBrandDefault)
          Text("온보딩 다시 보기")
            .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeBody))
            .foregroundStyle(Tokens.colorTextPrimary)
          Spacer()
          Image(systemName: "chevron.right")
            .font(.system(size: Tokens.fontSizeLabel, weight: .semibold))
            .foregroundStyle(Tokens.colorIconSecondary)
        }
        .padding(Tokens.spacingMd)
        .background(RoundedRectangle(cornerRadius: Tokens.radiusMd).fill(Tokens.colorBgPage))
      }
      .buttonStyle(.plain)

      VStack(alignment: .leading, spacing: Tokens.spacingSm) {
        Text("홈 시안 전환")
          .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeCaption))
          .foregroundStyle(Tokens.colorTextSecondary)

        HStack(spacing: Tokens.spacingSm) {
          ForEach(HomeVariant.allCases, id: \.self) { variant in
            let isSelected = variant == currentVariant
            Button {
              onSelectVariant(variant)
            } label: {
              Text(variant == .variantA ? "시안 A (캐릭터)" : "시안 B (기록)")
                .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeSubhead))
                .foregroundStyle(isSelected ? Tokens.colorTextInverse : Tokens.colorTextPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Tokens.spacingCompact)
                .background(
                  RoundedRectangle(cornerRadius: Tokens.radiusMd)
                    .fill(isSelected ? Tokens.colorBgInverse : Tokens.colorBgPage)
                )
            }
            .buttonStyle(.plain)
          }
        }
      }
      Text("홈에서 세 손가락으로 꾹 누르면 시안이 바뀌어요.")
        .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeSubhead))
        .foregroundStyle(Tokens.colorTextSecondary)

      if let measurement {
        Text(
          measurement.result.order == nil
            ? "두 시안을 모두 보면 홈 터치 측정이 시작돼요." : "측정 중 · 홈 터치 \(measurement.result.taps.count)회")
        Button("UT 결과 저장 (.json)") { exporting = true }
      } else {
        Button("동의 확인 후 UT 측정 시작", action: onMeasure)
        Text("설문부터 다시 시작해요. 홈 터치 위치와 수행 여부만 측정해요. 종료·초기화 전에 결과를 저장하세요.")
          .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeSubhead))
          .foregroundStyle(Tokens.colorTextSecondary)
      }

      Button("A/B 모두 10초씩 보기", action: onCompare)
        .disabled(measurement?.result.order != nil)
        .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeBody))
        .frame(maxWidth: .infinity, minHeight: 44)
        .background(Tokens.colorBgPage, in: Capsule())

      Text("시안 B 기록 수")
        .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeCaption))
        .foregroundStyle(Tokens.colorTextSecondary)
      Picker("시안 B 기록 수", selection: Binding(get: { recordFilter }, set: onSelectFilter)) {
        ForEach(UTRecordCountFilter.allCases) { filter in
          Text(filter.title).tag(filter)
        }
      }
      .pickerStyle(.segmented)

      Button("다음 참가자용으로 초기화", role: .destructive) { confirmingReset = true }
        .confirmationDialog(
          "이 기기의 설문 결과, 답변, 기록과 첨부 사진 사본을 지울까요?", isPresented: $confirmingReset,
          titleVisibility: .visible
        ) {
          Button("초기화", role: .destructive, action: onReset)
          Button("취소", role: .cancel) {}
        }
    }
    .padding(.top, Tokens.spacingCompact)
    .padding(.horizontal, Tokens.spacingMl)
    .padding(.bottom, Tokens.spacingXxl)
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

@MainActor
private func navigationBar(title: String, onBack: @escaping () -> Void) -> some View {
  ZStack {
    HStack {
      Button(action: onBack) {
        Image(systemName: "chevron.left")
          .font(.system(size: Tokens.fontSizeSubtitle, weight: .semibold))
          .foregroundStyle(Tokens.colorIconPrimary)
          .frame(width: 44, height: 44, alignment: .leading)
          .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityLabel("뒤로가기")
      Spacer()
    }

    Text(title)
      .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeBody))
      .foregroundStyle(Tokens.colorTextPrimary)
  }
  .padding(.horizontal, Tokens.spacingMl)
  .padding(.top, Tokens.spacingCompact)
  .padding(.bottom, Tokens.spacingSm)
}

@MainActor
private var sheetHandle: some View {
  HStack {
    Spacer()
    Capsule()
      .fill(Tokens.colorBgMuted)
      .frame(width: 36, height: 4)
      .accessibilityHidden(true)
    Spacer()
  }
}

@MainActor
private var sheetBackground: some View {
  UnevenRoundedRectangle(
    topLeadingRadius: Tokens.radiusXxl,
    topTrailingRadius: Tokens.radiusXxl
  )
  .fill(Tokens.colorBgSurface)
}

private struct UTExport: FileDocument {
  static let readableContentTypes: [UTType] = [.json]
  let result: UTResult
  init(result: UTResult) { self.result = result }
  init(configuration: ReadConfiguration) throws {
    throw CocoaError(.fileReadUnsupportedScheme)
  }
  func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
    FileWrapper(regularFileWithContents: try JSONEncoder().encode(result))
  }
}
