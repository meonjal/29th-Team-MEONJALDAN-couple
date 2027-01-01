import DesignSystem
import SwiftUI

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
        VStack(alignment: .leading, spacing: Tokens.spacingXxs) {
          Text(record.isMine ? "내가 남긴 기록" : "\(record.authorName)의 기록")
            .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeHeading))
            .foregroundStyle(Tokens.colorTextPrimary)
          HStack(spacing: Tokens.spacingXs) {
            if let location = record.locationLabel {
              Text(location)
              Text("·")
            }
            Text(record.timeLabel)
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

      if record.photos.count > 1 {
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
        UTSamplePhotoCard(photo: photo, height: 196, showsTitleBadge: false)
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

      if !record.bodyText.isEmpty {
        Text(record.bodyText)
          .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeBody))
          .foregroundStyle(Tokens.colorTextPrimary)
          .lineSpacing(4)
          .fixedSize(horizontal: false, vertical: true)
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
  let onSubmitAnswer: (String, Bool) -> Void
  let onToggleReaction: (UTQuestionReaction) -> Void
  let onSendComment: (String) -> Void
  let onClose: () -> Void

  @State private var draftAnswer: String = ""
  @State private var isPhotoAttached: Bool = false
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
      navigationBar(title: "오늘의 질문", onBack: onClose)

      ScrollView(.vertical, showsIndicators: false) {
        VStack(alignment: .leading, spacing: Tokens.spacingMd) {
          questionHeaderCard
            .padding(.top, Tokens.spacingLg)

          switch mode {
          case .compose:
            composeContent
          case .reveal:
            revealContent
          }
        }
        .padding(.horizontal, Tokens.spacingMl)
        .padding(.bottom, Tokens.spacingLg)
      }

      bottomActionBar
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Tokens.colorBgPage.ignoresSafeArea())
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
        .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeTitle))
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
        assetKey: "character_me",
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
        .frame(minHeight: 132, alignment: .topLeading)
        .onChange(of: draftAnswer) { _, newValue in
          if newValue.count > maxAnswerLength {
            draftAnswer = String(newValue.prefix(maxAnswerLength))
          }
        }

        if isPhotoAttached {
          ZStack(alignment: .topTrailing) {
            Color.clear
              .frame(width: 92, height: 92)
              .overlay {
                Image("ut_date")
                  .resizable()
                  .scaledToFill()
              }
              .clipped()
              .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusSm))

            Button {
              withAnimation(.easeInOut(duration: 0.16)) {
                isPhotoAttached = false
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
          mediaChip(
            title: "사진",
            iconName: "photo",
            isActive: isPhotoAttached
          ) {
            withAnimation(.easeInOut(duration: 0.16)) {
              isPhotoAttached.toggle()
            }
          }

          mediaChip(
            title: "영상",
            iconName: "video",
            isActive: false
          ) {}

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

  private func mediaChip(
    title: String,
    iconName: String,
    isActive: Bool,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      HStack(spacing: Tokens.spacingXs) {
        Image(systemName: iconName)
          .font(.system(size: Tokens.fontSizeCaption, weight: .semibold))
        Text(title)
          .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeCaption))
      }
      .foregroundStyle(isActive ? Tokens.colorTextBrand : Tokens.colorTextSecondary)
      .padding(.horizontal, Tokens.spacingCompact)
      .padding(.vertical, Tokens.spacingXs + Tokens.spacingXxs)
      .background(
        Capsule().fill(isActive ? Tokens.colorSkyAlpha25 : Tokens.colorBgSubtle)
      )
      .overlay(
        Capsule().stroke(
          isActive ? Tokens.colorBorderBrand : Tokens.colorBgMuted,
          lineWidth: 1
        )
      )
    }
    .buttonStyle(.plain)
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
        photoAssetName: "ut_date",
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
    photoAssetName: String,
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
        onSubmitAnswer(trimmedDraft, isPhotoAttached)
      } label: {
        Text("답변 남기기")
          .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeBody))
          .foregroundStyle(Tokens.colorTextInverse)
          .frame(maxWidth: .infinity)
          .padding(.vertical, Tokens.spacingMd)
          .background(
            RoundedRectangle(cornerRadius: Tokens.radiusMd)
              .fill(trimmedDraft.isEmpty ? Tokens.colorBgDisabled : Tokens.colorBgInverse)
          )
      }
      .buttonStyle(.plain)
      .disabled(trimmedDraft.isEmpty)
      .padding(.horizontal, Tokens.spacingMl)
      .padding(.top, Tokens.spacingSm)
      .padding(.bottom, Tokens.spacingLg)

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

private struct UTPhotoDraftItem: Identifiable, Equatable {
  let id: UUID
  let photo: UTSamplePhoto

  init(id: UUID = UUID(), photo: UTSamplePhoto) {
    self.id = id
    self.photo = photo
  }
}

/// 사진 남기기 (`235:4509` "지금 이 순간") 전체 화면.
struct UTPhotoComposeSheet: View {
  let todayQuestionPrompt: String
  let onSubmit: ([UTSamplePhoto], String, Bool) -> Void
  let onClose: () -> Void

  @State private var selectedPhotos: [UTPhotoDraftItem] = [UTPhotoDraftItem(photo: .date)]
  @State private var addCursor: Int = 1
  @State private var caption: String = ""
  @State private var postAsTodayQuestionAnswer: Bool = false

  private let maxPhotoCount = 4

