//
//  CardWebViewCoordinator.swift
//  ReviewFeature
//
//  Created by Vladimir Gusev on 01.05.2026.
//

import OSLog
import AppCore
import Foundation
import Observation
import WebKit
import SwiftUI
import AVFoundation
import UIKit
import SafariServices
import AmgiCardWeb

private final class TTSUtterance: AVSpeechUtterance {
    var token = 0
}

@Observable
@MainActor
final class ReviewCardAppearance {
    private(set) var oled: Bool = false
    private(set) var compactOverride: Bool? = nil
    @ObservationIgnored private weak var webView: WKWebView?
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var configuredDeckName: String?
    @ObservationIgnored private var userToggledInSession = false

    var isCompactActive: Bool { compactOverride ?? false }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        loadGlobalInitialState()
    }

    private var startMode: CardAppearanceStartMode {
        guard let raw = defaults.string(forKey: ReviewPreferences.Keys.cardAppearanceStartMode),
              let mode = CardAppearanceStartMode(rawValue: raw)
        else { return .cardDefault }
        return mode
    }

    private func loadGlobalInitialState() {
        switch startMode {
        case .cardDefault:
            oled = false
            compactOverride = nil
        case .alwaysCustom:
            oled = defaults.bool(forKey: ReviewPreferences.Keys.cardAppearanceDefaultOLED)
            compactOverride = defaults.bool(forKey: ReviewPreferences.Keys.cardAppearanceDefaultCompact)
        case .rememberLast:
            if defaults.object(forKey: ReviewPreferences.Keys.cardAppearanceOLED) != nil {
                oled = defaults.bool(forKey: ReviewPreferences.Keys.cardAppearanceOLED)
            } else {
                oled = defaults.bool(forKey: ReviewPreferences.Keys.cardAppearanceDefaultOLED)
            }
            if defaults.object(forKey: ReviewPreferences.Keys.cardAppearanceCompact) != nil {
                compactOverride = defaults.bool(forKey: ReviewPreferences.Keys.cardAppearanceCompact)
            } else {
                compactOverride = defaults.bool(forKey: ReviewPreferences.Keys.cardAppearanceDefaultCompact)
            }
        }
    }

    func configure(forDeckFullName deckFullName: String) {
        guard !deckFullName.isEmpty, configuredDeckName != deckFullName, !userToggledInSession else { return }
        configuredDeckName = deckFullName
        let rawPresets = defaults.string(forKey: ReviewPreferences.Keys.cardAppearanceDeckPresets) ?? "{}"
        let presets = CardAppearancePresets.decode(rawPresets)
        if let preset = CardAppearancePresets.resolve(forDeckFullName: deckFullName, in: presets) {
            oled = preset.oled
            compactOverride = preset.compact
        } else {
            loadGlobalInitialState()
        }
        if let webView {
            apply(to: webView)
        }
    }

    func reloadFromPreferences() {
        userToggledInSession = false
        let previousDeck = configuredDeckName
        configuredDeckName = nil
        if let previousDeck, !previousDeck.isEmpty {
            configure(forDeckFullName: previousDeck)
        } else {
            loadGlobalInitialState()
            if let webView {
                apply(to: webView)
            }
        }
    }

    func attach(to webView: WKWebView) {
        self.webView = webView
        apply(to: webView)
    }

    func toggleOLED() {
        userToggledInSession = true
        oled.toggle()
        if startMode == .rememberLast {
            defaults.set(oled, forKey: ReviewPreferences.Keys.cardAppearanceOLED)
        }
        if let webView {
            apply(to: webView)
        }
    }

    func toggleCompact() {
        userToggledInSession = true
        let next = !(compactOverride ?? false)
        compactOverride = next
        if startMode == .rememberLast {
            defaults.set(next, forKey: ReviewPreferences.Keys.cardAppearanceCompact)
        }
        if let webView {
            apply(to: webView)
        }
    }

    private func jsBoolOrNull(_ value: Bool?) -> String {
        guard let value else { return "null" }
        return value ? "true" : "false"
    }

    func apply(to webView: WKWebView) {
        let oledArg = oled ? "true" : "false"
        let compactArg = jsBoolOrNull(compactOverride)
        webView.evaluateJavaScript("amgiSetAppearance(\(oledArg), \(compactArg));")
    }
}

// MARK: - CardWebViewCoordinator

/// WKNavigationDelegate + WKScriptMessageHandler + AVSpeechSynthesizerDelegate
/// for CardWebView.  Lifted from the DreamAfar fork (AnkiApp/Sources/Review/CardWebView.swift
/// — nested `Coordinator` class, lines ~1757-2053) and promoted to a top-level type.
///
/// The coordinator is responsible for:
///  - Receiving JS bridge messages
///  - Calling back to the SwiftUI layer via stored closures
///  - AVSpeechSynthesizer integration for TTS
///  - Frame-load lifecycle so per-card evaluateJavaScript runs at the right moment
@MainActor
final class CardWebViewCoordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler, AVSpeechSynthesizerDelegate {

