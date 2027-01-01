import DesignSystem
import SwiftUI

/// 홈 시안 B — Figma `918:7846` ("책상 위 기록") 1:1 구현.
/// 상단 2열(음성 기록 알약 + 폴라로이드 사진) · 중앙 대형 오늘의 질문 카드 · 하단 2열(폴라로이드 사진 + 낙서 폴라로이드)로 구성한다.
struct UTHomeVariantBView: View {
  let summary: HomeSummary
  let selectedFilter: UTRecordCountFilter
  let records: [UTJournalRecord]
  let myAnswer: String?
  let onSelectFilter: (UTRecordCountFilter) -> Void
  let onSelectRecord: (UTJournalRecord) -> Void
  let onTapQuestion: () -> Void
  let onTapPartnerAvatar: () -> Void

  @State private var isPlayingVoice = false
  @State private var voicePlaybackTick = 0

  init(
    summary: HomeSummary,
    selectedFilter: UTRecordCountFilter,
    records: [UTJournalRecord],
    myAnswer: String? = nil,
    onSelectFilter: @escaping (UTRecordCountFilter) -> Void,
    onSelectRecord: @escaping (UTJournalRecord) -> Void,
    onTapQuestion: @escaping () -> Void = {},
    onTapPartnerAvatar: @escaping () -> Void
  ) {
    self.summary = summary
    self.selectedFilter = selectedFilter
    self.records = records
    self.myAnswer = myAnswer
    self.onSelectFilter = onSelectFilter
    self.onSelectRecord = onSelectRecord
    self.onTapQuestion = onTapQuestion
    self.onTapPartnerAvatar = onTapPartnerAvatar
  }

  private static let waveformHeights: [CGFloat] = [7, 13, 13, 18, 10, 16, 18, 16, 8, 13, 6]
  private static let defaultPartnerQuestionAnswer = UTSampleData.partnerQuestionAnswer

  var body: some View {
    ScrollView(.vertical, showsIndicators: false) {
      VStack(spacing: Tokens.spacingSm) {
        if showsTopRow {
          topRow
            .padding(.top, Tokens.spacingXs)
        }

        questionCard

        if selectedFilter == .zero {
          emptyDeskNotice
        }

        if showsBottomRow {
          bottomRow
            .padding(.top, Tokens.spacingXs)
        }

        filterChipsRow
          .padding(.top, Tokens.spacingCompact)
      }
      .padding(.horizontal, Tokens.spacingCompact)
      .padding(.top, Tokens.spacingXs)
      .padding(.bottom, Tokens.spacingMd)
    }
    .background(Tokens.colorBgPage)
    .task(id: isPlayingVoice) {
      guard isPlayingVoice else {
        voicePlaybackTick = 0
        return
      }
      while !Task.isCancelled && isPlayingVoice {
        try? await Task.sleep(for: .milliseconds(350))
        guard !Task.isCancelled && isPlayingVoice else { break }
        voicePlaybackTick = (voicePlaybackTick + 1) % (Self.waveformHeights.count + 1)
      }
    }
  }

  private var showsTopRow: Bool {
    selectedFilter != .zero
  }

  private var showsVoiceCard: Bool {
    selectedFilter == .three || selectedFilter == .all
  }

  private var showsBottomRow: Bool {
    selectedFilter == .three || selectedFilter == .all
  }

  private var showsDoodleCard: Bool {
    selectedFilter == .all
  }

  // MARK: - 상단 2열 행

  private var topRow: some View {
    // tokens-ignore: 피그마 918:7846 상단 2열 좌우 간격 10pt
    HStack(alignment: .center, spacing: 10) {
      if showsVoiceCard {
        voicePillCard
          .rotationEffect(.degrees(5))
          .zIndex(1)
      } else {
        Spacer(minLength: 0)
      }

      hillPolaroidCard
        .rotationEffect(.degrees(-4))
        .frame(maxWidth: showsVoiceCard ? .infinity : 190)

      if !showsVoiceCard {
        Spacer(minLength: 0)
      }
    }
    .padding(.horizontal, Tokens.spacingXs)
    .padding(.vertical, Tokens.spacingXs)
  }

