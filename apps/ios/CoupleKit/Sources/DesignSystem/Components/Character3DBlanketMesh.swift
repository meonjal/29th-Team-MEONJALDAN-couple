import Foundation

/// 담요 시뮬레이션 격자를 2배로 부드럽게 나눠 두께가 있는 메시로 만든다.
struct Character3DBlanketMesh {
  private static let columns = 161
  private static let rows = 63
  private static let count = columns * rows
  private static let rowFloats = columns * 3

  /// 가장자리 한 점과, 두께 방향을 계산할 안쪽 이웃의 간격.
  private struct Edge {
    let vertex: Int
    let inward: Int
  }

  private(set) var mesh: Character3DMesh
  private let edges: [Edge]
  private var surface = [Float](repeating: 0, count: count * 3)
  private var scratch = [Float](repeating: 0, count: count * 3)
  /// 몸에 맞춰 누르기 전의 두께 메시(위치·법선).
  private var shell: [Float]

  init(cloth: Character3DCloth) {
    edges = Self.makeEdges()
    let vertexCount = Self.count * 2 + edges.count * 4
    let floats = Character3DVertex.floatCount
    var vertices = [Float](repeating: 0, count: vertexCount * floats)

    func setProps(_ vertex: Int, column: Int, row: Int) {
      vertices[vertex * floats + 6] = Float(Character3DPart.blanket)
      vertices[vertex * floats + 7] = 1
      vertices[vertex * floats + 8] = Float(column) * 8.2 + 39
      vertices[vertex * floats + 9] = Float(row) * 5.97
    }
    for vertex in 0..<Self.count * 2 {
      let point = vertex % Self.count
      setProps(vertex, column: point % Self.columns, row: point / Self.columns)
    }
    for (order, edge) in edges.enumerated() {
      for layer in 0..<4 {
        setProps(
          Self.count * 2 + order * 4 + layer,
          column: edge.vertex % Self.columns, row: edge.vertex / Self.columns)
      }
    }

    shell = vertices
    mesh = Character3DMesh(vertices: vertices, indices: Self.makeIndices(edges))
    update(from: cloth)
  }

  mutating func update(from cloth: Character3DCloth) {
    subdivide(cloth.positions)
    smooth()
    buildShell()
    buildHem()
    fitToBody()
  }

  // MARK: - 토폴로지

  private static func makeEdges() -> [Edge] {
    var edges = (0..<columns).map { Edge(vertex: $0, inward: columns) }
    edges += (1..<rows).map { Edge(vertex: $0 * columns + columns - 1, inward: -1) }
    edges += (0...columns - 2).reversed().map {
      Edge(vertex: (rows - 1) * columns + $0, inward: -columns)
    }
    edges += (1...rows - 2).reversed().map { Edge(vertex: $0 * columns, inward: 1) }
    return edges
  }

  private static func makeIndices(_ edges: [Edge]) -> [UInt16] {
    var indices: [Int] = []
    for row in 1..<rows {
      for column in 1..<columns {
        let outer = row * columns + column
        // 안쪽 면은 목둘레와 밑단 근처만 보인다.
        for vertex in row <= 7 || row > 58 ? [outer, outer + count] : [outer] {
          indices += [
            vertex - columns - 1, vertex - columns, vertex,
            vertex - columns - 1, vertex, vertex - 1,
          ]
        }
      }
    }
    func hemVertex(_ order: Int, _ layer: Int) -> Int {
      switch layer {
      case 0: edges[order].vertex
      case 5: count + edges[order].vertex
      default: count * 2 + 4 * order + layer - 1
      }
    }
    for order in edges.indices {
      let next = (order + 1) % edges.count
      for layer in 0..<5 {
        indices += [
          hemVertex(order, layer), hemVertex(next, layer), hemVertex(next, layer + 1),
          hemVertex(order, layer), hemVertex(next, layer + 1), hemVertex(order, layer + 1),
        ]
      }
    }
    return indices.map(UInt16.init)
  }

  // MARK: - 갱신

  /// 4점 보간으로 격자를 가로·세로 2배로 늘린다.
  private mutating func subdivide(_ nodes: [Float]) {
    let stride = Self.rowFloats
    let nodeStride = Character3DCloth.columns * 3
    surface.withUnsafeMutableBufferPointer { out in
      for row in Swift.stride(from: 0, to: Self.rows, by: 2) {
        for column in Swift.stride(from: 0, to: Self.columns, by: 2) {
          for axis in 0..<3 {
            let from = row / 2 * nodeStride + column / 2 * 3 + axis
            let to = row * stride + column * 3 + axis
            out[to] = nodes[from]
            guard column < Self.columns - 1 else { continue }
            let before = nodes[column > 0 ? from - 3 : from]
            let after = nodes[column < Self.columns - 3 ? from + 6 : from + 3]
            out[to + 3] = (9 * nodes[from] + 9 * nodes[from + 3] - before - after) / 16
          }
        }
      }
      for row in Swift.stride(from: 1, to: Self.rows, by: 2) {
        for offset in 0..<stride {
          let i = row * stride + offset
          let before = out[row > 1 ? i - 3 * stride : i - stride]
          let after = out[row < Self.rows - 2 ? i + 3 * stride : i + stride]
          out[i] = (9 * out[i - stride] + 9 * out[i + stride] - before - after) / 16
        }
      }
    }
  }

