#if canImport(UIKit)
import SwiftUI
import UIKit

/// Keeps UIKit's interactive pop available while the SwiftUI navigation bar
/// is hidden. All gesture changes are scoped to the reviewer destination.
struct ReviewBackSwipe: UIViewControllerRepresentable {
    let isEnabled: Bool
    let onExit: () -> Void

    func makeUIViewController(context: Context) -> Controller {
        let controller = Controller()
        controller.isReviewReady = isEnabled
        controller.onExit = onExit
        return controller
    }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.isReviewReady = isEnabled
        controller.onExit = onExit
    }

    static func dismantleUIViewController(_ controller: Controller, coordinator: ()) {
        controller.finish()
    }

    final class Controller: UIViewController, UIGestureRecognizerDelegate {
        var isReviewReady = false
        var onExit: () -> Void = {}
        private var finished = false
        private weak var reviewNavigation: UINavigationController?
        private weak var reviewHost: UIViewController?
        private weak var edgeGesture: UIGestureRecognizer?
        private weak var previousDelegate: (any UIGestureRecognizerDelegate)?
        private var previousEdgeEnabled = false
        private weak var contentGesture: UIGestureRecognizer?
        private var previousContentEnabled = false

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard edgeGesture == nil,
                  let navigationController,
                  let host = navigationController.topViewController,
                  host !== self,
                  belongs(to: host),
                  let edge = navigationController.interactivePopGestureRecognizer else { return }

            reviewNavigation = navigationController
            reviewHost = host
            edgeGesture = edge
            previousDelegate = edge.delegate
            previousEdgeEnabled = edge.isEnabled
            edge.delegate = self
            edge.isEnabled = true

            if #available(iOS 26.0, *),
               let content = navigationController.interactiveContentPopGestureRecognizer,
               content !== edge {
                contentGesture = content
                previousContentEnabled = content.isEnabled
                content.isEnabled = false
            }
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            if let transitionCoordinator,
               transitionCoordinator.animate(alongsideTransition: nil, completion: { [weak self] context in
                   guard !context.isCancelled, let self else { return }
                   let popped = self.reviewHost.map { host in
                       self.reviewNavigation?.viewControllers.contains { $0 === host } == false
                   } ?? false
                   if popped { self.finish() } else { self.restoreGesture() }
               }) {
                return
            }
            restoreGesture()
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard gestureRecognizer === edgeGesture,
                  let navigation = reviewNavigation,
                  let reviewHost else { return false }
            return isReviewReady
                && navigation.topViewController === reviewHost
                && navigation.viewControllers.count > 1
                && navigation.transitionCoordinator == nil
        }

        func finish() {
            guard !finished else { return }
            finished = true
            restoreGesture()
            onExit()
        }

        private func restoreGesture() {
            if let edgeGesture, edgeGesture.delegate === self {
                edgeGesture.delegate = previousDelegate
                edgeGesture.isEnabled = previousEdgeEnabled
            }
            contentGesture?.isEnabled = previousContentEnabled
            edgeGesture = nil
            contentGesture = nil
            reviewHost = nil
            reviewNavigation = nil
        }

        private func belongs(to host: UIViewController) -> Bool {
            var controller = parent
            while let current = controller {
                if current === host { return true }
                controller = current.parent
            }
            return false
        }
    }
}
#endif
