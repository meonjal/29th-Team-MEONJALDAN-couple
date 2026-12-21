#if canImport(Metal)
  import Metal

  /// `Character3DScene`을 Metal로 그린다. 그림자 → 몸·담요 → 털 순서로 겹친다.
  final class Character3DRenderer {
    static let colorFormat = MTLPixelFormat.bgra8Unorm
    static let depthFormat = MTLPixelFormat.depth32Float
    static let sampleCount = 4

    private struct Uniforms {
      var right: SIMD4<Float>
      var up: SIMD4<Float>
      var eye: SIMD4<Float>
      var press: SIMD4<Float>
      var motion: SIMD4<Float>
      var extra: SIMD4<Float>
    }

    private let device: MTLDevice
    private let groundPipeline: MTLRenderPipelineState
    private let solidPipeline: MTLRenderPipelineState
    private let furPipeline: MTLRenderPipelineState
    private let ignoreDepth: MTLDepthStencilState
    private let writeDepth: MTLDepthStencilState
    private let testDepth: MTLDepthStencilState

    private let bodyVertices: MTLBuffer
    private let bodyIndices: MTLBuffer
    private let furVertices: MTLBuffer
    private let blanketIndices: MTLBuffer
    private var blanketVertices: MTLBuffer
    private let bodyIndexCount: Int
    private let blanketIndexCount: Int
    private let furVertexCount: Int

    init?(device: MTLDevice, scene: Character3DScene) {
      let model = scene.model
      let blanket = scene.blanket.mesh
      guard
        let library = try? device.makeLibrary(source: Character3DShaders.source, options: nil),
        let ground = Self.pipeline(device, library, "ground", blending: true),
        let solid = Self.pipeline(device, library, "character", blending: false),
        let fur = Self.pipeline(device, library, "character", blending: true),
        let ignoreDepth = Self.depthState(device, .always, write: false),
        let writeDepth = Self.depthState(device, .lessEqual, write: true),
        let testDepth = Self.depthState(device, .lessEqual, write: false),
        let bodyVertices = Self.buffer(device, model.mesh.vertices),
        let bodyIndices = Self.buffer(device, model.mesh.indices),
        let furVertices = Self.buffer(device, model.fur),
        let blanketVertices = Self.buffer(device, blanket.vertices),
        let blanketIndices = Self.buffer(device, blanket.indices)
      else { return nil }

      self.device = device
      groundPipeline = ground
      solidPipeline = solid
      furPipeline = fur
      self.ignoreDepth = ignoreDepth
      self.writeDepth = writeDepth
      self.testDepth = testDepth
      self.bodyVertices = bodyVertices
      self.bodyIndices = bodyIndices
      self.furVertices = furVertices
      self.blanketVertices = blanketVertices
      self.blanketIndices = blanketIndices
      bodyIndexCount = model.mesh.indices.count
      blanketIndexCount = blanket.indices.count
      furVertexCount = model.fur.count / Character3DVertex.floatCount
    }

    /// GPU가 읽고 있을 수 있는 이전 버퍼는 두고 새 버퍼로 교체한다.
    func updateBlanket(from scene: Character3DScene) {
      if let buffer = Self.buffer(device, scene.blanket.mesh.vertices) {
        blanketVertices = buffer
      }
    }

    func draw(_ scene: Character3DScene, with encoder: MTLRenderCommandEncoder) {
      let camera = scene.camera
      var uniforms = Uniforms(
        right: SIMD4(camera.right, 0),
        up: SIMD4(camera.up, 0),
        eye: SIMD4(camera.eye, camera.span),
        press: SIMD4(scene.pressPoint.x, scene.pressPoint.y, scene.pillow.value, scene.crossEye),
        motion: SIMD4(scene.ears[0].value, scene.ears[1].value, scene.gaze.x, scene.gaze.y),
        extra: SIMD4(scene.model.isCat ? 1 : 0, scene.tail.value, 0, 0)
      )
      let size = MemoryLayout<Uniforms>.stride
      encoder.setVertexBytes(&uniforms, length: size, index: 1)
      encoder.setFragmentBytes(&uniforms, length: size, index: 1)

      if camera.eye.z >= 0 {
        encoder.setRenderPipelineState(groundPipeline)
        encoder.setDepthStencilState(ignoreDepth)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
      }

      encoder.setRenderPipelineState(solidPipeline)
      encoder.setDepthStencilState(writeDepth)
      setHair(false, encoder)
      drawTriangles(encoder, bodyVertices, bodyIndices, bodyIndexCount)
      drawTriangles(encoder, blanketVertices, blanketIndices, blanketIndexCount)

      encoder.setRenderPipelineState(furPipeline)
      encoder.setDepthStencilState(testDepth)
      setHair(true, encoder)
      encoder.setVertexBuffer(furVertices, offset: 0, index: 0)
      encoder.drawPrimitives(type: .line, vertexStart: 0, vertexCount: furVertexCount)
    }

    private func setHair(_ enabled: Bool, _ encoder: MTLRenderCommandEncoder) {
      var flag: Int32 = enabled ? 1 : 0
      encoder.setVertexBytes(&flag, length: MemoryLayout<Int32>.size, index: 2)
      encoder.setFragmentBytes(&flag, length: MemoryLayout<Int32>.size, index: 2)
    }

    private func drawTriangles(
      _ encoder: MTLRenderCommandEncoder, _ vertices: MTLBuffer, _ indices: MTLBuffer, _ count: Int
    ) {
      encoder.setVertexBuffer(vertices, offset: 0, index: 0)
      encoder.drawIndexedPrimitives(
        type: .triangle, indexCount: count, indexType: .uint16, indexBuffer: indices,
        indexBufferOffset: 0)
    }

    private static func buffer<Element: BitwiseCopyable>(
      _ device: MTLDevice, _ values: [Element]
    ) -> MTLBuffer? {
      device.makeBuffer(
        bytes: values, length: MemoryLayout<Element>.stride * values.count,
        options: .storageModeShared)
    }

    private static func pipeline(
      _ device: MTLDevice, _ library: MTLLibrary, _ name: String, blending: Bool
    ) -> MTLRenderPipelineState? {
      let descriptor = MTLRenderPipelineDescriptor()
      descriptor.vertexFunction = library.makeFunction(name: "\(name)_vertex")
      descriptor.fragmentFunction = library.makeFunction(name: "\(name)_fragment")
      descriptor.rasterSampleCount = sampleCount
      descriptor.depthAttachmentPixelFormat = depthFormat
      let color = descriptor.colorAttachments[0]!
      color.pixelFormat = colorFormat
      // 결과는 미리 곱한 알파로 남아 투명 배경 위에 그대로 합성된다.
      color.isBlendingEnabled = blending
      color.sourceRGBBlendFactor = .sourceAlpha
      color.destinationRGBBlendFactor = .oneMinusSourceAlpha
      color.sourceAlphaBlendFactor = .one
      color.destinationAlphaBlendFactor = .oneMinusSourceAlpha
      return try? device.makeRenderPipelineState(descriptor: descriptor)
    }

    private static func depthState(
      _ device: MTLDevice, _ compare: MTLCompareFunction, write: Bool
    ) -> MTLDepthStencilState? {
      let descriptor = MTLDepthStencilDescriptor()
      descriptor.depthCompareFunction = compare
      descriptor.isDepthWriteEnabled = write
      return device.makeDepthStencilState(descriptor: descriptor)
    }
  }
#endif
