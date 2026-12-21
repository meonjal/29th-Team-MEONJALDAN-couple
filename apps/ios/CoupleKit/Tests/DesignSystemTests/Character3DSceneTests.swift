import Testing

@testable import DesignSystem

struct Character3DSceneTests {
  /// 화면 가운데를 덮는 삼각형 하나가 `part`인 씬.
  private func makeScene(part: Int) throws -> Character3DScene {
    var model = try Character3DModel(data: Character3DModelTests.file())
    var vertices: [Float] = []
    for (x, z) in [(-300, 100), (300, 100), (0, 700)] as [(Float, Float)] {
      vertices += [x, -400, z, 0, -1, 0, Float(part), 1, 0, 0]
    }
    model.mesh = Character3DMesh(vertices: vertices, indices: [0, 1, 2])
    return Character3DScene(model: model)
  }

  private func run(_ scene: Character3DScene, seconds: Float) -> Bool {
    var running = true
    for _ in 0..<Int(seconds * 60) { running = scene.advance(by: 1 / 60).needsNextFrame }
    return running
  }

  @Test func 귀를_톡_치면_흔들렸다가_제자리로_돌아온다() throws {
    let scene = try makeScene(part: Character3DPart.ear)
    scene.touchBegan(x: 0.52, y: 0.5)
    scene.touchEnded()
    _ = run(scene, seconds: 0.05)
    #expect(scene.ears[1].value < -0.05)
    #expect(scene.ears[0].value == 0)

    #expect(!run(scene, seconds: 4), "멈추면 다음 프레임을 요청하지 않는다")
    #expect(scene.ears[1].value == 0)
  }

  @Test func 귀를_당기면_손을_뗄_때까지_휘어_있다() throws {
    let scene = try makeScene(part: Character3DPart.ear)
    scene.touchBegan(x: 0.52, y: 0.5)
    scene.touchMoved(x: 0.7, y: 0.5)
    _ = run(scene, seconds: 1)
    #expect(abs(scene.ears[1].value + 0.27) < 0.01)

    scene.touchEnded()
    _ = run(scene, seconds: 4)
    #expect(scene.ears[1].value == 0)
  }

  @Test func 베개는_짧게_눌러도_눌린_모습을_보여준_뒤_돌아온다() throws {
    let scene = try makeScene(part: Character3DPart.pillow)
    scene.touchBegan(x: 0.5, y: 0.5)
    scene.touchEnded()
    _ = run(scene, seconds: 0.12)
    #expect(scene.pillow.value > 0.3)

    #expect(!run(scene, seconds: 4))
    #expect(scene.pillow.value == 0)
  }

  @Test func 코를_누르면_눈이_몰렸다가_풀린다() throws {
    let scene = try makeScene(part: Character3DPart.nose)
    scene.touchBegan(x: 0.5, y: 0.5)
    scene.touchEnded()
    _ = run(scene, seconds: 0.5)
    #expect(scene.crossEye > 0.9)
    #expect(!run(scene, seconds: 4))
    #expect(scene.crossEye < 0.01)
  }

  @Test func 몸통을_드래그하면_눈만_따라가고_다른_부위는_움직이지_않는다() throws {
    let scene = try makeScene(part: 2)
    scene.touchBegan(x: 0.5, y: 0.5)
    scene.touchMoved(x: 0.8, y: 0.5)
    _ = run(scene, seconds: 1)
    #expect(scene.gaze.x > 5)
    #expect(scene.ears.allSatisfy { $0.value == 0 })
    #expect(scene.pillow.value == 0)

    scene.touchEnded()
    #expect(!run(scene, seconds: 4))
    #expect(abs(scene.gaze.x) < 0.02)
  }
}