  private var voicePillCard: some View {
    HStack(spacing: Tokens.spacingSm) {
      Button {
        withAnimation(.easeInOut(duration: 0.16)) {
          isPlayingVoice.toggle()
        }
      } label: {
        ZStack {
          Circle()
            .fill(Tokens.colorBgInverse)
            .frame(width: 32, height: 32)
          Image(systemName: isPlayingVoice ? "pause.fill" : "play.fill")
            .font(.system(size: Tokens.fontSizeCaption, weight: .bold))
            .foregroundStyle(Tokens.colorIconInverse)
            .offset(x: isPlayingVoice ? 0 : 1)
        }
      }
      .buttonStyle(.plain)
      .accessibilityLabel(isPlayingVoice ? "음성 기록 일시정지" : "음성 기록 재생")

      // tokens-ignore: 피그마 918:7846 음성 파형 막대 간격 3pt
      HStack(alignment: .center, spacing: 3) {
        ForEach(Array(Self.waveformHeights.enumerated()), id: \.offset) { index, height in
          let isHighlighted = isPlayingVoice && index < voicePlaybackTick
          Capsule()
            .fill(
              isHighlighted
                ? Tokens.colorTextPrimary
                : Tokens.colorTextPrimary.opacity(0.28)
            )
            .frame(width: 3, height: height)
        }
      }

      Text(voiceDurationText)
        .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeCaption))
        .foregroundStyle(Tokens.colorTextPrimary)
        .monospacedDigit()
        .lineLimit(1)
    }
    .padding(Tokens.spacingCompact)
    .frame(minWidth: 158)
    .background(
      RoundedRectangle(cornerRadius: Tokens.radiusXl)
        .fill(Tokens.colorBgSurface)
        .shadow(color: Tokens.colorBlackAlpha10, radius: 8, x: 0, y: 3)
    )
    .contentShape(RoundedRectangle(cornerRadius: Tokens.radiusXl))
    .onTapGesture {
      onSelectRecord(voiceRecord)
    }
    .accessibilityElement(children: .contain)
  }

  private var voiceDurationText: String {
    guard isPlayingVoice else { return "0:24" }
    let remaining = max(0, 24 - voicePlaybackTick * 2)
    return String(format: "0:%02d", remaining)
  }

  private var hillPolaroidCard: some View {
    Button {
      onSelectRecord(hillPhotoRecord)
    } label: {
      DeskPolaroidCard(caption: "여기 어딘지 맞혀봐") {
        Image("ut_hill")
          .resizable()
          .scaledToFill()
      }
    }
    .buttonStyle(.plain)
  }

  // MARK: - 가운데 대형 질문 카드

  private var questionCard: some View {
    let cardShape = WobblyRoundedRectangle(
      // tokens-ignore: 피그마 918:7846 질문 카드 모서리 25pt
      cornerRadius: 25,
      amplitude: 1.0,
      wavelength: 6.5,
      seed: 3.1
    )

    return Button(action: onTapQuestion) {
      VStack(alignment: .leading, spacing: Tokens.spacingCompact) {
        Text("요즘 나를 가장 설레게\n하는 순간은 언제야?")
          // tokens-ignore: 피그마 918:7846 질문 제목 24pt (줄높이 32pt)
          .font(CoupleFont.font(.memomentKkukkukk, size: 24))
          .lineSpacing(6)
          .foregroundStyle(Tokens.colorTextPrimary)
          .multilineTextAlignment(.leading)
          .fixedSize(horizontal: false, vertical: true)

        VStack(spacing: Tokens.spacingSm) {
          questionAnswerRow(
            dotColor: Tokens.colorBgInverse,
            authorLabel: "짱구 (나)",
            answerText: myDisplayAnswer,
            isPlaceholder: myAnswer == nil,
            thumbnail: {
              Image("ut_date")
                .resizable()
                .scaledToFill()
            }
          )

          questionAnswerRow(
            dotColor: Tokens.colorBorderBrand,
            authorLabel: summary.partnerName,
            answerText: Self.defaultPartnerQuestionAnswer,
            isPlaceholder: false,
            thumbnail: {
              Image("ut_sheep")
                .resizable()
                .scaledToFill()
            }
          )
        }
      }
      // tokens-ignore: 피그마 918:7846 질문 카드 내부 여백 15pt
      .padding(15)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(
        cardShape
          .fill(Tokens.colorBgSurface)
          .shadow(color: Tokens.colorBlackAlpha10, radius: 16, x: 0, y: 6)
      )
      .overlay(cardShape.stroke(Tokens.colorBorderBrand, lineWidth: 2.5))
    }
    .buttonStyle(.plain)
  }

  private var myDisplayAnswer: String {
    if let myAnswer, !myAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      return myAnswer
    }
    return "아직 답하지 않았어요 · 눌러서 답하기"
  }

  private func questionAnswerRow<Thumbnail: View>(
    dotColor: Color,
    authorLabel: String,
    answerText: String,
    isPlaceholder: Bool,
    @ViewBuilder thumbnail: () -> Thumbnail
  ) -> some View {
    // tokens-ignore: 피그마 918:7846 답변 박스 좌우 간격 15pt
    HStack(alignment: .center, spacing: 15) {
      VStack(alignment: .leading, spacing: Tokens.spacingXs) {
        HStack(spacing: Tokens.spacingSm) {
          Circle()
            .fill(dotColor)
            .frame(width: 16, height: 16)
          Text(authorLabel)
            .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeSubhead))
            .foregroundStyle(Tokens.colorTextTitle)
            .lineLimit(1)
        }

        Text(answerText)
          .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeBody))
          .lineSpacing(3)
          .foregroundStyle(isPlaceholder ? Tokens.colorTextSecondary : Tokens.colorTextTitle)
          .lineLimit(2)
          .truncationMode(.tail)
          .multilineTextAlignment(.leading)
          .frame(maxWidth: .infinity, alignment: .leading)
      }

      Color.clear
        .frame(width: 60, height: 60)
        .overlay {
          thumbnail()
        }
        .clipped()
        .clipShape(RoundedRectangle(cornerRadius: Tokens.radiusSm))
    }
    // tokens-ignore: 피그마 918:7846 답변 박스 여백 15pt
    .padding(15)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      // tokens-ignore: 피그마 918:7846 답변 박스 모서리 15pt
      RoundedRectangle(cornerRadius: 15)
        .fill(Tokens.colorBgSubtle)
    )
  }

  // MARK: - 하단 2열 행

  private var bottomRow: some View {
    HStack(alignment: .top, spacing: Tokens.spacingMd) {
      Button {
        onSelectRecord(sheepPhotoRecord)
      } label: {
        DeskPolaroidCard(caption: "얘 너 닮았어") {
          Image("ut_sheep")
            .resizable()
            .scaledToFill()
        }
      }
      .buttonStyle(.plain)
      .rotationEffect(.degrees(-6))
      .frame(maxWidth: showsDoodleCard ? .infinity : 190)

      if showsDoodleCard {
        Button {
          onSelectRecord(doodleRecord)
        } label: {
          DeskPolaroidCard(caption: "나중에 이런 집에서 살자") {
            HouseDoodleIllustration()
          }
        }
        .buttonStyle(.plain)
        .rotationEffect(.degrees(3))
        .frame(maxWidth: .infinity)
      } else {
        Spacer(minLength: 0)
      }
    }
    .padding(.horizontal, Tokens.spacingXs)
    .padding(.vertical, Tokens.spacingXs)
  }

  // MARK: - 0개 상태 안내

  private var emptyDeskNotice: some View {
    VStack(spacing: Tokens.spacingXs) {
      Text("아직 책상 위에 놓인 기록이 없어요")
        .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeSubtitle))
        .foregroundStyle(Tokens.colorTextPrimary)
      Text("아래 연필 버튼을 눌러 첫 기록을 남겨볼까요?")
        .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeCaption))
        .foregroundStyle(Tokens.colorTextSecondary)
    }
    .padding(.vertical, Tokens.spacingMd)
    .padding(.horizontal, Tokens.spacingMd)
    .frame(maxWidth: .infinity)
    .background(
      RoundedRectangle(cornerRadius: Tokens.radiusLg)
        .fill(Tokens.colorBgSurface.opacity(0.85))
    )
  }

  // MARK: - UT용 기록 개수 필터 (하단 컴팩트)

  private var filterChipsRow: some View {
    HStack(spacing: Tokens.spacingXs) {
      Text("UT 기록 수")
        .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeXs))
        .foregroundStyle(Tokens.colorTextSecondary)

      ForEach(UTRecordCountFilter.allCases) { filter in
        let isSelected = filter == selectedFilter
        Button {
          withAnimation(.easeInOut(duration: 0.18)) {
            onSelectFilter(filter)
          }
        } label: {
          Text(filter.title)
            .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeXs))
            .foregroundStyle(isSelected ? Tokens.colorTextInverse : Tokens.colorTextSecondary)
            .padding(.horizontal, Tokens.spacingSm)
            .padding(.vertical, Tokens.spacingXs)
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
    .frame(maxWidth: .infinity, alignment: .center)
  }

  // MARK: - 카드별 상세 기록 매핑

  private var voiceRecord: UTJournalRecord {
    records.first(where: { $0.kind == .voice })
      ?? UTJournalRecord(
        id: "ut-record-voice-1",
        authorName: summary.partnerName,
        isMine: false,
        kind: .voice,
        bodyText: "퇴근길에 잠깐 목소리 남겼어! 오늘 하루도 정말 수고 많았어",
        voiceDuration: "0:24",
        emotionTags: ["설렘"],
        timelineTime: "19:40",
        timeLabel: "어제 오후 07:40"
      )
  }

  private var hillPhotoRecord: UTJournalRecord {
    UTJournalRecord(
      id: "desk-photo-hill",
      authorName: summary.partnerName,
      isMine: false,
      kind: .photo,
      bodyText: "여기 어딘지 맞혀봐! 날씨 너무 좋아서 네 생각나며 찍었어",
      samplePhoto: .hill,
      emotionTags: ["설렘"],
      locationLabel: "초록 언덕",
      timelineTime: "14:10",
      timeLabel: "오늘 오후 02:10"
    )
  }

  private var sheepPhotoRecord: UTJournalRecord {
    UTJournalRecord(
      id: "desk-photo-sheep",
      authorName: summary.partnerName,
      isMine: false,
      kind: .photo,
      bodyText: "얘 너 닮았어 ㅋㅋ 초원 위에서 뛰어노는 게 너무 귀여워서 찍었어",
      samplePhoto: .sheep,
      emotionTags: ["설렘", "고마움"],
      locationLabel: "동네 골목",
      timelineTime: "16:20",
      timeLabel: "어제 오후 04:20"
    )
  }

  private var doodleRecord: UTJournalRecord {
    records.first(where: { $0.kind == .text })
      ?? UTJournalRecord(
        id: "desk-doodle-house",
        authorName: summary.myName,
        isMine: true,
        kind: .text,
        bodyText: "나중에 이런 집에서 살자! 파란 지붕에 노란 문 달고 굴뚝 연기 나는 집",
        emotionTags: ["설렘"],
        timelineTime: "22:15",
        timeLabel: "어제 밤 10:15"
      )
  }
}

