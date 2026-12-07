//
//  ReviewCardArea.swift
//  ReviewFeature
//
//  Created by Vladimir Gusev on 20.08.2026.
//

import SwiftUI
import AmgiCardWeb
import Theme
import UI
import AppCore
import AppShared
import AnkiClients
import AnkiKit
import Dependencies
import BrowseFeature
import TemplatesFeature
import ReviewCore
import SwiftUINavigation

// MARK: - Card Area

/// The card region of the reviewer: the flip surface and
/// the reveal/rating controls. Extracted from `ReviewContent` so that session
/// mutations it doesn't read (audio-playing toggles, toast, deck counts) skip
/// its body — otherwise every such change re-runs `CardWebView.updateUIView`
/// and its regex HTML processing. Owns the render-mode sheet flag and the
/// native audio player, which are only relevant here.
struct ReviewCardArea: View {
    let session: ReviewSession
    let openLinksExternally: Bool
    let showNextReviewTime: Bool
    let showRemainingCounts: Bool
    let showRevealButton: Bool
    let showRatingBar: Bool
    let compactTopInset: Bool
    let landscapeInsets: EdgeInsets?
    let cardBackground: Color
    let bottomBackground: Color
    let shortcutsEnabled: Bool
    let onCardReady: () -> Void
    let appearance: ReviewCardAppearance

    @Environment(\.palette) private var palette
    @Environment(\.layoutDirection) private var layoutDirection
    @State private var nativeAudioPlayer = NativeCardAudioPlayer()

    private var mediaFolder: URL? { session.mediaFolder }

    var body: some View {
        if session.currentCardId == nil {
            // No card prepared yet — `start()` is still in its backend round
            // trip. Rendering the normal chrome here meant an empty WKWebView
            // under a "HTML · sandboxed" label and a dead Show Answer button,
            // with nothing to say the app was working.
            preparingCard
        } else {
            cardContent
        }
    }