    // MARK: State tracked across updates

    var lastPageSignature: String?
    var lastContentSignature: String?
    var lastReplayRequestID: Int = 0
    var lastStopAudioRequestID: Int = 0
    var isPageLoaded = false
    var landscapeGutters: CardWebViewLandscapeGutters?
    var pendingUpdateScript: String?
    var reviewTapToken = ""
    var onReviewTap: ((CGFloat) -> Void)?
    var onCardReady: (() -> Void)?
    private var lastReadyToken: String?
    var openLinksExternally: Bool = true
    weak var currentWebView: WKWebView?

    // MARK: Callbacks (injected by makeCoordinator)

    private let onAudioStateChange: ((Bool) -> Void)?
    private let onCardBackgroundColorChange: ((Color, Bool) -> Void)?
    private let onShowAnswerRequested: (() -> Void)?
    private let appearance: ReviewCardAppearance?

    // MARK: Private state

    private var lastThemePayload: String?
    private let speechSynthesizer = AVSpeechSynthesizer()
    private var activeUtterance: TTSUtterance?
    private var ttsRequestID: String?
    private var lastTTSToken = 0

    // MARK: Init

    init(
        onAudioStateChange: ((Bool) -> Void)? = nil,
        onCardBackgroundColorChange: ((Color, Bool) -> Void)? = nil,
        onShowAnswerRequested: (() -> Void)? = nil,
        appearance: ReviewCardAppearance? = nil
    ) {
        self.onAudioStateChange = onAudioStateChange
        self.onCardBackgroundColorChange = onCardBackgroundColorChange
        self.onShowAnswerRequested = onShowAnswerRequested
        self.appearance = appearance
        super.init()
        speechSynthesizer.delegate = self
    }

    // MARK: - WKScriptMessageHandler

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if message.name == "amgiReviewTap" {
            guard message.frameInfo.isMainFrame,
                  !reviewTapToken.isEmpty,
                  let body = message.body as? [String: Any],
                  body["token"] as? String == reviewTapToken,
                  let fraction = body["fraction"] as? NSNumber else { return }
            onReviewTap?(CGFloat(truncating: fraction))
            return
        }

        if message.name == "amgiShowAnswer" {
            onShowAnswerRequested?()
            return
        }

        if message.name == "amgiAudioState" {
            if let isPlaying = message.body as? Bool {
                onAudioStateChange?(isPlaying)
            } else if let number = message.body as? NSNumber {
                onAudioStateChange?(number.boolValue)
            }
            return
        }

        if message.name == "amgiStopTts" {
            stopTTS()
            return
        }

        if message.name == "amgiSpeakTts" {
            speakTTS(from: message.body)
            return
        }


        if message.name == "amgiCardTheme" {
            guard message.frameInfo.isMainFrame, let body = message.body as? [String: Any] else { return }
            defer {
                // Render acknowledgements are card-specific, even when two cards share a color.
                if let token = body["renderedCardToken"] as? String,
                   !token.isEmpty, token == reviewTapToken, token != lastReadyToken {
                    lastReadyToken = token
                    if let currentWebView {
                        appearance?.attach(to: currentWebView)
                    }
                    onCardReady?()
                }
            }
            let colorString = body["backgroundColor"] as? String ?? ""
            let isDark = (body["isDark"] as? Bool) ?? false
            let payload = colorString + "|" + String(isDark)
            guard payload != lastThemePayload else { return }
            lastThemePayload = payload
            guard let color = Self.parseCSSColor(colorString) else { return }
            onCardBackgroundColorChange?(color, isDark)
            return
        }

        guard message.name == "amgiOpenLink" else { return }
        let href: String?
        if let string = message.body as? String {
            href = string
        } else {
            href = nil
        }