// MARK: - 폴라로이드 카드 컨테이너

private struct DeskPolaroidCard<Artwork: View>: View {
  let caption: String
  @ViewBuilder let artwork: () -> Artwork

  var body: some View {
    VStack(alignment: .leading, spacing: Tokens.spacingXs) {
      Color.clear
        .aspectRatio(4.0 / 3.0, contentMode: .fit)
        .overlay {
          artwork()
        }
        .clipped()
        // tokens-ignore: 피그마 918:7846 폴라로이드 사진 영역 모서리 4pt
        .clipShape(RoundedRectangle(cornerRadius: 4))

      Text(caption)
        .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeSubhead))
        .foregroundStyle(Tokens.colorTextTitle)
        .lineLimit(1)
        .truncationMode(.tail)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    .padding(Tokens.spacingSm)
    .background(
      RoundedRectangle(cornerRadius: Tokens.radiusSm)
        .fill(Tokens.colorBgSurface)
        .shadow(color: Tokens.colorBlackAlpha10, radius: 8, x: 0, y: 3)
    )
  }
}

// MARK: - 집 낙서 일러스트 (피그마 918:7846 원본 유지)

/// 하단 우측: 손그림 낙서 집 (파란 지붕/집 외곽선 #48A5F0 + 노란 문 #FFC53D + 빨간 굴뚝 연기 #FF6B6B).
private struct HouseDoodleIllustration: View {
  var body: some View {
    Canvas { context, size in
      let w = size.width
      let h = size.height

      context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Tokens.colorBgSubtle))

