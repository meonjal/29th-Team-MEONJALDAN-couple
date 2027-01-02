#if canImport(UIKit)
  import SwiftUI
  import UIKit

  /// Observe a completed single tap without consuming SwiftUI controls or measuring drags.
  /// Capture the screen at touch down because an action can present a sheet before touch up.
  struct UTTapProbe: UIViewRepresentable {
    let enabled: Bool
    let variant: HomeVariant
    let measurement: UTMeasurement?
    let attribution: Attribution

    @MainActor final class Attribution {
      var pending: Sample?
      func mark(_ target: String) { pending?.target = target }
    }

    final class Sample {
      var target = "other"
    }

    func makeUIView(context: Context) -> Probe {
      let view = Probe()
      view.isUserInteractionEnabled = false
      return view
    }

    func updateUIView(_ view: Probe, context: Context) { view.config = self }
    static func dismantleUIView(_ view: Probe, coordinator: ()) { view.detach() }

    final class Probe: UIView, UIGestureRecognizerDelegate {
      var config: UTTapProbe?
      private var finish: (() -> Void)?
      private lazy var tap: UITapGestureRecognizer = {
        let recognizer = UITapGestureRecognizer(target: self, action: #selector(ended))
        recognizer.delegate = self
        recognizer.cancelsTouchesInView = false
        recognizer.delaysTouchesEnded = false
        return recognizer
      }()

      override func didMoveToWindow() {
        super.didMoveToWindow()
        detach()
        window?.addGestureRecognizer(tap)
      }

      func detach() { tap.view?.removeGestureRecognizer(tap) }

      func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
      ) -> Bool { true }

      func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch)
        -> Bool
      {
        guard let config, config.enabled, let measurement = config.measurement,
          measurement.result.order != nil, let window, touch.type == .direct
        else { return false }
        let point = touch.location(in: window)
        let size = window.bounds.size
        guard size.width > 0, size.height > 0 else { return false }
        let sample = Sample()
        config.attribution.pending = sample
        let now = ProcessInfo.processInfo.systemUptime
        finish = {
          measurement.tap(
            config.variant, x: Double(point.x / size.width),
            y: Double(point.y / size.height), target: sample.target, now: now)
        }
        return true
      }

      @objc private func ended() {
        guard tap.state == .ended, let finish else { return }
        self.finish = nil
        // The SwiftUI action labels the same sample during this event dispatch.
        Task { @MainActor in finish() }
      }
    }
  }
#else
  struct UTTapProbe {
    final class Attribution { func mark(_ target: String) {} }
  }
#endif
