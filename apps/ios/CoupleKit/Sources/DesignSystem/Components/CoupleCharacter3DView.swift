import SwiftUI

#if canImport(UIKit)
  import MetalKit
  import UIKit

  private final class CharacterModelBox {
    let model: Character3DModel
    init(_ model: Character3DModel) { self.model = model }
  }

  private final class CharacterModelLoader: @unchecked Sendable {
    static let shared = CharacterModelLoader()

    private static let maxResponseBytes = 10 * 1024 * 1024
    private let memoryCache = NSCache<NSURL, CharacterModelBox>()
    private let session: URLSession

    private init() {
      memoryCache.countLimit = 2
      let config = URLSessionConfiguration.default
      config.urlCache = URLCache(
        memoryCapacity: 0,
        diskCapacity: 50 * 1024 * 1024,
        diskPath: "couple_cdn_model_cache"
      )
      config.requestCachePolicy = .returnCacheDataElseLoad
      config.timeoutIntervalForRequest = 15
      session = URLSession(configuration: config)
    }

    /// 파싱과 털 생성은 무거워서 메인 스레드 밖에서 한다.
    func load(_ url: URL) async -> Character3DModel? {
      if let cached = memoryCache.object(forKey: url as NSURL) { return cached.model }
      guard let (data, response) = try? await session.data(from: url),
        let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
        data.count <= Self.maxResponseBytes
      else { return nil }

      let model = await Task.detached(priority: .userInitiated) {
        try? Character3DModel(data: data)
      }.value
      if let model { memoryCache.setObject(CharacterModelBox(model), forKey: url as NSURL) }
      return model
    }
  }

  /// 화면에 올리기 전에 끝내야 하는 준비물. 셰이더 컴파일이 오래 걸려 메인 스레드 밖에서 만든다.
  /// 만든 뒤에는 뷰 하나가 메인 스레드에서만 쓴다.
  private final class Character3DStage: @unchecked Sendable {
    let device: MTLDevice
    let commandQueue: MTLCommandQueue
    let scene: Character3DScene
    let renderer: Character3DRenderer

    private init?(model: Character3DModel) {
      let scene = Character3DScene(model: model)
      guard let device = MTLCreateSystemDefaultDevice(),
        let commandQueue = device.makeCommandQueue(),
        let renderer = Character3DRenderer(device: device, scene: scene)
      else { return nil }
      self.device = device
      self.commandQueue = commandQueue
      self.scene = scene
      self.renderer = renderer
    }

    static func prepare(_ model: Character3DModel) async -> Character3DStage? {
      await Task.detached(priority: .userInitiated) { Character3DStage(model: model) }.value
    }
  }

  /// 움직임이 있을 때만 그리는 투명 Metal 뷰.
  private final class Character3DMetalView: MTKView, MTKViewDelegate {
    /// 털은 1픽셀 선이라 해상도가 너무 높으면 가늘어 보인다.
    private static let maxPixelScale: CGFloat = 2.25
    private static let maxPixels: CGFloat = 940

    private let stage: Character3DStage
    private var scene: Character3DScene { stage.scene }
    private var onReady: (@MainActor () -> Void)?
    private var lastFrameTime: CFTimeInterval = 0

    init(stage: Character3DStage, onReady: @escaping @MainActor () -> Void) {
      self.stage = stage
      self.onReady = onReady
      super.init(frame: .zero, device: stage.device)

      colorPixelFormat = Character3DRenderer.colorFormat
      depthStencilPixelFormat = Character3DRenderer.depthFormat
      sampleCount = Character3DRenderer.sampleCount
      clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
      isOpaque = false
      backgroundColor = .clear
      autoResizeDrawable = false
      delegate = self
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("init(coder:)는 지원하지 않는다") }

    override func layoutSubviews() {
      super.layoutSubviews()
      let scale = min(Self.maxPixelScale, traitCollection.displayScale)
      let pixels = min(Self.maxPixels, (min(bounds.width, bounds.height) * scale).rounded())
      guard pixels > 0 else { return }
      drawableSize = CGSize(width: pixels, height: pixels)
      wake()
    }

    private func wake() {
      guard isPaused || lastFrameTime == 0 else { return }
      lastFrameTime = CACurrentMediaTime()
      isPaused = false
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
      guard let descriptor = currentRenderPassDescriptor,
        let drawable = currentDrawable,
        let commandBuffer = stage.commandQueue.makeCommandBuffer()
      else { return }

      let now = CACurrentMediaTime()
      let update = scene.advance(by: Float(now - lastFrameTime))
      lastFrameTime = now
      if update.blanketChanged { stage.renderer.updateBlanket(from: scene) }

      guard let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: descriptor) else {
        return
      }
      stage.renderer.draw(scene, with: encoder)
      encoder.endEncoding()
      commandBuffer.present(drawable)
      if let onReady {
        self.onReady = nil
        commandBuffer.addCompletedHandler { _ in Task { @MainActor in onReady() } }
      }
      commandBuffer.commit()
      isPaused = !update.needsNextFrame
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
      guard let point = position(touches) else { return }
      scene.touchBegan(x: point.x, y: point.y)
      wake()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
      guard let point = position(touches) else { return }
      scene.touchMoved(x: point.x, y: point.y)
      wake()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
      scene.touchEnded()
      wake()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
      touchesEnded(touches, with: event)
    }

    private func position(_ touches: Set<UITouch>) -> SIMD2<Float>? {
      guard let touch = touches.first, bounds.width > 0, bounds.height > 0 else { return nil }
      let point = touch.location(in: self)
      return [Float(point.x / bounds.width), Float(point.y / bounds.height)]
    }
  }

  private struct Character3DRepresentable: UIViewRepresentable {
    let stage: Character3DStage
    let onReady: @MainActor () -> Void

    func makeUIView(context: Context) -> Character3DMetalView {
      Character3DMetalView(stage: stage, onReady: onReady)
    }

    func updateUIView(_ uiView: Character3DMetalView, context: Context) {}
  }
#endif

/// 명세: packages/design-tokens/components/Character3DView.md
/// 3D 캐릭터를 네이티브로 그리고 귀·담요·베개 터치에 반응한다.
public struct CoupleCharacter3DView: View {
  private let assetKey: String
  private let onReady: @MainActor () -> Void

  public init(assetKey: String, onReady: @escaping @MainActor () -> Void = {}) {
    self.assetKey = assetKey
    self.onReady = onReady
  }

  #if canImport(UIKit)
    @State private var stage: Character3DStage?

    public var body: some View {
      ZStack {
        // 다운로드나 준비에 실패하면 onReady가 불리지 않아 호출처의 PNG가 그대로 남는다.
        if let stage {
          Character3DRepresentable(stage: stage, onReady: onReady)
            .id(ObjectIdentifier(stage))
        }
      }
      .task(id: assetKey) {
        stage = nil
        guard let url = CoupleRemoteAssets.modelUrl(for: assetKey),
          let model = await CharacterModelLoader.shared.load(url),
          let prepared = await Character3DStage.prepare(model),
          !Task.isCancelled
        else { return }
        stage = prepared
      }
    }
  #else
    public var body: some View { Color.clear }
  #endif
}
