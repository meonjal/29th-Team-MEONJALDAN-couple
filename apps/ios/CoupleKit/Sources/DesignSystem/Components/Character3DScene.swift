import Foundation

/// 캐릭터의 카메라·표정·물리 상태와 터치 인터랙션. 렌더러는 이 값을 읽어 그리기만 한다.
/// 좌표계는 원본 메시를 따른다: x 오른쪽, -y 정면, z 위.
final class Character3DScene {
  struct Camera {
    let right: SIMD3<Float>
    let up: SIMD3<Float>
    let eye: SIMD3<Float>
    /// 화면 한 변에 담기는 길이
    let span: Float

    /// 내려다볼수록 모델을 화면 가운데로 옮기는 기준 높이
    var centerHeight: Float { 323.4 - 62 * max(0, eye.z - 0.04) }
  }

  struct Spring {
    var value: Float = 0
    var velocity: Float = 0
    var target: Float = 0
  }

  private enum Gesture {
    case none
    case rotate
    case ear(Int)
    case pillow
    case blanket(angle: Float)
    /// 코·꼬리·별처럼 누르는 순간 반응이 끝나는 부위
    case poke
  }

  private struct Hit {
    let part: Int
    let position: SIMD3<Float>
    let coordinate: SIMD2<Float>
  }

  static let restPitch: Float = 0.04
  private static let pitchRange: ClosedRange<Float> = -0.11...1.14
  private static let clothInterval: Float = 1 / 72
  private static let minimumPressDuration: Float = 0.135
  private static let crossEyeDuration: Float = 0.76
  private static let gazeHoldDuration: Float = 0.36

  let model: Character3DModel
  private(set) var blanket: Character3DBlanketMesh
  /// [오른쪽 귀, 왼쪽 귀]
  private(set) var ears = [Spring(), Spring()]
  private(set) var tail = Spring()
  private(set) var pillow = Spring()
  private(set) var pressPoint = SIMD2<Float>(0, 110)
  private(set) var gaze = SIMD2<Float>.zero
  /// 코를 누르면 0→1로 눈이 몰린다.
  private(set) var crossEye: Float = 0

  private let cloth: Character3DCloth
  private var clothTime: Float = 0
  private var yaw: Float = 0
  private var pitch = restPitch
  private var targetYaw: Float = 0
  private var targetPitch = restPitch
  private var gazeTarget = SIMD2<Float>.zero

  private var gesture = Gesture.none
  private var startPoint = SIMD2<Float>.zero
  private var drag = SIMD2<Float>.zero
  private var startYaw: Float = 0
  private var startPitch: Float = 0
  private var pressElapsed: Float = 0
  private var pillowReleaseDelay: Float = 0
  private var crossEyeRemaining: Float = 0
  private var gazeHoldRemaining: Float = 0

  init(model: Character3DModel) {
    self.model = model
    cloth = Character3DCloth(seed: model.clothSeed, isCat: model.isCat)
    blanket = Character3DBlanketMesh(cloth: cloth)
  }

  var camera: Camera {
    Camera(
      right: [cos(yaw), sin(yaw), 0],
      up: [-sin(yaw) * sin(pitch), cos(yaw) * sin(pitch), cos(pitch)],
      eye: [sin(yaw) * cos(pitch), -cos(yaw) * cos(pitch), sin(pitch)],
      span: 756 + 167 * abs(sin(2 * (pitch - Self.restPitch)))
    )
  }

  // MARK: - 터치 (뷰 왼쪽 위 0,0 ~ 오른쪽 아래 1,1)

  func touchBegan(x: Float, y: Float) {
    startPoint = worldPoint(x, y)
    drag = .zero
    startYaw = yaw
    startPitch = pitch
    targetYaw = yaw
    targetPitch = pitch
    gesture = .rotate
    look(at: startPoint)
    if let hit = pick(startPoint) { beginGesture(hit) }
  }

  func touchMoved(x: Float, y: Float) {
    let point = worldPoint(x, y)
    drag = point - startPoint
    look(at: point)

    switch gesture {
    case .none, .poke:
      break
    case .rotate:
      targetYaw = startYaw - drag.x * 0.0072
      targetPitch = (startPitch - drag.y * 0.0041).clamped(to: Self.pitchRange)
    case .ear(let index):
      let lift: Float = index == 0 ? -0.35 : 0.35
      ears[index].target = ((-drag.x * cos(yaw) + drag.y * lift) * 0.005).clamped(to: -0.27...0.27)
    case .pillow:
      if let hit = pick(point), hit.part == Character3DPart.pillow { setPressPoint(hit) }
    case .blanket(let angle):
      cloth.move(
        outward: drag.x * sin(angle - yaw) + drag.y * sin(pitch) * cos(yaw - angle),
        upward: drag.y * cos(pitch)
      )
    }
  }

