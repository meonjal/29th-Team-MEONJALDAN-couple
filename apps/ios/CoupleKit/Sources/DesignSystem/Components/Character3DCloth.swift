import Foundation

/// 담요 천 시뮬레이션. 81×32 격자를 거리 제약으로 묶고 몸·팔·다리·바닥과 충돌시킨다.
final class Character3DCloth {
  static let columns = 81
  static let rows = 32
  static let nodeCount = columns * rows

  private struct Link {
    let a: Int
    let b: Int
    let length: Float
    let stiffness: Float
  }

  private enum Contact {
    case none
    case body
    case floor

    var damping: Float {
      switch self {
      case .none: 0.961
      case .body: 0.85
      case .floor: 0.46
      }
    }
  }

  private struct Grab {
    struct Node {
      let index: Int
      let radiusOffset: Float
      let heightOffset: Float
      let weight: Float
    }

    let node: Int
    let radius: Float
    let height: Float
    var targetRadius: Float
    var targetHeight: Float
    let patch: [Node]
  }

  private static let slope: Float = 1.15
  private static let floorHeight: Float = 8
  private static let solverPasses = 7
  private static let settleSteps = 9
  private static let maxFreeSteps = 122

  private(set) var positions: [Float]
  private(set) var isBusy = false

  private let isCat: Bool
  private let restPositions: [Float]
  private var previous: [Float]
  private let links: [Link]
  private let directionX: [Float]
  private let directionY: [Float]
  private let isPinned: [Bool]
  private var radius = [Float](repeating: 0, count: nodeCount)
  private var minRadius = [Float](repeating: 0, count: nodeCount)
  private var contact = [Contact](repeating: .none, count: nodeCount)
  private var grabbed: Grab?
  private var stepCount = 0
  private var stillCount = 0

  init(seed: [Float], isCat: Bool) {
    precondition(seed.count == Self.nodeCount * 3)
    self.isCat = isCat
    positions = seed
    previous = seed
    restPositions = seed
    let angles = (0..<Self.columns).map { Double.pi * 2 * Double($0 % 80) / 80 }
    directionX = angles.map { Float(sin($0)) }
    directionY = angles.map { Float(-cos($0)) }
    // 목둘레 두 줄과 이음새는 고정한다.
    isPinned = (0..<Self.nodeCount).map {
      let column = $0 % Self.columns
      return $0 < Self.columns * 2 || column == 0 || column == Self.columns - 1
    }
    links = Self.makeLinks(seed)
    resolveCollisions()
    previous = positions
  }

  /// 노드를 잡는다. 고정된 노드는 잡을 수 없다.
  func grab(node: Int) -> Bool {
    guard !isPinned[node] else { return false }
    let origin = node * 3
    let height = positions[origin + 2]
    var patch: [Grab.Node] = []
    for index in 0..<Self.nodeCount where !isPinned[index] {
      guard abs(index % Self.columns - node % Self.columns) <= 3,
        abs(index - node) <= 5 * Self.columns
      else { continue }
      let i = index * 3
      let distance = length(
        positions[i] - positions[origin],
        positions[i + 1] - positions[origin + 1],
        positions[i + 2] - height
      )
      guard distance < 81 else { continue }
      let falloff = 1 - distance / 83
      patch.append(
        .init(
          index: index,
          radiusOffset: radius[index] - radius[node],
          heightOffset: positions[i + 2] - height,
          weight: 0.89 * falloff * falloff
        ))
    }
    grabbed = Grab(
      node: node,
      radius: radius[node],
      height: height,
      targetRadius: radius[node] + 4,
      targetHeight: height + 12,
      patch: patch
    )
    isBusy = true
    stepCount = 0
    stillCount = 0
    return true
  }

  func move(outward: Float, upward: Float) {
    guard var grab = grabbed else { return }
    grab.targetRadius = min(
      max(grab.radius + outward + max(0, upward) * 0.24, max(145, grab.radius - 64)), 344)
    grab.targetHeight = min(
      max(grab.height + upward, Self.floorHeight), min(grab.height + 163, 233))
    grabbed = grab
  }

  func drop() {
    grabbed = nil
    stepCount = 0
    stillCount = 0
  }

  func step() {
    guard isBusy else { return }
    integrate()

    var target: (radius: Float, height: Float)?
    if let grabbed {
      let currentRadius = radius[grabbed.node]
      let currentHeight = positions[grabbed.node * 3 + 2]
      target = (
        currentRadius + (grabbed.targetRadius - currentRadius).clamped(to: -11...11),
        currentHeight + (grabbed.targetHeight - currentHeight).clamped(to: -10...10)
      )
    }
    for pass in 0..<Self.solverPasses {
      if let grabbed, let target {
        pull(grabbed, radius: target.radius, height: target.height)
      }
      solveLinks(reversed: (pass + stepCount) % 2 == 1)
      resolveCollisions()
    }
    updateSettling()
  }