    private var preparingCard: some View {
        VStack(spacing: AmgiSpacing.md) {
            Spacer()
            ProgressView()
                .controlSize(.large)
            Text("Preparing cards\u{2026}")
                .amgiFont(.body)
                .foregroundStyle(palette.textSecondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var cardContent: some View {
        VStack(spacing: 0) {
            cardFlipRegion
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(cardBackground)
                .clipped()
                .accessibilityActions {
                    if shortcutsEnabled && !session.isAdvancing {
                        if session.showAnswer && !showRatingBar {
                            Button("Again") { session.answer(rating: .again) }
                            Button("Good") { session.answer(rating: .good) }
                        } else if !session.showAnswer {
                            if !showRevealButton {
                                Button("Show Answer") { session.revealAnswer() }
                            }
                            if session.canUndo {
                                Button(session.undoStatus.undoTitle) { session.undo() }
                            }
                        }
                    }
                }
            .onChange(of: session.stopAudioRequestID) { _, _ in
                if isNativeMode { nativeAudioPlayer.stop() }
            }
            .onChange(of: session.currentCardId) { _, _ in playNativeAudio() }
            .onChange(of: session.showAnswer) { _, shown in
                if shown { playNativeAudio() }
            }
            .onChange(of: session.replayRequestID) { _, _ in playNativeAudio() }
            .onChange(of: nativeAudioPlayer.isPlaying) { _, playing in
                if isNativeMode { session.updateAudioPlaying(playing) }
            }
            .onDisappear { nativeAudioPlayer.stop() }

            if session.isTypedAnswerCard {
                TypedAnswerField(session: session)
            }

            bottomControls
        }
    }

    private var isNativeMode: Bool {
        if case .native = session.resolvedMode { return true }
        return false
    }

    private var keyboardActive: Bool {
        shortcutsEnabled && !session.isTypedAnswerCard
    }

    /// The reveal region. Native cards get the 3D flip (pure SwiftUI, crisp);
    /// WebView cards swap sides without rotation, because 3D-rotating a live
    /// `WKWebView` rasterizes to a blurred frame mid-flip.
    @ViewBuilder
    private var cardFlipRegion: some View {
        if isNativeMode {
            FlipContainer(showBack: session.showAnswer) { isBack in
                cardSurface(isBack: isBack)
            }
        } else {
            cardSurface(isBack: session.showAnswer)
        }
    }

    private var bottomControls: some View {
        Group {
            if session.showAnswer {
                if showRatingBar { answerButtons }
            } else if showRemainingCounts || showRevealButton {
                questionControls
            }
        }
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)
        .background(bottomBackground, ignoresSafeAreaEdges: .bottom)
        .background {
            if !session.showAnswer && !showRevealButton && keyboardActive {
                Button("Show Answer") { session.revealAnswer() }
                    .keyboardShortcut(.space, modifiers: [])
                    .disabled(session.isAdvancing)
                    .frame(width: 0, height: 0)
                    .opacity(0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    private var questionControls: some View {
        VStack(spacing: 0) {
            if showRemainingCounts {
                remainingCounts.frame(minHeight: 32)
            }

            if showRevealButton {
                Button {
                    session.revealAnswer()
                } label: {
                    Text("Show Answer")
                        .amgiFont(.bodyEmphasis)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .keyboardShortcut(keyboardActive ? KeyboardShortcut(.space, modifiers: []) : nil)
                .disabled(session.isAdvancing)
            }
        }
    }

    private var remainingCounts: some View {
        let counts = session.remainingCounts
        return HStack(spacing: 6) {
            Text(paddedCount(counts.newCount)).foregroundStyle(palette.cardStateNew)
            Text("+").foregroundStyle(palette.textSecondary)
            Text(paddedCount(counts.learnCount)).foregroundStyle(palette.cardStateLearning)
            Text("+").foregroundStyle(palette.textSecondary)
            Text(paddedCount(counts.reviewCount)).foregroundStyle(palette.cardStateReview)
        }
        .font(.system(.callout, design: .monospaced))
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(counts.newCount) new, \(counts.learnCount) learning, \(counts.reviewCount) review")
    }

    private func paddedCount(_ count: Int) -> String {
        let digits = String(count)
        return String(repeating: "0", count: max(0, 4 - digits.count)) + digits
    }

    private func cardSurface(isBack: Bool) -> some View {
        GeometryReader { geometry in
            let leading = landscapeInsets?.leading ?? 0
            let trailing = landscapeInsets?.trailing ?? 0
            let screenWidth = geometry.size.width + leading + trailing
            let margin = 0.17 * screenWidth
            let leadingGutter = landscapeInsets == nil ? 0 : max(0, margin - leading)
            let trailingGutter = landscapeInsets == nil ? 0 : max(0, margin - trailing)
            let leftToRight = layoutDirection == .leftToRight
            let nativeLeadingGutter = isNativeMode ? leadingGutter : 0
            let nativeTrailingGutter = isNativeMode ? trailingGutter : 0
            let left = leftToRight ? leading + nativeLeadingGutter : trailing + nativeTrailingGutter
            let cardWidth = geometry.size.width - nativeLeadingGutter - nativeTrailingGutter
            // HTML controls need the full viewport. Inset their card content inside WebKit.
            let webGutters = landscapeInsets.map { _ in
                CardWebViewLandscapeGutters(
                    left: leftToRight ? leadingGutter : trailingGutter,
                    right: leftToRight ? trailingGutter : leadingGutter
                )
            }

            cardSurfaceContent(isBack: isBack, landscapeGutters: webGutters) { fraction in
                guard landscapeInsets != nil, screenWidth > 0 else { return fraction }
                return (left + cardWidth * fraction) / screenWidth
            }
            .padding(.leading, nativeLeadingGutter)
            .padding(.trailing, nativeTrailingGutter)
            .overlay(alignment: .leading) {
                if nativeLeadingGutter > 0 {
                    tapGutter(width: nativeLeadingGutter, isLeft: leftToRight, isBack: isBack)
                }
            }
            .overlay(alignment: .trailing) {
                if nativeTrailingGutter > 0 {
                    tapGutter(width: nativeTrailingGutter, isLeft: !leftToRight, isBack: isBack)
                }
            }
        }
    }

    private func tapGutter(width: CGFloat, isLeft: Bool, isBack: Bool) -> some View {
        let cardID = session.currentCardId
        return Color.clear
            .frame(width: width)
            .contentShape(Rectangle())
            .onTapGesture { handleCardTap(isLeft ? 0 : 2.0 / 3.0, cardID: cardID, isBack: isBack) }
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func cardSurfaceContent(
        isBack: Bool,
        landscapeGutters: CardWebViewLandscapeGutters?,
        tapFraction: @escaping (CGFloat) -> CGFloat
    ) -> some View {
        let cardID = session.currentCardId
        switch session.resolvedMode {
        case .native(let front, let back):
            GeometryReader { geometry in
                NativeCardView(
                    content: isBack ? back : front,
                    isAnswerSide: isBack,
                    mediaFolder: mediaFolder,
                    compactTopInset: compactTopInset,
                    oledEnabled: appearance.oled
                )
                .contentShape(Rectangle())
                .simultaneousGesture(
                    SpatialTapGesture().onEnded { tap in
                        guard geometry.size.width > 0 else { return }
                        handleCardTap(tapFraction(tap.location.x / geometry.size.width), cardID: cardID, isBack: isBack)
                    }
                )
            }
            .scrollBounceBehavior(.basedOnSize, axes: .vertical)
        case .html:
            let _ = appearance.oled
            VStack(spacing: 0) {
                CardWebView(
                    html: isBack ? session.backHTML : session.frontHTML,
                    cardCSS: session.cardCSS,
                    isAnswerSide: isBack,
                    cardOrdinal: session.currentCardOrdinal,
                    replayRequestID: session.replayRequestID,
                    stopAudioRequestID: session.stopAudioRequestID,
                    openLinksExternally: openLinksExternally,
                    contentAlignment: .top,
                    landscapeGutters: landscapeGutters,
                    onAudioStateChange: { playing in session.updateAudioPlaying(playing) },
                    onCardBackgroundColorChange: { color, isDark in
                        session.updateCardChrome(color: color, isDark: isDark)
                    },
                    onCardReady: onCardReady,
                    onShowAnswerRequested: { session.revealAnswer() },
                    reviewCardID: cardID?.rawValue,
                    onReviewTap: { fraction in
                        handleCardTap(tapFraction(fraction), cardID: cardID, isBack: isBack)
                    },
                    appearance: appearance
                )
                .padding(.horizontal, landscapeInsets == nil ? 8 : 0)
            }
        }
    }

    private func handleCardTap(_ horizontalFraction: CGFloat, cardID: CardID?, isBack: Bool) {
        guard shortcutsEnabled, !session.isAdvancing,
              let cardID, cardID == session.currentCardId, isBack == session.showAnswer,
              horizontalFraction >= 0, horizontalFraction < 1 else { return }

        if isBack {
            session.answer(rating: horizontalFraction < 1.0 / 3.0 ? .again : .good)
        } else if horizontalFraction < 1.0 / 3.0 {
            session.undo()
        } else {
            session.revealAnswer()
        }
    }

    private func playNativeAudio() {
        guard case .native(let front, let back) = session.resolvedMode else { return }
        let files = session.showAnswer ? back.audioFiles : front.audioFiles
        guard !files.isEmpty else { return }
        nativeAudioPlayer.play(files: files, mediaFolder: mediaFolder)
    }

    private var answerButtons: some View {
        RatingBar(
            intervals: session.nextIntervals,
            showIntervals: showNextReviewTime,
            isDisabled: session.isAdvancing,
            shortcutsEnabled: keyboardActive,
            onRate: { rating in session.answer(rating: rating) }
        )
    }
}

/// Native input for typed-answer (`{{type:}}`) cards. Native rather than an
/// in-card HTML input because WKWebView ignores web keyboard attributes and
/// the predictive bar would offer the answer as a suggestion.
struct TypedAnswerField: View {
    @Bindable var session: ReviewSession
    @FocusState private var focused: Bool

    var body: some View {
        TextField("Type the answer", text: text)
            .textFieldStyle(.roundedBorder)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .submitLabel(.done)
            .onSubmit { session.revealAnswer() }
            .focused($focused)
            .padding(.horizontal)
            .onAppear { focused = true }
    }

    private var text: Binding<String> {
        Binding(
            get: { session.typedAnswer },
            set: { if !session.showAnswer { session.typedAnswer = $0 } }
        )
    }
}
