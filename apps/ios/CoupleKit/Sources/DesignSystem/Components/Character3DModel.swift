import Foundation

/// 셰이더와 공유하는 부위 번호. 원본 3D 메시의 정점 데이터에 들어 있다.
enum Character3DPart {
  static let head = 1
  static let ear = 4
  static let innerEar = 5
  static let tail = 10
  static let pupil = 12
  static let nose = 13
  static let pillow = 15
  static let star = 16
  static let blanket = 17
}

/// 정점 버퍼 레이아웃: 위치(3) · 법선(3) · 부위, 음영, 보조 좌표 2개(4)
enum Character3DVertex {
  static let floatCount = 10
}

struct Character3DMesh: Sendable, Equatable {
  var vertices: [Float]
  var indices: [UInt16]
}

enum Character3DModelError: Error, Equatable {
  case invalidHeader
  case unsupportedVersion
  case invalidGeometry
}

/// `tools/scripts/pack-character-model.mjs`가 만드는 `model.bin`을 해석한 결과.
struct Character3DModel: Sendable {
  let isCat: Bool
  var mesh: Character3DMesh
  let clothSeed: [Float]
  /// 털 한 올 = 정점 2개(뿌리, 끝)
  let fur: [Float]

  private static let magic: [UInt8] = Array("KDCM".utf8)
  private static let headerSize = 20
  private static let packedVertexSize = 12
  private static let furDensity = 0.098

  init(data: Data) throws {
    let bytes = [UInt8](data)
    guard bytes.count >= Self.headerSize, Array(bytes[0..<4]) == Self.magic else {
      throw Character3DModelError.invalidHeader
    }
    guard bytes.uint32(at: 4) == 1 else { throw Character3DModelError.unsupportedVersion }

    let meshSize = Int(bytes.uint32(at: 12))
    let clothSize = Int(bytes.uint32(at: 16))
    guard bytes.count == Self.headerSize + meshSize + clothSize,
      clothSize == Character3DCloth.nodeCount * 3 * 2
    else {
      throw Character3DModelError.invalidHeader
    }

    isCat = bytes.uint32(at: 8) == 1
    mesh = try Self.parseMesh(bytes, offset: Self.headerSize, size: meshSize)
    let clothOffset = Self.headerSize + meshSize
    clothSeed = (0..<Character3DCloth.nodeCount * 3).map {
      Float(bytes.int16(at: clothOffset + $0 * 2)) / 32
    }
    fur = Self.growFur(on: mesh, density: Self.furDensity)
  }

  private static func parseMesh(_ bytes: [UInt8], offset: Int, size: Int) throws
    -> Character3DMesh
  {
    guard size >= 8 else { throw Character3DModelError.invalidGeometry }
    let vertexCount = Int(bytes.uint32(at: offset))
    let indexOffset = 8 + vertexCount * packedVertexSize
    guard vertexCount > 0, indexOffset < size, (size - indexOffset) % 6 == 0 else {
      throw Character3DModelError.invalidGeometry
    }

    var vertices = [Float](repeating: 0, count: vertexCount * Character3DVertex.floatCount)
    var pupilRow = 0
    for vertex in 0..<vertexCount {
      let out = vertex * Character3DVertex.floatCount
      let packed = offset + 8 + vertex * packedVertexSize
      for axis in 0..<3 {
        vertices[out + axis] = Float(bytes.int16(at: packed + axis * 2)) / 48
        vertices[out + 3 + axis] = Float(Int8(bitPattern: bytes[packed + 6 + axis])) / 127
      }
      let part = Int(bytes[packed + 9])
      vertices[out + 6] = Float(part)
      vertices[out + 7] = Float(bytes[packed + 10]) / 255
      if part == Character3DPart.pupil {
        // 눈동자는 9행 띠 메시라서 행 위치(0~1)를 셰이더에 넘긴다.
        vertices[out + 8] = Float(pupilRow % 9) / 8
        pupilRow += 1
      }
    }

    let indices = (0..<(size - indexOffset) / 2).map {
      UInt16(bitPattern: bytes.int16(at: offset + indexOffset + $0 * 2))
    }
    guard indices.allSatisfy({ Int($0) < vertexCount }) else {
      throw Character3DModelError.invalidGeometry
    }
    return Character3DMesh(vertices: vertices, indices: indices)
  }