  private func reset() {
    positions = restPositions
    grabbed = nil
    isBusy = false
    resolveCollisions()
    previous = positions
  }

  private func integrate() {
    for node in Self.columns * 2..<Self.nodeCount where !isPinned[node] {
      let damping = contact[node].damping
      for i in node * 3..<node * 3 + 3 {
        let current = positions[i]
        positions[i] += ((current - previous[i]) * damping).clamped(to: -5.4...5.4)
        previous[i] = current
      }
      positions[node * 3 + 2] -= 0.54
    }
  }

  private func pull(_ grab: Grab, radius: Float, height: Float) {
    for node in grab.patch {
      let i = node.index * 3
      let column = node.index % Self.columns
      let reach = radius + node.radiusOffset
      positions[i] += (reach * directionX[column] - positions[i]) * node.weight
      positions[i + 1] += (reach * directionY[column] - positions[i + 1]) * node.weight
      positions[i + 2] += (height + node.heightOffset - positions[i + 2]) * node.weight
    }
  }

  private func updateSettling() {
    var energy: Float = 0
    for i in positions.indices {
      let delta = positions[i] - previous[i]
      energy += delta * delta
    }
    guard energy.isFinite else {
      reset()
      return
    }
    stepCount += 1
    stillCount = energy / Float(Self.nodeCount) < 0.022 ? stillCount + 1 : 0
    if grabbed == nil, stillCount > Self.settleSteps || stepCount > Self.maxFreeSteps {
      isBusy = false
      previous = positions
    }
  }

  // MARK: - 거리 제약

  private static func makeLinks(_ seed: [Float]) -> [Link] {
    var links: [Link] = []
    func join(_ a: Int, _ b: Int, _ stiffness: Float) {
      let rest = length(
        seed[a * 3] - seed[b * 3],
        seed[a * 3 + 1] - seed[b * 3 + 1],
        seed[a * 3 + 2] - seed[b * 3 + 2]
      )
      links.append(Link(a: a, b: b, length: rest, stiffness: stiffness))
    }
    for node in 0..<nodeCount {
      let column = node % columns
      let row = node / columns
      if column > 0 { join(node, node - 1, 0.91) }
      if row > 0 { join(node, node - columns, 0.97) }
      if row > 0, column > 0 {
        join(node, node - columns - 1, 0.46)
        join(node - columns, node - 1, 0.46)
      }
      if column > 1 { join(node, node - 2, 0.16) }
      if row > 1 { join(node, node - 2 * columns, 0.28) }
      if row > 2 { join(node, node - 3 * columns, 0.055) }
    }
    return links
  }

  private func solveLinks(reversed: Bool) {
    let count = links.count
    positions.withUnsafeMutableBufferPointer { p in
      for order in 0..<count {
        let link = links[reversed ? count - 1 - order : order]
        let weightA: Float = isPinned[link.a] ? 0 : 1
        let weightB: Float = isPinned[link.b] ? 0 : 1
        let total = weightA + weightB
        if total == 0 { continue }
        let a = link.a * 3
        let b = link.b * 3
        let x = p[a] - p[b]
        let y = p[a + 1] - p[b + 1]
        let z = p[a + 2] - p[b + 2]
        let distance = (x * x + y * y + z * z + 1e-8).squareRoot()
        let correction = link.stiffness * (1 - link.length / distance) / total
        p[a] -= weightA * x * correction
        p[a + 1] -= weightA * y * correction
        p[a + 2] -= weightA * z * correction
        p[b] += weightB * x * correction
        p[b + 1] += weightB * y * correction
        p[b + 2] += weightB * z * correction
      }
    }
  }

  // MARK: - 충돌

  private func resolveCollisions() {
    pushOutOfBody()
    separateNeighborRows()
    stackColumns()
    for node in 0..<Self.nodeCount where !isPinned[node] {
      let column = node % Self.columns
      positions[node * 3] = radius[node] * directionX[column]
      positions[node * 3 + 1] = radius[node] * directionY[column]
    }
  }

