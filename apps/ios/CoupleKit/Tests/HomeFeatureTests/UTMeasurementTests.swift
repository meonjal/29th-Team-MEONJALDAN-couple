import Foundation
import Testing

@testable import HomeFeature

@MainActor
struct UTMeasurementTests {
  @Test func 비교_후_일반_터치와_활성_시간만_저장한다() {
    let measurement = UTMeasurement()
    measurement.tap(.variantA, x: 0.5, y: 0.5, target: "news", now: 1)
    measurement.begin(first: .variantB, now: 3)
    measurement.begin(first: .variantA, now: 4)
    measurement.tap(.variantA, x: 0.9, y: 0.1, target: "settings", now: 4)
    measurement.tap(.variantA, x: 2, y: 0.1, target: "other", now: 4)
    measurement.active(false, now: 5)
    measurement.tap(.variantB, x: 0.8, y: 0.3, target: "other", now: 6)
    measurement.active(true, now: 10)
    measurement.tap(.variantA, x: 0.6, y: 0.4, target: "news", now: 11)
    measurement.tap(.variantB, x: 0.8, y: 0.3, target: "other", now: 12)
    #expect(measurement.result.order == "BA")
    #expect(measurement.result.taps.map(\.ms) == [3000, 4000])
    #expect(measurement.result.taps.map(\.variant) == ["A", "B"])
    #expect(measurement.result.taps.first?.target == "news")
  }

  @Test func 내보내는_측정_항목은_앱_기록과_분리한다() throws {
    let measurement = UTMeasurement()
    measurement.begin(first: .variantA, now: 0)
    let data = try JSONEncoder().encode(measurement.result)
    let json = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    #expect(json["schema"] as? String == "kongdak-ut-1")
    #expect(
      Set(json.keys) == [
        "schema", "id", "order", "onboarding", "taps", "recordTabs", "recordStarts", "posted",
        "answered",
      ])
    #expect(measurement.result.id != UTResult().id)
  }
}
