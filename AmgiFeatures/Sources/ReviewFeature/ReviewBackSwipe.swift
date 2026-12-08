#if canImport(UIKit)
import SwiftUI
import UIKit

/// An edge gesture owns only the horizontal displacement. The host decides
/// which page should move and leaves the page underneath in its original layout.
@available(iOS 18, *)
struct ReviewEdgePan: UIGestureRecognizerRepresentable {
    let edge: UIRectEdge
    let isEnabled: Bool
    let onProgress: (CGFloat, Bool) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator(edge: edge)
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let gesture = UIPanGestureRecognizer()
        gesture.minimumNumberOfTouches = 1
        gesture.cancelsTouchesInView = true
        gesture.maximumNumberOfTouches = 1
        gesture.delegate = context.coordinator
        gesture.isEnabled = isEnabled
        return gesture
    }

    func updateUIGestureRecognizer(_ gesture: UIPanGestureRecognizer, context: Context) {
        gesture.isEnabled = isEnabled
    }

    func handleUIGestureRecognizerAction(_ gesture: UIPanGestureRecognizer, context: Context) {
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
        private let edge: UIRectEdge
        private let edgeBand: CGFloat = 32

        init(edge: UIRectEdge) {
            self.edge = edge
        }

        func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard let view = gesture.view else { return false }
            let point = touch.location(in: view)
            let distance = edge == .right ? view.bounds.maxX - point.x : point.x - view.bounds.minX
            return distance >= 0 && distance <= edgeBand
        }

        func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
            guard let pan = gesture as? UIPanGestureRecognizer else { return false }
            let speed = pan.velocity(in: pan.view)
            return (edge == .right ? -speed.x : speed.x) > 1.35 * abs(speed.y)
        }
    }
}

struct ReviewEdgePanModifier: ViewModifier {
    let edge: UIRectEdge
    let width: CGFloat
    let isEnabled: Bool
    let onProgress: (CGFloat, Bool) -> Void

    @State private var isTracking = false

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.gesture(ReviewEdgePan(edge: edge, isEnabled: isEnabled, onProgress: onProgress))
        } else {
            content.simultaneousGesture(
                DragGesture(minimumDistance: 12, coordinateSpace: .local)
                    .onChanged { value in
                        guard isEnabled else { return }
                        let edgeBand: CGFloat = 32
                        let direction: CGFloat = edge == .right ? -1 : 1
                        let safeWidth = max(width, 1)
                        if !isTracking {
                            let distance = edge == .right
                                ? safeWidth - value.startLocation.x
                                : value.startLocation.x
                            guard distance >= 0, distance <= edgeBand else { return }
                            guard direction * value.translation.width > 1.35 * abs(value.translation.height) else {
                                return
                            }
                            isTracking = true
                        }
                        let progress = min(1, max(0, direction * value.translation.width / safeWidth))
                        onProgress(progress, false)
                    }
                    .onEnded { value in
                        guard isTracking else { return }
                        isTracking = false
                        let direction: CGFloat = edge == .right ? -1 : 1
                        let safeWidth = max(width, 1)
                        let projected = min(1, max(0, direction * value.predictedEndTranslation.width / safeWidth))
                        onProgress(projected >= 0.5 ? 1 : 0, true)
                    }
            )
        }
    }
}
#endif
