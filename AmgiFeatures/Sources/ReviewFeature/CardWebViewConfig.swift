//
//  CardWebViewConfig.swift
//  ReviewFeature
//
//  Created by Vladimir Gusev on 01.05.2026.
//

import Foundation
import WebKit

enum CardWebViewReplayMode: String, Sendable {
    case question
    case answerOnly
    case answerWithQuestion
}

package enum CardWebViewContentAlignment: String, Sendable {
    case top
    case center
}

struct CardWebViewLandscapeGutters: Equatable {
    let left: CGFloat
    let right: CGFloat
}

extension CardWebView {
    // Card templates run in the page world and cannot call the grading bridge.
    static let reviewTapWorld = WKContentWorld.world(name: "AmgiReviewTap")

    static let reviewTapScript = """
    (() => {
        const controls = [
            'a, button, input, textarea, select, option, label, summary, [contenteditable], [onclick]',
            'audio, video, canvas, iframe, object, embed',
            '.replay-button, .replay-btn, .sound-btn, #image-occlusion-container',
            '[role="button"], [role="link"], [role="checkbox"], [role="tab"], [role="switch"]'
        ].join(', ');
        const textFields = 'input, textarea, select, [contenteditable]';
        const isControl = event => event.composedPath().some(node =>
            node instanceof Element && node.matches(controls)
        );
        const isTextField = event => event.composedPath().some(node =>
            node instanceof Element && node.matches(textFields)
        );
        const qa = () => document.getElementById('qa');
        const token = () => qa()?.dataset.amgiReviewTap;
        // On the answer, the outer strips are where thumbs grade. A fold button,
        // hint or link that only reaches into them from the middle must not
        // swallow that tap. A control that sits wholly inside a strip keeps it,
        // since there is nowhere else to tap it.
        const edgeFraction = 0.2;
        const inGradingEdge = event => {
            if (qa()?.dataset.amgiAnswerSide !== '1' || isTextField(event)) return false;
            const width = window.innerWidth;
            const fraction = event.clientX / width;
            const left = fraction < edgeFraction;
            if (!left && fraction <= 1 - edgeFraction) return false;
            const controlsHit = event.composedPath().filter(node =>
                node instanceof Element && node.matches(controls)
            );
            return controlsHit.length > 0 && controlsHit.every(control => {
                const rect = control.getBoundingClientRect();
                return left ? rect.right > width * edgeFraction : rect.left < width * (1 - edgeFraction);
            });
        };
        let start = null;
        let edgeTap = false;
        // Keep the card's own handlers from seeing an edge tap.
        const swallow = event => {
            if (!edgeTap || !event.isTrusted) return;
            event.stopImmediatePropagation();
        };
        for (const type of ['pointerup', 'mousedown', 'mouseup', 'touchstart', 'touchend']) {
            window.addEventListener(type, swallow, true);
        }

        window.addEventListener('pointerdown', event => {
            const cardToken = token();
            const primary = event.isTrusted && event.isPrimary && event.button === 0 && cardToken;
            edgeTap = !!primary && isControl(event) && inGradingEdge(event);
            if (edgeTap) event.stopImmediatePropagation();
            start = primary && (edgeTap || !isControl(event))
                ? { cardToken, x: event.clientX, y: event.clientY, time: performance.now(), edge: edgeTap }
                : null;
        }, true);
        window.addEventListener('pointercancel', () => { start = null; edgeTap = false; }, true);
        window.addEventListener('contextmenu', () => { start = null; edgeTap = false; }, true);

        window.addEventListener('click', event => {
            if (!event.isTrusted) return;
            const tap = start;
            start = null;
            if (tap?.edge) {
                // The button under the thumb must not open, even if the tap is then rejected.
                event.preventDefault();
                event.stopImmediatePropagation();
            }
            edgeTap = false;
            if (!tap || tap.cardToken !== token()) return;
            if (!tap.edge && (event.defaultPrevented || isControl(event))) return;
            if (event.detail === 0 || window.getSelection()?.isCollapsed === false) return;
            if (performance.now() - tap.time > 500) return;
            if (Math.hypot(event.clientX - tap.x, event.clientY - tap.y) > 10) return;

            const fraction = event.clientX / window.innerWidth;
            if (fraction >= 0 && fraction < 1) {
                window.webkit.messageHandlers.amgiReviewTap.postMessage({ token: tap.cardToken, fraction });
            }
        });
    })();
    """
}
