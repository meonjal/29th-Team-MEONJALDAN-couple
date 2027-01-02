import XCTest

/// Use the app's preview fetchers and an empty in-memory session for each run.
final class UTFlowUITests: XCTestCase {
  @MainActor
  func testSurveyHomesNewsAndRecord() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments += ["-ut-screenshots", "-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR"]
    app.launch()

    func button(_ label: String) -> XCUIElement {
      let element = app.buttons[label].firstMatch
      XCTAssertTrue(element.waitForExistence(timeout: 8), label)
      return element
    }

    func input(_ identifier: String) -> XCUIElement {
      let element = app.descendants(matching: .any)[identifier].firstMatch
      XCTAssertTrue(element.waitForExistence(timeout: 8), identifier)
      return element
    }

    func capture(_ name: String) {
      let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
      attachment.name = name
      attachment.lifetime = .keepAlways
      add(attachment)
    }

    let start = button("설문 시작하기")
    capture("01-intro")
    start.tap()
    for step in 1...8 {
      let option = button("survey.\(step)-rabbit")
      capture("01-survey-\(step)")
      option.tap()
    }
    button("완료").tap()
    let home = button("홈으로 가기")
    capture("01-result")
    home.tap()

    let news = button("home.highlight")
    capture("02-home-a")
    // One finger held down on empty space must not change the home variant.
    app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.26)).press(forDuration: 0.8)
    XCTAssertTrue(news.exists)
    button("설정").tap()
    let showB = button("시안 B (기록)")
    capture("settings")
    showB.tap()
    XCTAssertTrue(button("home.question").exists)
    capture("02-home-b")
    button("설정").tap()
    button("시안 A (캐릭터)").tap()

    // Both orders use the real foreground timer. Start with whichever order is due on this device.
    var previousFirst: String?
    for round in 1...2 {
      button("설정").tap()
      button("A/B 모두 10초씩 보기").tap()
      let comparison = input("home.comparison")
      let first = comparison.label
      XCTAssertTrue(["시안 A", "시안 B"].contains(first))
      XCTAssertNotEqual(first, previousFirst)
      previousFirst = first
      capture("02-compare-\(round)-first")
      let second = first == "시안 A" ? "시안 B" : "시안 A"
      XCTAssertTrue(comparison.wait(for: \.label, toEqual: second, timeout: 14))
      capture("02-compare-\(round)-second")
      XCTAssertTrue(comparison.waitForNonExistence(timeout: 14))
      XCTAssertTrue(news.waitForExistence(timeout: 5))
    }

    button("home.highlight").tap()
    XCTAssertTrue(app.staticTexts["퇴근길에 만나서 찍은 우리 📸"].waitForExistence(timeout: 5))
    capture("02-news")
    button("오늘의 질문도 답하러 가기").tap()
    let answer = input("question.answer")
    XCTAssertFalse(button("답변 남기기").isEnabled)
    capture("02-question")
    answer.tap()
    answer.typeText("Walk together")
    capture("02-answer")
    button("답변 남기기").tap()
    XCTAssertTrue(app.staticTexts["Walk together"].waitForExistence(timeout: 5))
    capture("02-reveal")
    button("뒤로가기").tap()

    button("기록 추가").tap()
    let photo = button("사진 남기기")
    capture("03-menu")
    photo.tap()
    XCTAssertTrue(input("record.caption").exists)
    XCTAssertFalse(button("올리기").isEnabled)
    capture("03-photo-empty")
    button("뒤로가기").tap()
    button("기록 추가").tap()
    button("텍스트 남기기").tap()
    let caption = input("record.caption")
    caption.tap()
    caption.typeText("Coffee")
    capture("03-text")
    button("사진").tap()
    XCTAssertTrue(button("올리기").isEnabled)
    button("텍스트").tap()
    button("올리기").tap()
    XCTAssertTrue(
      app.descendants(matching: .any)
        .matching(NSPredicate(format: "label CONTAINS %@", "Coffee")).firstMatch
        .waitForExistence(timeout: 5))
    capture("03-posted")

    button("설정").tap()
    button("다음 참가자용으로 초기화").tap()
    button("초기화").tap()
    XCTAssertTrue(button("설문 시작하기").exists)
  }
}