  func touchEnded() {
    switch gesture {
    case .ear(let index) where (drag.x * drag.x + drag.y * drag.y).squareRoot() < 6:
      twitchEar(index)
    case .pillow:
      pillowReleaseDelay = max(0, Self.minimumPressDuration - pressElapsed)
      if pillowReleaseDelay == 0 { pillow.target = 0 }
    case .rotate:
      // 홈 화면에서는 항상 정면을 보도록 가까운 방향으로 돌아온다.
      targetYaw = (yaw / (2 * .pi)).rounded() * 2 * .pi
    default:
      break
    }
    targetPitch = Self.restPitch
    ears[0].target = 0
    ears[1].target = 0
    cloth.drop()
    gesture = .none
    gazeHoldRemaining = Self.gazeHoldDuration
  }

  private func beginGesture(_ hit: Hit) {
    let p = hit.position
    switch hit.part {
    case Character3DPart.ear, Character3DPart.innerEar:
      gesture = .ear(p.x < 0 ? 0 : 1)
    case Character3DPart.nose:
      pokeNose()
    case Character3DPart.head where p.y < 0 && (p.x * p.x + (p.z - 294) * (p.z - 294)) < 27 * 27:
      pokeNose()
    case Character3DPart.tail:
      gesture = .poke
      flickTail()
    case Character3DPart.star:
      gesture = .poke
      twitchEar(0)
      twitchEar(1)
      if model.isCat { flickTail() }
    case Character3DPart.pillow where p.y < -145:
      gesture = .pillow
      pressElapsed = 0
      pillowReleaseDelay = 0
      pillow.target = 1
      setPressPoint(hit)
    case Character3DPart.blanket:
      let column = Int(((hit.coordinate.x - 39) / 16.4).rounded().clamped(to: 2...78))
      let row = Int((hit.coordinate.y / 11.94).rounded().clamped(to: 2...31))
      if cloth.grab(node: row * Character3DCloth.columns + column) {
        gesture = .blanket(angle: 2 * .pi * Float(column) / 80)
      }
    default:
      break
    }
  }

  private func setPressPoint(_ hit: Hit) {
    pressPoint = [hit.position.x.clamped(to: -92...92), hit.position.z.clamped(to: 28...171)]
  }

  private func pokeNose() {
    gesture = .poke
    crossEyeRemaining = Self.crossEyeDuration
    twitchEar(0)
    twitchEar(1)
  }

  private func twitchEar(_ index: Int) {
    ears[index].velocity = index == 0 ? 4.45 : -4.45
  }

  private func flickTail() {
    if tail.value < 0.04, abs(tail.velocity) < 0.45 { tail.velocity = 3.2 }
  }

  private func look(at point: SIMD2<Float>) {
    gazeTarget = [12.2 * tanh(point.x / 147) * cos(yaw), 3.5 * tanh(point.y / 138)]
    gazeHoldRemaining = 0
  }

  // MARK: - 시간 진행

  struct Update {
    let needsNextFrame: Bool
    let blanketChanged: Bool
  }

  func advance(by elapsed: Float) -> Update {
    let dt = elapsed.clamped(to: 0.001...0.045)
    let timersActive = advanceTimers(dt)
    let cameraMoving = advanceCamera(dt)

    var springsMoving = false
    for index in ears.indices {
      let held = ears[index].target != 0
      springsMoving =
        ears[index].advance(
          dt, stiffness: held ? 550 : 298, damping: held ? 37 : 12, tolerance: 0.0009)
        || springsMoving
    }
    springsMoving =
      tail.advance(dt, stiffness: 108, damping: 9, tolerance: 0.0009, limit: 0...0.26)
      || springsMoving
    let pressed = pillow.target > 0
    springsMoving =
      pillow.advance(
        dt, stiffness: pressed ? 410 : 155, damping: pressed ? 29 : 16, tolerance: 0.003)
      || springsMoving

    let follow = 1 - exp(-dt * 17)
    let crossTarget: Float = crossEyeRemaining > 0 ? 1 : 0
    crossEye += (crossTarget - crossEye) * follow
    gaze += (gazeTarget - gaze) * follow
    let gazeDelta = gazeTarget - gaze
    let eyesMoving =
      abs(crossTarget - crossEye) > 0.003 || max(abs(gazeDelta.x), abs(gazeDelta.y)) > 0.016

    let blanketChanged = advanceCloth(dt)
    return Update(
      needsNextFrame: timersActive || cameraMoving || springsMoving || eyesMoving || cloth.isBusy,
      blanketChanged: blanketChanged
    )
  }

