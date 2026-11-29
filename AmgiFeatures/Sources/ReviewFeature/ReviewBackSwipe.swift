#if canImport(UIKit)
import SwiftUI
import UIKit

/// Keeps UIKit's interactive pop available while the SwiftUI navigation bar
/// is hidden. All gesture changes are scoped to the reviewer destination.
struct ReviewBackSwipe: UIViewControllerRepresentable {
    let isEnabled: Bool
    let onExit: () -> Void
    let onOpenSettings: (() -> Void)?

    func makeUIViewController(context: Context) -> Controller {
        let controller = Controller()
        controller.isReviewReady = isEnabled
        controller.onExit = onExit
        controller.onOpenSettings = onOpenSettings
        return controller
    }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.isReviewReady = isEnabled
        controller.onExit = onExit
        controller.onOpenSettings = onOpenSettings
    }

    static func dismantleUIViewController(_ controller: Controller, coordinator: ()) {
        controller.finish()
    }

    final class Controller: UIViewController, UIGestureRecognizerDelegate {
        var isReviewReady = false
        var onExit: () -> Void = {}
        var onOpenSettings: (() -> Void)?
        private weak var settingsGesture: UIScreenEdgePanGestureRecognizer?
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

            let settings = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(openSettings(_:)))
            settings.edges = .right
            settings.maximumNumberOfTouches = 1
            settings.delegate = self
            host.view.addGestureRecognizer(settings)
            settingsGesture = settings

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
            guard isReviewReady,
                  let navigation = reviewNavigation,
                  let reviewHost,
                  navigation.topViewController === reviewHost,
                  navigation.transitionCoordinator == nil else { return false }
            if gestureRecognizer === settingsGesture, let settingsGesture {
                let velocity = settingsGesture.velocity(in: reviewHost.view)
                return onOpenSettings != nil && velocity.x < -abs(velocity.y)
            }
            return gestureRecognizer === edgeGesture && navigation.viewControllers.count > 1
        }

        @objc private func openSettings(_ gesture: UIScreenEdgePanGestureRecognizer) {
            guard isReviewReady, gesture.state == .ended else { return }
            let movement = gesture.translation(in: gesture.view)
            if movement.x < -max(55, abs(movement.y)) { onOpenSettings?() }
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
            if let settingsGesture {
                settingsGesture.view?.removeGestureRecognizer(settingsGesture)
            }
            settingsGesture = nil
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
