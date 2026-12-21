import Foundation
import Testing

@testable import DesignSystem

struct Character3DModelTests {
  /// 한 변 40인 삼각형 하나로 된 모델 파일.
  static func file(part: UInt8 = 1, isCat: Bool = false, version: UInt32 = 1) -> Data {
    var mesh = Data()
    mesh.append(littleEndian: UInt32(3))
    mesh.append(littleEndian: UInt32(3))
    for point: [Int16] in [[0, 0, 0], [40, 0, 0], [0, 0, 40]] {
      for value in point { mesh.append(littleEndian: value * 48) }
      mesh.append(contentsOf: [0, UInt8(bitPattern: -127), 0, part, 128, 0])
    }
    for index: UInt16 in 0..<3 { mesh.append(littleEndian: index) }

    let cloth = Data(count: Character3DCloth.nodeCount * 6)
    var file = Data("KDCM".utf8)
    for value in [version, isCat ? 1 : 0, UInt32(mesh.count), UInt32(cloth.count)] {
      file.append(littleEndian: value)
    }
    return file + mesh + cloth
  }

  @Test func 모델_파일을_정점과_담요로_해석한다() throws {
    let model = try Character3DModel(data: Self.file(part: 11, isCat: true))
    #expect(model.isCat)
    #expect(model.mesh.indices == [0, 1, 2])
    #expect(Array(model.mesh.vertices[10..<18]) == [40, 0, 0, 0, -1, 0, 11, 128 / 255])
    #expect(model.clothSeed.count == Character3DCloth.nodeCount * 3)
    #expect(model.fur.isEmpty, "눈 흰자에는 털이 없다")
  }

  @Test func 손상된_파일은_거부한다() {
    #expect(throws: Character3DModelError.invalidHeader) {
      try Character3DModel(data: Data("KDCM".utf8))
    }
    #expect(throws: Character3DModelError.invalidHeader) {
      try Character3DModel(data: Self.file().dropLast())
    }
    #expect(throws: Character3DModelError.unsupportedVersion) {
      try Character3DModel(data: Self.file(version: 2))
    }
  }

  @Test func 털은_원본과_같은_위치에_심는다() {
    var vertices: [Float] = []
    for (x, z, shade) in [(0, 0, 0.5), (40, 0, 0.5), (0, 40, 1)] as [(Float, Float, Float)] {
      vertices += [x, 0, z, 0, -1, 0, 1, shade, 0, 0]
    }
    let fur = Character3DModel.growFur(
      on: Character3DMesh(vertices: vertices, indices: [0, 1, 2]), density: 0.098)
    #expect(fur.count / 20 == 78)
    let expected: [Float] = [16.10004, 0, 15.22671, 0, -1, 0, 1, 0.69033, 0.26005, 0]
    let tip: [Float] = [15.78688, -3.05054, 15.35631]
    for (a, b) in zip(fur, expected + tip) { #expect(abs(a - b) < 0.0001) }
  }
}

extension Data {
  fileprivate mutating func append<Value: FixedWidthInteger>(littleEndian value: Value) {
    Swift.withUnsafeBytes(of: value.littleEndian) { append(contentsOf: $0) }
  }
}