  private mutating func smooth() {
    let stride = Self.rowFloats
    for _ in 0..<3 {
      surface.withUnsafeBufferPointer { source in
        scratch.withUnsafeMutableBufferPointer { out in
          for row in 0..<Self.rows {
            for column in 0..<Self.columns {
              let start = row * stride + column * 3
              for i in start..<start + 3 {
                let left = source[column > 0 ? i - 3 : i]
                let right = source[column < Self.columns - 1 ? i + 3 : i]
                let up = source[row > 0 ? i - stride : i]
                let down = source[row < Self.rows - 1 ? i + stride : i]
                out[i] = 0.48 * source[i] + 0.13 * (left + right + up + down)
              }
            }
          }
        }
      }
      swap(&surface, &scratch)
    }
    // 한 바퀴 돈 이음새를 붙인다.
    for row in 0..<Self.rows {
      let first = row * stride
      let last = first + stride - 3
      for axis in 0..<3 {
        let middle = (surface[first + axis] + surface[last + axis]) * 0.5
        surface[first + axis] = middle
        surface[last + axis] = middle
      }
    }
  }

  private static func thickness(row: Int) -> Float {
    let collar = max(0, 1 - Float(row) / 7)
    let hem = max(0, 1 - Float(rows - 1 - row) / 4)
    return 6.45 * collar * collar + 3.5 * hem * hem
  }

  private mutating func buildShell() {
    let stride = Self.rowFloats
    let floats = Character3DVertex.floatCount
    surface.withUnsafeBufferPointer { mesh in
      shell.withUnsafeMutableBufferPointer { out in
        for row in 0..<Self.rows {
          let width = Self.thickness(row: row)
          for column in 0..<Self.columns {
            let vertex = row * Self.columns + column
            let i = vertex * 3
            let left = column > 0 ? i - 3 : i + stride - 6
            let right = column < Self.columns - 1 ? i + 3 : i - stride + 6
            let up = row > 0 ? i - stride : i
            let down = row < Self.rows - 1 ? i + stride : i
            let normal = Self.cross(
              (
                mesh[right] - mesh[left], mesh[right + 1] - mesh[left + 1],
                mesh[right + 2] - mesh[left + 2]
              ),
              (
                mesh[down] - mesh[up], mesh[down + 1] - mesh[up + 1],
                mesh[down + 2] - mesh[up + 2]
              )
            )
            for side in 0..<2 {
              let to = floats * (vertex + side * Self.count)
              let sign: Float = side == 1 ? 1 : -1
              out[to] = mesh[i] + normal.0 * sign * width
              out[to + 1] = mesh[i + 1] + normal.1 * sign * width
              out[to + 2] = max(1, mesh[i + 2] + normal.2 * sign * width - 2)
              out[to + 3] = normal.0 * sign
              out[to + 4] = normal.1 * sign
              out[to + 5] = normal.2 * sign
            }
          }
        }
      }
    }
  }

  private static func cross(_ a: (Float, Float, Float), _ b: (Float, Float, Float))
    -> (Float, Float, Float)
  {
    let x = a.1 * b.2 - a.2 * b.1
    let y = a.2 * b.0 - a.0 * b.2
    let z = a.0 * b.1 - a.1 * b.0
    let scale = 1 / (x * x + y * y + z * z + 0.00001).squareRoot()
    return (x * scale, y * scale, z * scale)
  }

  /// 바깥면과 안쪽면을 둥근 단면으로 잇는다.
  private mutating func buildHem() {
    let floats = Character3DVertex.floatCount
    for (order, edge) in edges.enumerated() {
      let width = Self.thickness(row: edge.vertex / Self.columns)
      let isSeam = abs(edge.inward) == 1
      let from = edge.vertex * 3
      let inner = (edge.vertex + edge.inward) * 3
      let outward = (0..<3).map { surface[from + $0] - surface[inner + $0] }
      let scale =
        1
        / (outward[0] * outward[0] + outward[1] * outward[1] + outward[2] * outward[2] + 0.001)
        .squareRoot()
      for layer in 0..<4 {
        let to = floats * (Self.count * 2 + order * 4 + layer)
        let angle = Float(layer + 1) * .pi / 5
        for axis in 0..<3 {
          let normal =
            cos(angle) * shell[edge.vertex * floats + 3 + axis]
            + sin(angle) * scale * outward[axis]
          shell[to + 3 + axis] = normal
          shell[to + axis] = surface[from + axis] + (isSeam ? 0 : normal * width)
        }
        shell[to + 2] = max(1, shell[to + 2])
      }
    }
  }

  /// 앞판은 베개와 발 뒤로 밀어 넣고, 목둘레는 턱 밑으로 모은다.
  private mutating func fitToBody() {
    shell.withUnsafeBufferPointer { source in
      mesh.vertices.withUnsafeMutableBufferPointer { out in
        for i in Swift.stride(from: 0, to: out.count, by: Character3DVertex.floatCount) {
          let (x, y, z) = (source[i], source[i + 1], source[i + 2])
          var outY = y
          var outZ = z
          if y < 0 {
            let side = abs(x)
            let tuck = (1 - smoothstep(139, 201, side)) * (1 - smoothstep(148, 225, z))
            outY += max(0, -y - 118) * tuck
            outZ +=
              smoothstep(178, 218, z) * (13 - 5 * smoothstep(90, 150, side))
              * (1 - smoothstep(-150, -65, y))
          }
          let crown = smoothstep(165, 213, z) * smoothstep(-139, 15, y)
          out[i] = x * (1 - 0.141 * crown)
          out[i + 1] = outY * (1 - 0.194 * crown)
          outZ += 25 * crown
          out[i + 2] = max(0.35, outZ - 9 * (1 - smoothstep(12, 42, z)))
          for axis in 3..<6 { out[i + axis] = source[i + axis] }
        }
      }
    }
  }
}

private func smoothstep(_ low: Float, _ high: Float, _ x: Float) -> Float {
  let t = ((x - low) / (high - low)).clamped(to: 0...1)
  return t * t * (3 - 2 * t)
}