      let houseBlue = Tokens.colorBorderBrand
      // tokens-ignore: 피그마 918:7846 낙서 노란 문 색상 (#FFC53D)
      let doorYellow = Color(red: 1.0, green: 0.773, blue: 0.239)
      // tokens-ignore: 피그마 918:7846 낙서 빨간 굴뚝 연기 색상 (#FF6B6B)
      let smokeRed = Color(red: 1.0, green: 0.420, blue: 0.420)

      let strokeStyle = StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round)

      // 굴뚝
      var chimney = Path()
      chimney.move(to: CGPoint(x: w * 0.63, y: h * 0.40))
      chimney.addLine(to: CGPoint(x: w * 0.63, y: h * 0.25))
      chimney.addLine(to: CGPoint(x: w * 0.72, y: h * 0.25))
      chimney.addLine(to: CGPoint(x: w * 0.72, y: h * 0.46))
      context.stroke(chimney, with: .color(houseBlue), style: strokeStyle)

      // 빨간 굴뚝 연기 곡선 (#FF6B6B)
      var smoke = Path()
      smoke.move(to: CGPoint(x: w * 0.68, y: h * 0.22))
      smoke.addCurve(
        to: CGPoint(x: w * 0.77, y: h * 0.08),
        control1: CGPoint(x: w * 0.63, y: h * 0.16),
        control2: CGPoint(x: w * 0.78, y: h * 0.16)
      )
      context.stroke(
        smoke,
        with: .color(smokeRed),
        style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
      )

      var smoke2 = Path()
      smoke2.move(to: CGPoint(x: w * 0.75, y: h * 0.20))
      smoke2.addQuadCurve(
        to: CGPoint(x: w * 0.83, y: h * 0.11),
        control: CGPoint(x: w * 0.82, y: h * 0.18)
      )
      context.stroke(
        smoke2,
        with: .color(smokeRed.opacity(0.8)),
        style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
      )

      // 파란색 지붕 삼각형 (살짝 손그림 기울기)
      var roof = Path()
      roof.move(to: CGPoint(x: w * 0.20, y: h * 0.52))
      roof.addLine(to: CGPoint(x: w * 0.50, y: h * 0.24))
      roof.addLine(to: CGPoint(x: w * 0.80, y: h * 0.51))
      roof.closeSubpath()
      context.stroke(roof, with: .color(houseBlue), style: strokeStyle)

      // 파란색 집 외곽선
      var walls = Path()
      walls.move(to: CGPoint(x: w * 0.27, y: h * 0.52))
      walls.addLine(to: CGPoint(x: w * 0.27, y: h * 0.86))
      walls.addLine(to: CGPoint(x: w * 0.73, y: h * 0.86))
      walls.addLine(to: CGPoint(x: w * 0.73, y: h * 0.51))
      context.stroke(walls, with: .color(houseBlue), style: strokeStyle)

      // 노란색 문 (#FFC53D)
      let doorRect = CGRect(x: w * 0.43, y: h * 0.62, width: w * 0.15, height: h * 0.24)
      // tokens-ignore: 피그마 918:7846 낙서 문 모서리
      let doorPath = Path(roundedRect: doorRect, cornerRadius: 3)
      context.fill(doorPath, with: .color(doorYellow.opacity(0.28)))
      context.stroke(doorPath, with: .color(doorYellow), style: strokeStyle)

      // 문 손잡이
      context.fill(
        Path(ellipseIn: CGRect(x: w * 0.53, y: h * 0.73, width: 3.5, height: 3.5)),
        with: .color(doorYellow)
      )
    }
  }
}
