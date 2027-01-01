import DesignSystem
import SwiftUI

/// 온보딩 설문(8문항) → 캐릭터 결과 화면 (Figma `594:8712`~`594:9031`, `594:9844`).
/// 결과 화면에서는 UT 관찰을 위해 자동 이동하지 않고 "홈으로 가기" 버튼 탭 시에만 닫는다.
struct UTOnboardingView: View {
  let onComplete: () -> Void
  let onSkip: () -> Void

  @State private var currentStep: Int = 0
  @State private var selectedAnswers: [Int: UTCharacterType] = [:]
  @State private var highlightedOptionId: String?
  @State private var isAdvancing: Bool = false
  @State private var isShowingResult: Bool = false

  private let questions = UTSampleData.onboardingQuestions

  var body: some View {
    VStack(spacing: 0) {
      topBar

      if isShowingResult {
        resultContent
          .transition(.opacity.combined(with: .move(edge: .trailing)))
      } else {
        surveyContent
          .transition(.opacity)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Tokens.colorBgPage.ignoresSafeArea())
  }

  // MARK: - 상단 바

  private var topBar: some View {
    ZStack {
      HStack {
        if !isShowingResult && currentStep > 0 {
          Button {
            guard !isAdvancing else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
              highlightedOptionId = nil
              currentStep = max(0, currentStep - 1)
            }
          } label: {
            Image(systemName: "chevron.left")
              .font(.system(size: Tokens.fontSizeSubtitle, weight: .semibold))
              .foregroundStyle(Tokens.colorIconPrimary)
              .frame(width: 36, height: 36, alignment: .leading)
          }
          .buttonStyle(.plain)
          .accessibilityLabel("이전 질문")
        } else {
          Color.clear.frame(width: 36, height: 36)
        }

        Spacer()

        Button(action: onSkip) {
          Text("건너뛰기")
            .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeSubhead))
            .foregroundStyle(Tokens.colorTextSecondary)
            .padding(.horizontal, Tokens.spacingXs)
            .padding(.vertical, Tokens.spacingSm)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("온보딩 건너뛰기")
      }

      if !isShowingResult {
        Text("\(currentStep + 1) / \(questions.count)")
          .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeBody))
          .foregroundStyle(Tokens.colorTextPrimary)
          .monospacedDigit()
      }
    }
    .padding(.horizontal, Tokens.spacingMl)
    .padding(.top, Tokens.spacingCompact)
    .padding(.bottom, Tokens.spacingSm)
  }

  // MARK: - 설문 본문

  private var surveyContent: some View {
    let question = questions[min(currentStep, questions.count - 1)]
    let progress = Double(currentStep + 1) / Double(questions.count)

    return VStack(alignment: .leading, spacing: Tokens.spacingMd) {
      // 진행 바 (#e4e4e7 트랙 + #4aa7ef 채움)
      GeometryReader { proxy in
        ZStack(alignment: .leading) {
          Capsule()
            .fill(Tokens.colorBgMuted)
            .frame(height: 6)
          Capsule()
            .fill(Tokens.colorBorderBrand)
            .frame(width: max(12, proxy.size.width * progress), height: 6)
            .animation(.easeInOut(duration: 0.25), value: currentStep)
        }
      }
      .frame(height: 6)

      ScrollView(.vertical, showsIndicators: false) {
        VStack(alignment: .leading, spacing: Tokens.spacingLg) {
          questionCard(for: question)
            .padding(.top, Tokens.spacingLg)

          VStack(spacing: Tokens.spacingCompact) {
            ForEach(question.options) { option in
              optionCard(question: question, option: option)
            }
          }
        }
        .padding(.bottom, Tokens.spacingMd)
      }

      Text("정답은 없어요. 떠오르는 대로 골라주세요")
        .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeCaption))
        .foregroundStyle(Tokens.colorTextSecondary)
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.bottom, Tokens.spacingLg)
    }
    .padding(.horizontal, Tokens.spacingMl)
    .padding(.top, Tokens.spacingXs)
  }

  private func questionCard(for question: UTOnboardingQuestion) -> some View {
    let cardShape = WobblyRoundedRectangle(
      cornerRadius: Tokens.radiusXl,
      amplitude: 1.0,
      wavelength: 6.5,
      seed: 2.3
    )

    return VStack(alignment: .leading, spacing: Tokens.spacingSm) {
      Text(question.code)
        .font(CoupleFont.font(.gaeguBold, size: Tokens.fontSizeHeading))
        .foregroundStyle(Tokens.colorTextBrand)

      Text(question.title)
        // tokens-ignore: 피그마 594:8712 질문 카드 본문 23pt
        .font(CoupleFont.font(.memomentKkukkukk, size: 23))
        .foregroundStyle(Tokens.colorTextPrimary)
        .lineSpacing(6)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }
    .padding(.horizontal, Tokens.spacingMl)
    .padding(.vertical, Tokens.spacingLg)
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
        size: 68,
        isPrimary: true
      )
      .offset(x: -6, y: -36)
      .allowsHitTesting(false)
      .accessibilityHidden(true)
    }
  }

  private func optionCard(
    question: UTOnboardingQuestion,
    option: UTOnboardingOption
  ) -> some View {
    let isHighlighted = highlightedOptionId == option.id
    let isPreviouslySelected =
      highlightedOptionId == nil && selectedAnswers[question.id] == option.characterType
    let isActive = isHighlighted || isPreviouslySelected

    return Button {
      handleOptionTap(question: question, option: option)
    } label: {
      Text(option.text)
        .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeBody))
        .foregroundStyle(Tokens.colorTextPrimary)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        // tokens-ignore: 피그마 594:8712 선택지 카드 내부 패딩 18pt
        .padding(18)
        .background(
          RoundedRectangle(cornerRadius: Tokens.radiusLg)
            .fill(Tokens.colorBgSurface)
        )
        .overlay(
          RoundedRectangle(cornerRadius: Tokens.radiusLg)
            .stroke(
              isActive ? Tokens.colorBorderBrand : Tokens.colorBgMuted,
              lineWidth: isActive ? 2 : 1
            )
        )
    }
    .buttonStyle(.plain)
  }

  // MARK: - 캐릭터 결과 화면 (594:9844)

  private var resultContent: some View {
    let result = UTOnboardingResult.calculate(questions: questions, answers: selectedAnswers)
    let type = result.dominantType
    let badgeShape = WobblyRoundedRectangle(
      cornerRadius: Tokens.radiusFull,
      amplitude: 0.6,
      wavelength: 5.5,
      seed: 3.1
    )
    let cardShape = WobblyRoundedRectangle(
      cornerRadius: Tokens.radiusXxl,
      amplitude: 1.0,
      wavelength: 6.5,
      seed: 1.9
    )

    return VStack(spacing: Tokens.spacingMd) {
      ScrollView(.vertical, showsIndicators: false) {
        VStack(spacing: Tokens.spacingMd) {
          Text("나와 닮은 콩닥 캐릭터")
            .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeLabel))
            .foregroundStyle(Tokens.colorTextBrand)
            .padding(.horizontal, Tokens.spacingMd)
            .padding(.vertical, Tokens.spacingSm)
            .background(badgeShape.fill(Tokens.colorSkyAlpha25))
            .padding(.top, Tokens.spacingSm)

          VStack(spacing: Tokens.spacingMd) {
            ZStack {
              Circle()
                .fill(Tokens.colorSkyAlpha25)
                .frame(width: 196, height: 196)

              CharacterAvatarView(
                assetKey: "character_me",
                size: 204,
                isPrimary: true
              )
            }

            VStack(spacing: Tokens.spacingSm) {
              Text("\(type.emoji) \(type.title)")
                .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeDisplay))
                .foregroundStyle(Tokens.colorTextPrimary)

              HStack(spacing: Tokens.spacingXs) {
                Text("\(type.attachmentLabel) 지수")
                  .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeSubhead))
                  .foregroundStyle(Tokens.colorTextSecondary)
                Text("\(result.percentage)%")
                  .font(CoupleFont.font(.gaeguBold, size: Tokens.fontSizeHeading))
                  .foregroundStyle(Tokens.colorTextBrand)
              }
              .padding(.horizontal, Tokens.spacingCompact)
              .padding(.vertical, Tokens.spacingXs)
              .background(Capsule().fill(Tokens.colorBgPage))

              Text(type.subtitle)
                .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeSubhead))
                .foregroundStyle(Tokens.colorTextSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Tokens.spacingXs)
            }

            HStack(spacing: Tokens.spacingSm) {
              ForEach(type.traits, id: \.self) { trait in
                traitChip(trait)
              }
            }
            .padding(.top, Tokens.spacingXs)
          }
          .padding(Tokens.spacingLg)
          .frame(maxWidth: .infinity)
          .background(cardShape.fill(Tokens.colorBgSurface))
          .overlay(cardShape.stroke(Tokens.colorBorderBrand, lineWidth: 2))
        }
        .padding(.bottom, Tokens.spacingMd)
      }

      Button(action: onComplete) {
        Text("홈으로 가기")
          .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeBody))
          .foregroundStyle(Tokens.colorTextInverse)
          .frame(maxWidth: .infinity)
          .padding(.vertical, Tokens.spacingMd)
          .background(
            RoundedRectangle(cornerRadius: Tokens.radiusMd)
              .fill(Tokens.colorBgInverse)
          )
      }
      .buttonStyle(.plain)
      .padding(.bottom, Tokens.spacingLg)
    }
    .padding(.horizontal, Tokens.spacingMl)
  }

  private func traitChip(_ label: String) -> some View {
    Text(label)
      .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeCaption))
      .foregroundStyle(Tokens.colorTextTitle)
      .padding(.horizontal, Tokens.spacingCompact)
      .padding(.vertical, Tokens.spacingXs)
      .background(Capsule().fill(Tokens.colorBgPage))
  }

  private func handleOptionTap(question: UTOnboardingQuestion, option: UTOnboardingOption) {
    guard !isAdvancing else { return }
    isAdvancing = true
    selectedAnswers[question.id] = option.characterType
    highlightedOptionId = option.id

    let stepAtTap = currentStep
    Task { @MainActor in
      try? await Task.sleep(for: .milliseconds(220))
      guard stepAtTap == currentStep else {
        isAdvancing = false
        return
      }
      withAnimation(.spring(duration: 0.28)) {
        highlightedOptionId = nil
        if currentStep + 1 < questions.count {
          currentStep += 1
        } else {
          isShowingResult = true
        }
      }
      isAdvancing = false
    }
  }
}
