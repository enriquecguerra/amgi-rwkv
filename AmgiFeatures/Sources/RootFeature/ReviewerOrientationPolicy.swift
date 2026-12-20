#if canImport(UIKit)
import Foundation
import SwiftUI
public import UIKit

/// Intersects the app's declared orientations with the mode of each review window.
@MainActor
public enum ReviewerOrientationPolicy {
    private static let reviewWindows = NSHashTable<UIWindow>.weakObjects()

    public static func supportedOrientations(in window: UIWindow?) -> UIInterfaceOrientationMask {
        if UIDevice.current.userInterfaceIdiom == .pad { return .all }
        // On iPhone only the reviewer turns sideways; Today, Decks, Stats and Settings stay upright.
        if let window, reviewWindows.contains(window) { return .allButUpsideDown }
        return .portrait
    }

    fileprivate static func apply(isReviewing: Bool, to window: UIWindow) {
        let previous = supportedOrientations(in: window)
        if isReviewing {
            reviewWindows.add(window)
        } else {
            reviewWindows.remove(window)
        }

        let supported = supportedOrientations(in: window)
        guard supported != previous else { return }

        var controller = window.rootViewController
        while let current = controller {
            current.setNeedsUpdateOfSupportedInterfaceOrientations()
            controller = current.presentedViewController
        }
        // While reviewing, let iOS decide when to rotate, including its orientation lock.
        if !isReviewing, supported == .portrait {
            window.windowScene?.requestGeometryUpdate(.iOS(interfaceOrientations: .portrait))
        }
    }
}

/// Uses the review's actual window, including when more than one iPad scene is open.
struct ReviewerOrientationBridge: UIViewRepresentable {
    let isReviewing: Bool

    func makeUIView(context: Context) -> OrientationView { OrientationView() }

    func updateUIView(_ view: OrientationView, context: Context) {
        guard view.isReviewing != isReviewing else { return }
        view.isReviewing = isReviewing
        view.update()
    }

    final class OrientationView: UIView {
        var isReviewing = false
        private weak var previousWindow: UIWindow?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if let previousWindow, previousWindow !== window {
                ReviewerOrientationPolicy.apply(isReviewing: false, to: previousWindow)
            }
            previousWindow = window
            update()
        }

        func update() {
            if let window {
                ReviewerOrientationPolicy.apply(isReviewing: isReviewing, to: window)
            }
        }
    }
}
#endif
