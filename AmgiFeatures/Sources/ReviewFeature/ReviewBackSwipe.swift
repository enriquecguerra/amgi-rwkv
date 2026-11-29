#if canImport(UIKit)
import SwiftUI
import UIKit

/// An edge gesture owns only the horizontal displacement. The host decides
/// which page should move and leaves the page underneath in its original layout.
struct ReviewEdgePan: UIGestureRecognizerRepresentable {
    let edge: UIRectEdge
    let isEnabled: Bool
    let onProgress: (CGFloat, Bool) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UIScreenEdgePanGestureRecognizer {
        let gesture = UIScreenEdgePanGestureRecognizer()
        gesture.edges = edge
        gesture.maximumNumberOfTouches = 1
        gesture.delegate = context.coordinator
        gesture.isEnabled = isEnabled
        return gesture
    }

    func updateUIGestureRecognizer(_ gesture: UIScreenEdgePanGestureRecognizer, context: Context) {
        gesture.isEnabled = isEnabled
    }

    func handleUIGestureRecognizerAction(_ gesture: UIScreenEdgePanGestureRecognizer, context: Context) {
        guard let view = gesture.view else { return }
        let direction: CGFloat = edge == .right ? -1 : 1
        let width = max(view.bounds.width, 1)
        let coordinateView: UIView = view.window ?? view
        let x = gesture.translation(in: coordinateView).x
        let progress = min(1, max(0, direction * x / width))
        switch gesture.state {
        case .began, .changed:
            onProgress(progress, false)
        case .ended:
            let projected = progress + direction * gesture.velocity(in: coordinateView).x * 0.18 / width
            onProgress(projected >= 0.5 ? 1 : 0, true)
        case .cancelled, .failed:
            onProgress(0, true)
        default:
            break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
            guard let edgePan = gesture as? UIScreenEdgePanGestureRecognizer else { return false }
            let speed = edgePan.velocity(in: edgePan.view)
            return (edgePan.edges == .right ? -speed.x : speed.x) > abs(speed.y)
        }
    }
}
#endif