  private func advanceTimers(_ dt: Float) -> Bool {
    pressElapsed += dt
    if pillowReleaseDelay > 0 {
      pillowReleaseDelay -= dt
      if pillowReleaseDelay <= 0 { pillow.target = 0 }
    }
    crossEyeRemaining = max(0, crossEyeRemaining - dt)
    if gazeHoldRemaining > 0 {
      gazeHoldRemaining -= dt
      if gazeHoldRemaining <= 0 { gazeTarget = .zero }
    }
    var pressing = false
    if case .pillow = gesture { pressing = pressElapsed < Self.minimumPressDuration }
    return pressing || pillowReleaseDelay > 0 || crossEyeRemaining > 0 || gazeHoldRemaining > 0
  }

  private func advanceCamera(_ dt: Float) -> Bool {
    guard abs(targetYaw - yaw) + abs(targetPitch - pitch) > 0.0001 else {
      yaw = targetYaw
      pitch = targetPitch
      return false
    }
    let follow = 1 - exp(-dt * 12)
    yaw += (targetYaw - yaw) * follow
    pitch += (targetPitch - pitch) * follow
    return true
  }

  private func advanceCloth(_ dt: Float) -> Bool {
    guard cloth.isBusy else {
      clothTime = 0
      return false
    }
    clothTime += dt
    var changed = false
    while clothTime >= Self.clothInterval, cloth.isBusy {
      cloth.step()
      clothTime -= Self.clothInterval
      changed = true
    }
    if changed { blanket.update(from: cloth) }
    return changed
  }

  // MARK: - 터치한 부위 찾기

  private func worldPoint(_ x: Float, _ y: Float) -> SIMD2<Float> {
    [(x - 0.5) * camera.span, (0.5 - y) * camera.span]
  }

  private func pick(_ point: SIMD2<Float>) -> Hit? {
    let camera = camera
    let candidates = [model.mesh, blanket.mesh].compactMap { nearestHit($0, point, camera) }
    return candidates.max { $0.depth < $1.depth }?.hit
  }

  /// 정사영이라 화면에 투영한 삼각형 안에 점이 들어가는지만 보면 된다.
  private func nearestHit(_ mesh: Character3DMesh, _ point: SIMD2<Float>, _ camera: Camera)
    -> (hit: Hit, depth: Float)?
  {
    let floats = Character3DVertex.floatCount
    return mesh.vertices.withUnsafeBufferPointer { vertices in
      let projected = stride(from: 0, to: vertices.count, by: floats).map { i -> SIMD2<Float> in
        let isStar = Int(vertices[i + 6]) == Character3DPart.star
        let x = vertices[i] - (isStar ? 4 : 0)
        let y = vertices[i + 1] - (isStar ? 26 : 0)
        let z = vertices[i + 2] - (isStar ? 5 : 0) - camera.centerHeight
        return [
          x * camera.right.x + y * camera.right.y - point.x,
          x * camera.up.x + y * camera.up.y + z * camera.up.z - point.y,
        ]
      }

      var best: (hit: Hit, depth: Float)?
      for triangle in stride(from: 0, to: mesh.indices.count, by: 3) {
        let ia = Int(mesh.indices[triangle])
        let ib = Int(mesh.indices[triangle + 1])
        let ic = Int(mesh.indices[triangle + 2])
        let a = projected[ia]
        let b = projected[ib]
        let c = projected[ic]
        let area = (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)
        guard abs(area) > 0.00001 else { continue }
        let wa = (b.x * c.y - c.x * b.y) / area
        let wb = (c.x * a.y - a.x * c.y) / area
        let wc = 1 - wa - wb
        guard min(wa, wb, wc) >= -0.0001 else { continue }

        func value(_ field: Int) -> Float {
          wa * vertices[ia * floats + field] + wb * vertices[ib * floats + field]
            + wc * vertices[ic * floats + field]
        }
        let position = SIMD3<Float>(value(0), value(1), value(2))
        let depth = (position * camera.eye).sum()
        if best == nil || depth > best!.depth {
          let hit = Hit(
            part: Int(value(6).rounded()),
            position: position,
            coordinate: [value(8), value(9)]
          )
          best = (hit, depth)
        }
      }
      return best
    }
  }
}

extension Character3DScene.Spring {
  /// 4등분 적분. 아직 움직이는 중이면 `true`.
  fileprivate mutating func advance(
    _ dt: Float,
    stiffness: Float,
    damping: Float,
    tolerance: Float,
    limit: ClosedRange<Float>? = nil
  ) -> Bool {
    let h = dt / 4
    for _ in 0..<4 {
      velocity += ((target - value) * stiffness - damping * velocity) * h
      value += velocity * h
      guard let limit else { continue }
      if value < limit.lowerBound {
        value = limit.lowerBound
        velocity *= -0.32
      } else if value > limit.upperBound {
        value = limit.upperBound
        velocity = min(0, velocity)
      }
    }
    if abs(velocity) + abs(target - value) > tolerance { return true }
    value = target
    velocity = 0
    return false
  }
}
