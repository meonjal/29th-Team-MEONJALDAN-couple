import Foundation
import Testing

@testable import DesignSystem

/// 기대값은 원본 뷰어(JS)를 같은 입력으로 돌려 얻었다. Android 테스트도 같은 값을 쓴다.
struct Character3DClothTests {
  private let node = 20 * Character3DCloth.columns + 18

  private func makeCloth() -> Character3DCloth {
    var seed: [Float] = []
    for row in 0..<Character3DCloth.rows {
      for column in 0..<Character3DCloth.columns {
        let angle = 2 * Double.pi * Double(column) / 80
        let radius = Double(170 + 4 * row)
        for value in [radius * sin(angle), -radius * cos(angle), Double(232 - 7 * row)] {
          seed.append(Float((value * 32 + 0.5).rounded(.down) / 32))
        }
      }
    }
    return Character3DCloth(seed: seed, isCat: false)
  }

  private func expectNode(_ cloth: Character3DCloth, _ expected: [Float], tolerance: Float) {
    let actual = Array(cloth.positions[node * 3..<node * 3 + 3])
    for (a, b) in zip(actual, expected) {
      #expect(abs(a - b) < tolerance, "\(actual) != \(expected)")
    }
  }

  @Test func 담요를_당겼다_놓으면_원본과_같은_궤적으로_가라앉는다() {
    let cloth = makeCloth()
    expectNode(cloth, [246.935, -39.111, 92], tolerance: 0.01)

    #expect(cloth.grab(node: node))
    cloth.move(outward: 60, upward: 40)
    for _ in 0..<30 { cloth.step() }
    expectNode(cloth, [313.58, -49.666, 131.73], tolerance: 0.5)

    cloth.drop()
    var steps = 0
    while cloth.isBusy, steps < 400 {
      cloth.step()
      steps += 1
    }
    #expect(steps == 123)
    expectNode(cloth, [236.889, -37.519, 75.459], tolerance: 1)
  }

  @Test func 고정된_목둘레는_잡을_수_없다() {
    let cloth = makeCloth()
    #expect(!cloth.grab(node: 40))
    #expect(!cloth.isBusy)
  }

  @Test func 담요_메시는_원본과_같은_정점을_만든다() {
    let mesh = Character3DBlanketMesh(cloth: makeCloth()).mesh
    #expect(mesh.vertices.count == 22062 * Character3DVertex.floatCount)
    #expect(mesh.indices.count == 83400)
    let samples: [(Int, [Float])] = [
      (5000, [80.268, -118, 121.469, 0.301, -0.814, 0.496, 17, 1, 112.8, 185.07]),
      (21000, [0, -134.052, 169, 0.951, 0.243, -0.153, 17, 1, 1351, 107.46]),
    ]
    for (vertex, expected) in samples {
      let start = vertex * Character3DVertex.floatCount
      for (a, b) in zip(mesh.vertices[start..<start + expected.count], expected) {
        #expect(abs(a - b) < 0.01)
      }
    }
  }
}