  /// 삼각형 넓이에 비례해 털을 심는다. 시드가 고정돼 있어 결과는 항상 같다.
  static func growFur(on mesh: Character3DMesh, density: Double) -> [Float] {
    var seed: UInt32 = 7366
    func random() -> Double {
      seed = 1_664_525 &* seed &+ 1_013_904_223
      return Double(seed) / 4_294_967_296
    }

    let stride = Character3DVertex.floatCount
    let vertices = mesh.vertices
    var fur: [Float] = []
    var strand = [Float](repeating: 0, count: stride * 2)

    for triangle in Swift.stride(from: 0, to: mesh.indices.count, by: 3) {
      let a = Int(mesh.indices[triangle]) * stride
      let b = Int(mesh.indices[triangle + 1]) * stride
      let c = Int(mesh.indices[triangle + 2]) * stride
      let part = Int(vertices[a + 6])
      guard hasFur(part) else { continue }

      func edge(_ to: Int, _ axis: Int) -> Double {
        Double(vertices[to + axis]) - Double(vertices[a + axis])
      }
      let (x, y, z) = (edge(b, 0), edge(b, 1), edge(b, 2))
      let (u, v, w) = (edge(c, 0), edge(c, 1), edge(c, 2))
      let (nx, ny, nz) = (y * w - z * v, z * u - x * w, x * v - y * u)
      let area = (nx * nx + ny * ny + nz * nz).squareRoot() * 0.5

      for _ in 0..<Int(area * density + random()) {
        var s = random()
        var t = random()
        if s + t > 1 { (s, t) = (1 - s, 1 - t) }
        for field in 0..<8 {
          strand[field] = Float(
            Double(vertices[a + field]) * (1 - s - t) + Double(vertices[b + field]) * s
              + Double(vertices[c + field]) * t)
        }
        if part == Character3DPart.head, isEyeArea(x: strand[0], y: strand[1], z: strand[2]) {
          continue
        }

        let length = furLength(part) * (0.33 + random() * 0.64 + random() * 0.16)
        strand[6] = Float(part)
        strand[8] = Float(random())
        strand[9] = 0
        for field in 0..<stride { strand[stride + field] = strand[field] }
        for axis in 0..<3 {
          let droop = axis == 2 ? 0.17 : 0
          let direction = Double(strand[3 + axis]) + (random() - 0.5) * 1.16 - droop
          strand[stride + axis] += Float(length * direction)
        }
        strand[stride * 2 - 1] = 1
        fur.append(contentsOf: strand)
      }
    }
    return fur
  }

  private static func hasFur(_ part: Int) -> Bool {
    switch part {
    case 2, 9, Character3DPart.innerEar, 11...13: false
    default: true
    }
  }

  private static func furLength(_ part: Int) -> Double {
    switch part {
    case Character3DPart.ear: 3.8
    case 3, 14: 1.8
    case Character3DPart.pillow: 2.6
    default: 3.1
    }
  }

  private static func isEyeArea(x: Float, y: Float, z: Float) -> Bool {
    y < 0 && abs(abs(x) - 58) < 41 && abs(z - 318) < 16
  }
}

extension [UInt8] {
  fileprivate func uint32(at offset: Int) -> UInt32 {
    (0..<4).reduce(0) { $0 | UInt32(self[offset + $1]) << UInt32($1 * 8) }
  }

  fileprivate func int16(at offset: Int) -> Int16 {
    Int16(bitPattern: UInt16(self[offset]) | UInt16(self[offset + 1]) << 8)
  }
}