  var body: some View {
    VStack(spacing: 0) {
      navigationBar(title: "지금 이 순간", onBack: onClose)

      ScrollView(.vertical, showsIndicators: false) {
        VStack(alignment: .leading, spacing: Tokens.spacingMd) {
          // 가로 스크롤 큰 사진 카드들
          ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Tokens.spacingCompact) {
              ForEach(selectedPhotos) { item in
                ZStack(alignment: .topTrailing) {
                  Color.clear
                    .frame(width: 224, height: 264)
                    .overlay {
                      Image(item.photo.assetName)
                        .resizable()
                        .scaledToFill()
                    }
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusLg))

                  Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                      selectedPhotos.removeAll { $0.id == item.id }
                    }
                  } label: {
                    Image(systemName: "xmark")
                      .font(.system(size: Tokens.fontSizeCaption, weight: .bold))
                      .foregroundStyle(Tokens.colorIconInverse)
                      .frame(width: 28, height: 28)
                      .background(Circle().fill(Tokens.colorBgInverse))
                  }
                  .buttonStyle(.plain)
                  .padding(Tokens.spacingCompact)
                  .accessibilityLabel("사진 삭제")
                }
              }
            }
            .padding(.horizontal, Tokens.spacingMl)
          }

          // "+ 더 추가 (N/4)" 칩
          Button {
            guard selectedPhotos.count < maxPhotoCount else { return }
            let sequence = UTSamplePhoto.addSequence
            let nextPhoto = sequence[addCursor % sequence.count]
            addCursor += 1
            withAnimation(.easeInOut(duration: 0.18)) {
              selectedPhotos.append(UTPhotoDraftItem(photo: nextPhoto))
            }
          } label: {
            Text("+ 더 추가 (\(selectedPhotos.count)/\(maxPhotoCount))")
              .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeSubhead))
              .foregroundStyle(
                selectedPhotos.count >= maxPhotoCount
                  ? Tokens.colorTextSecondary
                  : Tokens.colorTextPrimary
              )
              .padding(.horizontal, Tokens.spacingMd)
              .padding(.vertical, Tokens.spacingSm)
              .background(Capsule().fill(Tokens.colorBgSurface))
              .overlay(Capsule().stroke(Tokens.colorBgMuted, lineWidth: 1))
          }
          .buttonStyle(.plain)
          .disabled(selectedPhotos.count >= maxPhotoCount)
          .padding(.horizontal, Tokens.spacingMl)

          // 흰 입력창 ("한 줄 남기기 (선택)")
          TextField("한 줄 남기기 (선택)", text: $caption, axis: .vertical)
            .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeBody))
            .foregroundStyle(Tokens.colorTextPrimary)
            .lineLimit(2...4)
            .padding(Tokens.spacingMd)
            .background(
              RoundedRectangle(cornerRadius: Tokens.radiusLg)
                .fill(Tokens.colorBgSurface)
            )
            .padding(.horizontal, Tokens.spacingMl)

          // 오늘의 질문 답변으로 올리기 토글 카드
          HStack(spacing: Tokens.spacingCompact) {
            VStack(alignment: .leading, spacing: Tokens.spacingXs) {
              Text("오늘의 질문 답변으로 올리기")
                .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeSubhead))
                .foregroundStyle(Tokens.colorTextPrimary)
              Text("Q. \(todayQuestionPrompt)")
                .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeCaption))
                .foregroundStyle(Tokens.colorTextSecondary)
                .lineLimit(2)
            }

            Spacer(minLength: Tokens.spacingSm)

            Toggle("", isOn: $postAsTodayQuestionAnswer)
              .labelsHidden()
              .tint(Tokens.colorBorderBrand)
          }
          .padding(Tokens.spacingMd)
          .background(
            RoundedRectangle(cornerRadius: Tokens.radiusLg)
              .fill(Tokens.colorBgSurface)
          )
          .padding(.horizontal, Tokens.spacingMl)
        }
        .padding(.top, Tokens.spacingSm)
        .padding(.bottom, Tokens.spacingLg)
      }

      // 하단 풀와이드 검정 버튼
      Button {
        guard !selectedPhotos.isEmpty else { return }
        onSubmit(selectedPhotos.map(\.photo), caption, postAsTodayQuestionAnswer)
      } label: {
        Text(postAsTodayQuestionAnswer ? "답변 남기기" : "남기기")
          .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeBody))
          .foregroundStyle(Tokens.colorTextInverse)
          .frame(maxWidth: .infinity)
          .padding(.vertical, Tokens.spacingMd)
          .background(
            RoundedRectangle(cornerRadius: Tokens.radiusMd)
              .fill(selectedPhotos.isEmpty ? Tokens.colorBgDisabled : Tokens.colorBgInverse)
          )
      }
      .buttonStyle(.plain)
      .disabled(selectedPhotos.isEmpty)
      .padding(.horizontal, Tokens.spacingMl)
      .padding(.top, Tokens.spacingSm)
      .padding(.bottom, Tokens.spacingLg)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Tokens.colorBgPage.ignoresSafeArea())
  }
}

/// 홈 상단 설정 아이콘 탭 시 표시되는 UT 진행자용 메뉴 시트.
struct UTSettingsSheet: View {
  let currentVariant: HomeVariant
  let onReplayOnboarding: () -> Void
  let onSelectVariant: (HomeVariant) -> Void
  let onClose: () -> Void

  var body: some View {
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
    }
    .padding(.top, Tokens.spacingCompact)
    .padding(.horizontal, Tokens.spacingMl)
    .padding(.bottom, Tokens.spacingXxl)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(sheetBackground)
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
          .frame(width: 36, height: 36, alignment: .leading)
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
