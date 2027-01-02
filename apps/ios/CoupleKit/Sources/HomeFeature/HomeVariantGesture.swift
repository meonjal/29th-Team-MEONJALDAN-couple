#if canImport(UIKit)
  import SwiftUI
  import UIKit

  /// A background probe keeps the scroll view, buttons and their normal hit testing intact.
  struct HomeVariantGesture: UIViewRepresentable {
    let isEnabled: Bool
    let onSwitch: () -> Void

    func makeUIView(context: Context) -> Probe {
      let view = Probe()
      view.isUserInteractionEnabled = false
      return view
    }

    func updateUIView(_ view: Probe, context: Context) {
      view.onSwitch = onSwitch
      view.press.isEnabled = isEnabled
    }

    static func dismantleUIView(_ view: Probe, coordinator: ()) {
      view.detach()
    }

    final class Probe: UIView, UIGestureRecognizerDelegate {
      var onSwitch: (() -> Void)?

      lazy var press: UILongPressGestureRecognizer = {
        let gesture = UILongPressGestureRecognizer(target: self, action: #selector(hold(_:)))
        gesture.numberOfTouchesRequired = 3
        gesture.minimumPressDuration = 0.6
        gesture.allowableMovement = 12
        gesture.delegate = self
        return gesture
      }()

      override func didMoveToWindow() {
        super.didMoveToWindow()
        detach()
        window?.addGestureRecognizer(press)
      }

      func detach() {
        press.view?.removeGestureRecognizer(press)
      }

      func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch)
        -> Bool
      {
        window != nil && bounds.contains(touch.location(in: self))
      }

      @objc private func hold(_ sender: UILongPressGestureRecognizer) {
        guard sender.state == .began, sender.numberOfTouches == 3 else { return }
        onSwitch?()
        UISelectionFeedbackGenerator().selectionChanged()
      }
    }
  }
#endif
