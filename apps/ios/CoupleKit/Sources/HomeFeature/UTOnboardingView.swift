import DesignSystem
import SwiftUI

/// 온보딩 안내와 설문 8문항. 캐릭터 결과는 기존 앱 레이아웃을 사용한다.
/// 결과 화면에서는 UT 관찰을 위해 자동 이동하지 않고 "홈으로 가기" 버튼 탭 시에만 닫는다.
struct UTOnboardingView: View {
  let onComplete: (UTCharacterType) -> Void
  @State private var started = false
  let onSkip: () -> Void

  @State private var currentStep: Int = 0
  @State private var selectedAnswers: [Int: UTCharacterType] = [:]
  @State private var highlightedOptionId: String?
  @State private var isAdvancing: Bool = false
  @State private var isShowingResult: Bool = false

  private let questions = UTSampleData.onboardingQuestions

  var body: some View {
    VStack(spacing: 0) {
      if !isShowingResult { topBar }
      if !started {
        Spacer()
        Image(systemName: "cat.fill")
          .resizable().scaledToFit()
          .frame(width: 88, height: 76)
          .foregroundStyle(Tokens.colorBgMuted)
          .overlay {
            Image(systemName: "questionmark")
              .font(.system(size: Tokens.fontSizeDisplay, weight: .bold))
              .foregroundStyle(Tokens.colorIconDisabled)
          }
          .accessibilityHidden(true)
        Text("우리가 함께 키울\n캐릭터를 찾아볼까요?")
          .font(CoupleFont.font(.memomentKkukkukk, size: Tokens.fontSizeDisplay))
          .foregroundStyle(Tokens.colorTextPrimary)
          .multilineTextAlignment(.center)
          .padding(.vertical, Tokens.spacingMd)
        Text("이 설문을 바탕으로 나중에 키울 캐릭터가 정해져요")
          .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeSubhead))
          .foregroundStyle(Tokens.colorTextSecondary)
          .multilineTextAlignment(.center)
        Spacer()
        primaryAction("설문 시작하기") { started = true }
          .padding(.horizontal, Tokens.spacingCompact)
      } else if isShowingResult {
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
        if started {
          Button {
            guard !isAdvancing else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
              highlightedOptionId = nil
              if currentStep == 0 { started = false } else { currentStep -= 1 }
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

        if !started {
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
      }

      if started {
        Text("\(currentStep + 1) / \(questions.count)")
          .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeBody))
          .foregroundStyle(Tokens.colorTextPrimary)
          .monospacedDigit()
      }
    }
    .padding(.horizontal, Tokens.spacingCompact)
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
            .padding(.top, Tokens.spacingXxl)

          VStack(spacing: Tokens.spacingCompact) {
            ForEach(question.options) { option in
              optionCard(question: question, option: option)
            }
          }
        }
        .padding(.bottom, Tokens.spacingMd)
      }
      .id(question.id)

      if currentStep == questions.count - 1 {
        primaryAction("완료", enabled: selectedAnswers.count == questions.count) {
          isShowingResult = true
        }
      } else {
        Text(currentStep == 0 ? "정답은 없어요. 떠오르는 대로 골라주세요" : "고르면 다음 질문으로 넘어가요")
          .font(CoupleFont.font(.pretendardRegular, size: Tokens.fontSizeCaption))
          .foregroundStyle(Tokens.colorTextSecondary)
          .frame(maxWidth: .infinity, alignment: .center)
          .padding(.bottom, Tokens.spacingLg)
      }
    }
    .padding(.horizontal, Tokens.spacingCompact)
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
        assetKey: "character_partner",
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
      HStack {
        Text(option.text)
          .frame(maxWidth: .infinity, alignment: .leading)
        if isActive {
          Image(systemName: "checkmark.circle.fill")
            .foregroundStyle(Tokens.colorBorderBrand)
            .accessibilityHidden(true)
        }
      }
      .font(CoupleFont.font(.pretendardMedium, size: Tokens.fontSizeBody))
      .foregroundStyle(Tokens.colorTextPrimary)
      .multilineTextAlignment(.leading)
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, alignment: .leading)
      // tokens-ignore: 피그마 594:8712 선택지 카드 내부 패딩 18pt
      .padding(18)
      .background(
        RoundedRectangle(cornerRadius: Tokens.radiusLg)
          .fill(isActive ? Tokens.colorSkyAlpha25 : Tokens.colorBgSurface)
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
    .accessibilityAddTraits(isActive ? .isSelected : [])
    .accessibilityIdentifier("survey.\(option.id)")
  }

  // MARK: - 캐릭터 결과 화면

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

              switch type {
              case .rabbit, .cat:
                CharacterAvatarView(
                  assetKey: type == .rabbit ? "character_me" : "character_partner", size: 204)
              case .bear, .puppy:
                // 곰과 강아지는 원본 캐릭터 에셋이 없어 기존 유형 이모지를 사용한다.
                Text(type.emoji)
                  .font(.system(size: Tokens.fontSizeDisplay))
                  .scaleEffect(3)
                  .accessibilityHidden(true)
              }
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

      primaryAction("홈으로 가기") {
        onComplete(type)
      }
    }
    .padding(.horizontal, Tokens.spacingMl)
  }

  private func primaryAction(_ title: String, enabled: Bool = true, action: @escaping () -> Void)
    -> some View
  {
    Button(action: action) {
      Text(title)
        .font(CoupleFont.font(.pretendardSemiBold, size: Tokens.fontSizeBody))
        .foregroundStyle(Tokens.colorTextInverse)
        .frame(maxWidth: .infinity, minHeight: 56)
        .background(enabled ? Tokens.colorBgInverse : Tokens.colorBgDisabled, in: Capsule())
    }
    .buttonStyle(.plain)
    .disabled(!enabled)
    .padding(.bottom, Tokens.spacingSm)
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
    selectedAnswers[question.id] = option.characterType
    guard currentStep < questions.count - 1 else { return }
    isAdvancing = true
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
        currentStep += 1
      }
      isAdvancing = false
    }
  }
}