        guard let href, !href.isEmpty else { return }
        openLink(href)
    }

    // MARK: - AVSpeechSynthesizerDelegate

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        guard let token = (utterance as? TTSUtterance)?.token else { return }
        Task { @MainActor [weak self] in
            guard let self, self.activeUtterance?.token == token else { return }
            self.onAudioStateChange?(true)
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        guard let token = (utterance as? TTSUtterance)?.token else { return }
        Task { @MainActor [weak self] in
            self?.finishTTS(token)
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        guard let token = (utterance as? TTSUtterance)?.token else { return }
        Task { @MainActor [weak self] in
            self?.finishTTS(token)
        }
    }

    // MARK: - TTS

    func stopTTS() {
        let hadUtterance = activeUtterance != nil
        activeUtterance = nil
        ttsRequestID = nil
        speechSynthesizer.stopSpeaking(at: .immediate)
        if hadUtterance { onAudioStateChange?(false) }
    }

    private func finishTTS(_ token: Int) {
        guard activeUtterance?.token == token else { return }
        activeUtterance = nil
        let requestID = ttsRequestID
        ttsRequestID = nil
        // A JS-driven request ends the state itself: it sends true for the next queue item or false after the last.
        guard requestID != nil else {
            onAudioStateChange?(false)
            return
        }
        echoTTSFinished(requestID)
    }

    private func echoTTSFinished(_ requestID: String?) {
        guard let requestID else { return }
        // The page may have been replaced; if nothing handled the id and nothing else is playing, JS will never end the audio state.
        guard let webView = currentWebView,
              let data = try? JSONSerialization.data(withJSONObject: [requestID]),
              let argument = String(data: data, encoding: .utf8) else {
            onAudioStateChange?(false)
            return
        }
        webView.evaluateJavaScript("(window.amgiTtsFinished?.(\(argument)[0]) === true) || window.__amgiAudioPlaying === true") { [weak self] result, _ in
            if result as? Bool != true { self?.onAudioStateChange?(false) }
        }
    }

    // MARK: - WKNavigationDelegate

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        // Cards render untrusted, shared-deck-authored HTML and JS, so the
        // only navigations allowed are the app's own asset scheme and the
        // about: document itself. `file:` and `javascript:` were whitelisted
        // here, which removed the app's own guard against a card navigating
        // the frame to a local file or injecting script through a URL.
        let scheme = url.scheme?.lowercased()
        if scheme == "about" || scheme == CardAssetPath.scheme {
            decisionHandler(.allow)
            return
        }
        if url.isFileURL || scheme == "javascript" {
            Log.review.error("Blocked \(scheme ?? "unknown", privacy: .public) navigation from card content")
            decisionHandler(.cancel)
            return
        }

        let isWebLink = scheme == "http" || scheme == "https"
        guard isWebLink else {
            Log.review.error("Blocked script-initiated \(scheme ?? "unknown", privacy: .public) navigation from card content")
            decisionHandler(.cancel)
            return
        }
        if openLinksExternally {
            decisionHandler(.cancel)
            DispatchQueue.main.async { self.openExternally(url) }
        } else {
            // Keep http/https inside WKWebView when external opening is disabled.
            decisionHandler(.allow)
        }
    }

    func applyReviewLayout(to webView: WKWebView) {
        let layout = landscapeGutters.map { "\($0.left), \($0.right)" } ?? "null, null"
        webView.evaluateJavaScript("amgiSetReviewGutters(\(layout));")
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isPageLoaded = true
        applyReviewLayout(to: webView)
        appearance?.attach(to: webView)

        guard let pendingUpdateScript else { return }
        self.pendingUpdateScript = nil
        webView.evaluateJavaScript(pendingUpdateScript) { _, error in
            if let error {
                Log.review.error("evaluateJavaScript error: \(error)")
            }
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
        Log.review.error("Navigation failed: \(error)")
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {
        Log.review.error("Provisional navigation failed: \(error)")
    }

}

extension CardWebViewCoordinator {
    static let linkWorld = WKContentWorld.world(name: "amgiLinks")

    static let linkTapScript = """
        document.addEventListener('click', function(event) {
            if (!event.isTrusted) return;
            var anchor = event.target && event.target.closest ? event.target.closest('a[href]') : null;
            if (!anchor) return;
            var href = anchor.getAttribute('href');
            if (!href || href.startsWith('#') || /^javascript:/i.test(href.trim())) return;
            event.preventDefault();
            window.webkit.messageHandlers.amgiOpenLink.postMessage(anchor.href || href);
        }, true);
        """
}

private extension CardWebViewCoordinator {
    func speakTTS(from body: Any) {
        guard let payload = body as? [String: Any] else { return }
        let requestID = payload["requestID"] as? String
        let text = (payload["text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !text.isEmpty else {
            echoTTSFinished(requestID)
            return
        }

        stopTTS()

        let utterance = TTSUtterance(string: text)
        lastTTSToken += 1
        utterance.token = lastTTSToken
        let lang = ((payload["lang"] as? String) ?? "").replacingOccurrences(of: "_", with: "-")
        let preferredVoices = ((payload["voices"] as? String) ?? "")
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if let voice = preferredVoice(lang: lang, preferredNames: preferredVoices) {
            utterance.voice = voice
        } else if !lang.isEmpty {
            utterance.voice = AVSpeechSynthesisVoice(language: lang)
        }

        let speedMultiplier = Float((payload["speed"] as? String) ?? "") ?? 1
        let mappedRate = AVSpeechUtteranceDefaultSpeechRate * max(0.25, min(speedMultiplier, 2.0))
        utterance.rate = min(max(mappedRate, AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)
        activeUtterance = utterance
        ttsRequestID = requestID
        speechSynthesizer.speak(utterance)
    }

    func preferredVoice(lang: String, preferredNames: [String]) -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices()

        for preferredName in preferredNames {
            if let voice = voices.first(where: { $0.identifier.caseInsensitiveCompare(preferredName) == .orderedSame }) {
                return voice
            }
            if let voice = voices.first(where: { $0.name.caseInsensitiveCompare(preferredName) == .orderedSame }) {
                return voice
            }
        }

        guard !lang.isEmpty else { return nil }
        return voices.first(where: { $0.language.caseInsensitiveCompare(lang) == .orderedSame })
            ?? voices.first(where: { $0.language.lowercased().hasPrefix(lang.lowercased()) })
    }

    // MARK: - Link handling

    func openLink(_ href: String) {
        let resolvedURL = URL(string: href, relativeTo: currentWebView?.url)?.absoluteURL
            ?? URL(string: href)

        guard let url = resolvedURL else { return }

        guard let scheme = url.scheme?.lowercased(),
              !["about", "blob", "data", "file", "javascript", CardAssetPath.scheme].contains(scheme) else { return }
        let isWebLink = scheme == "http" || scheme == "https"

        if isWebLink, !openLinksExternally {
            currentWebView?.load(URLRequest(url: url))
            return
        }

        DispatchQueue.main.async { self.openExternally(url) }
    }

    func openExternally(_ url: URL) {
        if url.scheme == "http" || url.scheme == "https" {
            presentSafariView(url: url)
        } else {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
    }

    func presentSafariView(url: URL) {
        // `.first` could pick a background scene and `windows.first` is not
        // necessarily the key window, so under multi-window or Stage Manager
        // a tapped card link could present on the wrong window — or nowhere.
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
              let root = scene.keyWindow?.rootViewController else {
            UIApplication.shared.open(url)
            return
        }
        var topVC = root
        while let presented = topVC.presentedViewController {
            topVC = presented
        }
        let safari = SFSafariViewController(url: url)
        topVC.present(safari, animated: true)
    }

    // MARK: - CSS color parsing

    static func parseCSSColor(_ cssColor: String) -> Color? {
        let trimmed = cssColor.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if trimmed.hasPrefix("#") {
            return parseHexColor(trimmed)
        }

        if trimmed.hasPrefix("rgb(") || trimmed.hasPrefix("rgba(") {
            let pattern = #"rgba?\((\d+)\s*,\s*(\d+)\s*,\s*(\d+)(?:\s*,\s*([\d.]+))?\)"#
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
            let range = NSRange(location: 0, length: trimmed.utf16.count)
            guard let match = regex.firstMatch(in: trimmed, options: [], range: range) else { return nil }

            func component(_ idx: Int) -> Double {
                guard let r = Range(match.range(at: idx), in: trimmed) else { return 0 }
                let value = Double(trimmed[r]) ?? 0
                return max(0, min(255, value)) / 255.0
            }

            var alpha: Double = 1
            if match.range(at: 4).location != NSNotFound,
               let r = Range(match.range(at: 4), in: trimmed) {
                let value = Double(trimmed[r]) ?? 1
                alpha = max(0, min(1, value))
            }

            return Color(red: component(1), green: component(2), blue: component(3), opacity: alpha)
        }

        if trimmed == "transparent" {
            return .clear
        }

        return nil
    }

    static func parseHexColor(_ hex: String) -> Color? {
        let value = String(hex.dropFirst())
        let chars = Array(value)
        func hexByte(_ a: Character, _ b: Character) -> UInt8 {
            UInt8(String([a, b]), radix: 16) ?? 0
        }

        switch chars.count {
        case 3:
            let r = hexByte(chars[0], chars[0])
            let g = hexByte(chars[1], chars[1])
            let b = hexByte(chars[2], chars[2])
            return Color(red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255)
        case 6:
            let r = hexByte(chars[0], chars[1])
            let g = hexByte(chars[2], chars[3])
            let b = hexByte(chars[4], chars[5])
            return Color(red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255)
        case 8:
            let r = hexByte(chars[0], chars[1])
            let g = hexByte(chars[2], chars[3])
            let b = hexByte(chars[4], chars[5])
            let a = hexByte(chars[6], chars[7])
            return Color(red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
        default:
            return nil
        }
    }
}