  private func pushOutOfBody() {
    for node in 0..<Self.nodeCount {
      let i = node * 3
      let column = node % Self.columns
      let dirX = directionX[column]
      let dirY = directionY[column]
      var r = positions[i] * dirX + positions[i + 1] * dirY
      let z = max(Self.floorHeight, positions[i + 2])
      contact[node] = z <= Self.floorHeight + 0.1 ? .floor : .none

      let upper = 171 * ellipse((z - 332) / 147)
      let belly = 166 * ellipse((z - 107) / 138)
      var limit = max(upper, belly, 129) / (dirX * dirX + dirY * dirY * 1.26).squareRoot()

      let side: Float = dirX < 0 ? -1 : 1
      // 팔은 천을 바깥으로 밀어낸다.
      if let arm = section(x: 144 * side, y: -104, z: 149, size: 56, dirX, dirY, height: z) {
        limit = max(limit, arm.near + arm.half)
      }
      // 다리는 천이 앞을 덮지 않도록 안쪽에 둔다.
      let legSize: Float = isCat ? 56 : 62
      if let leg = section(x: 151 * side, y: -180, z: 52, size: legSize, dirX, dirY, height: z),
        leg.near > 0
      {
        r = min(r, max(limit, leg.near - leg.half))
      }

      if r < limit {
        r = limit
        contact[node] = .body
      }
      if !isPinned[node] {
        positions[i] = r * dirX
        positions[i + 1] = r * dirY
        positions[i + 2] = z
      }
      radius[node] = positions[i] * dirX + positions[i + 1] * dirY
      minRadius[node] = limit
    }
  }

  /// 팔다리 구(球)를 각도 단면으로 잘랐을 때의 중심 거리와 반폭.
  private func section(
    x: Float, y: Float, z: Float, size: Float, _ dirX: Float, _ dirY: Float, height: Float
  ) -> (near: Float, half: Float)? {
    let across = x * dirY - y * dirX
    let dz = height - z
    let depth = size * size - across * across - dz * dz
    guard depth > 0 else { return nil }
    return (x * dirX + y * dirY, depth.squareRoot())
  }

  /// 위아래로 이웃한 줄이 서로 뚫고 지나가지 않게 벌린다.
  private func separateNeighborRows() {
    for pass in 0..<2 {
      for order in Self.columns..<Self.nodeCount {
        let node = pass == 1 ? Self.nodeCount - 1 + Self.columns - order : order
        let above = node - Self.columns
        let weight: Float = isPinned[node] ? 0 : 1
        let weightAbove: Float = isPinned[above] ? 0 : 1
        guard weight + weightAbove > 0 else { continue }

        let zNode = node * 3 + 2
        let zAbove = above * 3 + 2
        let gap =
          radius[node] - radius[above] + Self.slope * (positions[zAbove] - positions[zNode])
        let need = 6.15 - gap
        guard need > 0 else { continue }

        let share = need * weight / (weight + weightAbove)
        let shareAbove = need - share
        let sink = min(max(0, positions[zNode] - Self.floorHeight), share * 0.495)
        positions[zNode] -= sink
        radius[node] += share - sink * Self.slope
        let shrink = min(max(0, radius[above] - minRadius[above]), shareAbove * 0.44)
        radius[above] -= shrink
        positions[zAbove] += (shareAbove - shrink) / Self.slope
      }
    }
  }

  /// 한 열 전체를 단조 회귀로 정렬해 여러 겹 쌓인 접촉을 한 번에 푼다.
  private func stackColumns() {
    let gap: Float = 6.4
    var levels = [Float](repeating: 0, count: Self.rows)
    var sizes = [Int](repeating: 0, count: Self.rows)

    for column in 0..<Self.columns {
      var last = -1
      for row in 2..<Self.rows {
        let node = row * Self.columns + column
        last += 1
        levels[last] =
          radius[node] - Self.slope * positions[3 * node + 2] - gap * Float(row)
        sizes[last] = 1
        while last > 0, levels[last - 1] > levels[last] {
          let size = sizes[last - 1] + sizes[last]
          levels[last - 1] =
            (levels[last - 1] * Float(sizes[last - 1]) + levels[last] * Float(sizes[last]))
            / Float(size)
          last -= 1
          sizes[last] = size
        }
      }

      let collar = Self.columns + column
      let minimum = radius[collar] - Self.slope * positions[3 * collar + 2] - gap
      var row = 2
      for block in 0...last {
        let level = max(minimum, levels[block])
        for _ in 0..<sizes[block] {
          let node = row * Self.columns + column
          let z = 3 * node + 2
          let delta = level + Float(row) * gap + Self.slope * positions[z] - radius[node]
          let push = max(
            minRadius[node] - radius[node],
            delta * 0.43,
            delta - Self.slope * (positions[z] - Self.floorHeight)
          )
          radius[node] += push
          positions[z] += (push - delta) / Self.slope
          row += 1
        }
      }
    }
  }
}

private func length(_ x: Float, _ y: Float, _ z: Float) -> Float {
  (x * x + y * y + z * z).squareRoot()
}

private func ellipse(_ t: Float) -> Float {
  max(0, 1 - t * t).squareRoot()
}

extension Float {
  func clamped(to range: ClosedRange<Float>) -> Float {
    Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
  }
}
