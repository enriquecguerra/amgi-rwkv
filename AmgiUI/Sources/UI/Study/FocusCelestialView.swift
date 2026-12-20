//
//  FocusCelestialView.swift
//  UI
//
//  Interactive Focus layout for Today: weighted time-of-day greeting,
//  gradual teal glow, calm celestial effects (sparkles, shooting stars,
//  slow specular shine, orbit comet bead, faint starfield, gentle breathing,
//  ring sway, optional star spin), and full 120 Hz spring-physics grabs
//  (orbit light flick, star point stretch, star spin, 3D gyroscope swing,
//  and flat-plate ring rotation) in an unclipped canvas.
//

public import SwiftUI
import Foundation
import Theme
#if canImport(UIKit)
import UIKit
#endif

enum FocusGreetingPicker {
    private static let lastGreetingKey = "amgi.focus.lastGreeting"

    static func formattedDate(_ date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter.string(from: date).uppercased()
    }

    /// The time-of-day slot a greeting belongs to, so a refresh can tell whether the slot changed.
    static func slot(for date: Date = Date()) -> Int {
        switch Calendar.current.component(.hour, from: date) {
        case 5..<8: 0
        case 8..<12: 1
        case 12..<17: 2
        case 17..<21: 3
        case 21..<24: 4
        default: 5
        }
    }

    static func pickGreeting(for date: Date = Date()) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        let primary: String
        let slotExtras: [String]
        switch hour {
        case 5..<8:
            primary = "Early start."
            slotExtras = ["Quiet morning.", "Fresh start."]
        case 8..<12:
            primary = "Good morning."
            slotExtras = ["A clear morning to review.", "Ready for the day."]
        case 12..<17:
            primary = "Good afternoon."
            slotExtras = ["A calm midday pass.", "Steady progress."]
        case 17..<21:
            primary = "Good evening."
            slotExtras = ["Unwind with a quick pass.", "Quiet evening review."]
        case 21..<24:
            primary = "Good evening."
            slotExtras = ["Late-night focus.", "One last pass."]
        default:
            primary = "Still up."
            slotExtras = ["Quiet hours.", "Late-night review."]
        }

        let anytime = [
            "Ready when you are.",
            "One card at a time.",
            "Take your time.",
            "Pick up where you left off.",
        ]

        // Weight the primary greeting so standard lines lead, never repeating twice in a row.
        var pool: [String] = [primary, primary, primary] + slotExtras + anytime
        let last = UserDefaults.standard.string(forKey: lastGreetingKey)
        if let last {
            let filtered = pool.filter { $0 != last }
            if !filtered.isEmpty {
                pool = filtered
            }
        }
        let chosen = pool.randomElement() ?? primary
        UserDefaults.standard.set(chosen, forKey: lastGreetingKey)
        return chosen
    }
}

private enum GrabMode {
    case none
    case spark
    case tip
    case star
    case ring
}

private enum RingGestureKind {
    case undecided
    case swing
    case turn
}

/// Fixed-substep 120 Hz physics engine matching the Focus design preview:
/// star point stretch + bounce, star rotation + fling spin, 3D gyroscope swing,
/// flat-plate ring turn, tap wobble, and orbit light hold/flick.
@MainActor
private final class FocusMotionEngine {
    // Star point stretch (in 640x420 viewBox units)
    var stretchDx: Double = 0
    var stretchDy: Double = 0
    var stretchVx: Double = 0
    var stretchVy: Double = 0
    var stretchedTip: Int = 0
    var isStretching = false

    // Star rotation (degrees)
    var starDeg: Double = 0
    var starVel: Double = 0
    var autoStarDeg: Double = 0
    var isStarHeld = false

    // Ring 3D gyroscope swing & flat-plate turn (degrees)
    var swingDeg: Double = 0
    var swingVel: Double = 0
    var flatDeg: Double = 0
    var flatVel: Double = 0
    var isRingHeld = false

    // In-plane tap wobble & gentle idle sway (degrees)
    var wobbleDeg: Double = 0
    var wobbleVel: Double = 0
    var swayDeg: Double = 0

    // Orbit light angle (radians) and angular velocity (rad/s)
    static let baseOrbitSpeed: Double = 2.0 * .pi / 16.0
    var orbitPhase: Double = 0
    var orbitVel: Double = baseOrbitSpeed
    var isSparkHeld = false

    // Gesture tracking
    var grabMode: GrabMode = .none
    var ringKind: RingGestureKind = .undecided
    var startViewBox: CGPoint = .zero
    var maxMoved: Double = 0
    var starStartDeg: Double = 0
    var startAngle: Double = 0
    var lastAngle: Double?
    var accumAngle: Double = 0
    var isTurningStar = false
    var ringStartSwing: Double = 0
    var ringStartFlat: Double = 0
    var lastSparkPhi: Double = 0
    var scalarHist: [(Double, TimeInterval)] = []
    var pointHist: [(CGPoint, TimeInterval)] = []

    var lastTick: TimeInterval?

    private func settleVelocity(angle: Double, vel: Double, h: Double, k: Double = 32, c: Double = 7.5) -> Double {
        let target = (angle / 360.0).rounded() * 360.0
        return vel + (-k * (angle - target) - c * vel) * h
    }

    func step(
        now: TimeInterval,
        elapsed: TimeInterval,
        idle: Bool,
        orbitEnabled: Bool,
        swayEnabled: Bool,
        spinEnabled: Bool
    ) {
        guard let prev = lastTick else {
            lastTick = now
            return
        }
        let dt = min(0.12, max(0.0, now - prev))
        lastTick = now
        guard dt > 0 else { return }

        let steps = max(1, Int(ceil(dt / 0.008)))
        let h = dt / Double(steps)

        for _ in 0..<steps {
            if !isStretching {
                stretchVx += (-230.0 * stretchDx - 9.0 * stretchVx) * h
                stretchVy += (-230.0 * stretchDy - 9.0 * stretchVy) * h
                stretchDx += stretchVx * h
                stretchDy += stretchVy * h
                if abs(stretchDx) < 0.03 && abs(stretchDy) < 0.03 && abs(stretchVx) < 0.1 && abs(stretchVy) < 0.1 {
                    stretchDx = 0
                    stretchDy = 0
                    stretchVx = 0
                    stretchVy = 0
                }
            }

            if !isStarHeld {
                starVel *= exp(-1.1 * h)
                if abs(starVel) < 140.0 {
                    starVel = settleVelocity(angle: starDeg, vel: starVel, h: h, k: 32.0, c: 7.5)
                }
                starDeg += starVel * h
                let starTarget = (starDeg / 360.0).rounded() * 360.0
                if abs(starDeg - starTarget) < 0.04 && abs(starVel) < 0.08 {
                    starDeg = 0
                    starVel = 0
                }
            }

            if !isRingHeld {
                swingVel *= exp(-0.9 * h)
                if abs(swingVel) < 150.0 {
                    swingVel = settleVelocity(angle: swingDeg, vel: swingVel, h: h, k: 30.0, c: 6.5)
                }
                swingDeg += swingVel * h
                let swingTarget = (swingDeg / 360.0).rounded() * 360.0
                if abs(swingDeg - swingTarget) < 0.04 && abs(swingVel) < 0.08 {
                    swingDeg = 0
                    swingVel = 0
                }

                flatVel *= exp(-1.0 * h)
                if abs(flatVel) < 150.0 {
                    flatVel = settleVelocity(angle: flatDeg, vel: flatVel, h: h, k: 40.0, c: 6.0)
                }
                flatDeg += flatVel * h
                let flatTarget = (flatDeg / 360.0).rounded() * 360.0
                if abs(flatDeg - flatTarget) < 0.04 && abs(flatVel) < 0.08 {
                    flatDeg = 0
                    flatVel = 0
                }
            }

            wobbleVel += (-140.0 * wobbleDeg - 4.5 * wobbleVel) * h
            wobbleDeg += wobbleVel * h
            if abs(wobbleDeg) < 0.03 && abs(wobbleVel) < 0.06 {
                wobbleDeg = 0
                wobbleVel = 0
            }

            if !isSparkHeld {
                let targetSpeed = (orbitEnabled && !idle) ? Self.baseOrbitSpeed : 0.0
                orbitVel += (targetSpeed - orbitVel) * (1.0 - exp(-0.7 * h))
                orbitPhase += orbitVel * h
            }
        }

        if spinEnabled && !idle {
            autoStarDeg = (autoStarDeg + 9.0 * dt).truncatingRemainder(dividingBy: 360.0)
        } else {
            let back = ((autoStarDeg + 540.0).truncatingRemainder(dividingBy: 360.0)) - 180.0
            autoStarDeg -= back * min(1.0, dt * 2.5)
        }

        if swayEnabled && !idle {
            swayDeg = 2.2 * sin(elapsed * 2.0 * .pi / 30.0)
        } else {
            swayDeg *= pow(0.05, dt)
        }
    }

    var totalStarRotation: Double { autoStarDeg + starDeg }
    var totalFlatDegrees: Double { flatDeg + wobbleDeg + swayDeg }
    var isStretched: Bool { hypot(stretchDx, stretchDy) > 0.05 }

    func triggerWobble(sign: Double = 1.0) {
        wobbleVel += sign * 125.0
    }

    func pushScalar(_ value: Double, at now: TimeInterval) {
        scalarHist.append((value, now))
        if scalarHist.count > 8 { scalarHist.removeFirst() }
    }

    func pushPoint(_ pt: CGPoint, at now: TimeInterval) {
        pointHist.append((pt, now))
        if pointHist.count > 8 { pointHist.removeFirst() }
    }

    func scalarVelocity() -> Double {
        guard scalarHist.count >= 2, let a = scalarHist.first, let b = scalarHist.last else { return 0 }
        return (b.0 - a.0) / max(0.016, b.1 - a.1)
    }

    func angleAt(_ p: CGPoint, center: CGPoint) -> Double {
        atan2(Double(p.y - center.y), Double(p.x - center.x)) * 180.0 / .pi
    }

    func unwrapDegrees(_ d: Double) -> Double {
        var r = (d + 540.0).truncatingRemainder(dividingBy: 360.0)
        if r < 0 { r += 360.0 }
        return r - 180.0
    }
}

public struct FocusCelestialView: View {
    let canStart: Bool
    let onBeginSession: () -> Void
    let onRefresh: () async -> Void

    @Environment(\.palette) private var palette
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.focusLaunchOverlayActive) private var launchOverlayActive
    @Environment(\.focusGlowTrigger) private var glowTrigger

    @AppStorage(FocusAnimationPreferences.breatheKey) private var animBreathe = true
    @AppStorage(FocusAnimationPreferences.orbitKey) private var animOrbit = true
    @AppStorage(FocusAnimationPreferences.swayKey) private var animSway = true
    @AppStorage(FocusAnimationPreferences.shineKey) private var animShine = true
    @AppStorage(FocusAnimationPreferences.sparklesKey) private var animSparkles = true
    @AppStorage(FocusAnimationPreferences.spinKey) private var animSpin = false
    @AppStorage(FocusAnimationPreferences.stretchKey) private var animStretch = false

    @State private var greeting: String = FocusGreetingPicker.pickGreeting()
    @State private var greetingSlot: Int = FocusGreetingPicker.slot()
    @State private var messageTask: Task<Void, Never>?
    @State private var dateLabel: String = FocusGreetingPicker.formattedDate()
    @State private var glowOpacity: Double = 0
    @State private var glowScale: CGFloat = 0.84

    @State private var isPressingStar = false
    @State private var isDraggingInteractive = false
    @State private var startTime: Date = Date()
    @State private var motion = FocusMotionEngine()

    // Pull down to refresh (the page itself never scrolls)
    @State private var pullOffset: CGFloat = 0
    @State private var isRefreshing = false

    // Shake mode
    @State private var gravityOn = false
    @State private var dateFrame: CGRect = .zero
    @State private var greetingFrame: CGRect = .zero
    @State private var logoFrame: CGRect = .zero
    @State private var rootSize: CGSize = .zero
    @State private var lastTiredMessage: TimeInterval = 0
    #if os(iOS)
    @State private var gravity = FocusGravityEngine()
    @State private var shake = FocusShakeDetector()
    #endif
    nonisolated static let space = "focusRoot"

    // Logical logo size matches the launch target, and the outer canvas is oversized
    // so full 90-degree flat ring turns and stretched star tips never clip.
    private let logicalLogoSize = CGSize(width: 240, height: 154)
    private let canvasSize = CGSize(width: 340, height: 340)

    public init(
        canStart: Bool,
        onBeginSession: @escaping () -> Void,
        onRefresh: @escaping () async -> Void
    ) {
        self.canStart = canStart
        self.onBeginSession = onBeginSession
        self.onRefresh = onRefresh
    }

    public var body: some View {
        ZStack {
            // Background celestial sky: faint starfield dust, calm sparkles, rare shooting stars
            if !reduceMotion && animSparkles {
                TimelineView(.animation) { timeline in
                    let elapsed = timeline.date.timeIntervalSince(startTime)
                    celestialSkyCanvas(elapsed: elapsed)
                }
                .allowsHitTesting(false)
            }

            VStack(alignment: .leading, spacing: 0) {
                // Date + weighted greeting header
                VStack(alignment: .leading, spacing: 4) {
                    Text(dateLabel)
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(palette.textSecondary)
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { dateFrame = $0 }
                    Text(greeting)
                        .amgiFont(.displayHero)
                        .foregroundStyle(palette.textPrimary)
                        .contentTransition(.opacity)
                        .animation(.easeInOut(duration: 0.35), value: greeting)
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { greetingFrame = $0 }
                }
                .opacity(gravityOn ? 0 : 1)
                .padding(.top, AmgiSpacing.sm)
                .frame(maxWidth: .infinity, alignment: .leading)

                Spacer(minLength: AmgiSpacing.sm)

                // Centerpiece star + orbit ring + gradual teal glow
                ZStack {
                    glowView

                    interactiveLogo
                        .opacity(launchOverlayActive ? 0 : 1)
                        .background(
                            GeometryReader { proxy in
                                let full = proxy.frame(in: .global)
                                let logicalRect = CGRect(
                                    x: full.midX - logicalLogoSize.width / 2,
                                    y: full.midY - logicalLogoSize.height / 2,
                                    width: logicalLogoSize.width,
                                    height: logicalLogoSize.height
                                )
                                Color.clear.preference(
                                    key: FocusStarFramePreferenceKey.self,
                                    value: logicalRect
                                )
                            }
                        )
                }
                .frame(maxWidth: .infinity)
                .opacity(gravityOn ? 0 : 1)

                Spacer(minLength: AmgiSpacing.sm)

                // Quiet hint below star
                Text(canStart ? "Tap the star to begin" : "All caught up")
                    .amgiFont(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, AmgiSpacing.xl)
                    .opacity(gravityOn ? 0 : 1)
                    .animation(.easeOut(duration: 0.4), value: gravityOn)
            }
            .padding(.horizontal, AmgiSpacing.screenHorizontal)
            .offset(y: pullOffset)

            // Pull-to-refresh spinner, shown only while pulling or refreshing
            if pullOffset > 1 || isRefreshing {
                VStack {
                    ProgressView()
                        .opacity(isRefreshing ? 1 : Double(min(1, pullOffset / 64)))
                        .padding(.top, max(4, pullOffset / 2 - 10))
                    Spacer()
                }
                .allowsHitTesting(false)
            }

            #if os(iOS)
            if gravityOn {
                FocusGravityLayer(
                    engine: gravity,
                    detector: shake,
                    palette: palette,
                    pageBackground: palette.pageBackground(for: colorScheme),
                    isDark: colorScheme == .dark,
                    onShake: { handleShake() },
                    onEvent: { handleGravityEvent($0) }
                )
            }
            #endif
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .coordinateSpace(.named(Self.space))
        .onGeometryChange(for: CGSize.self) { $0.size } action: { rootSize = $0 }
        .contentShape(Rectangle())
        .simultaneousGesture(pullToRefreshGesture)
        .amgiPageBackground()
        .onAppear {
            #if os(iOS)
            if !reduceMotion { shake.start() }
            #endif
            dateLabel = FocusGreetingPicker.formattedDate()
            if !launchOverlayActive {
                bloomGlow(delay: 0.08)
            } else {
                glowOpacity = 0
                glowScale = 0.84
            }
        }
        .onChange(of: launchOverlayActive) { _, active in
            if active {
                glowOpacity = 0
                glowScale = 0.84
            }
        }
        .onChange(of: glowTrigger) { _, _ in
            // Handoff from launch overlay just completed: bloom the glow gradually on Today.
            bloomGlow(delay: 0.04)
        }
        .onDisappear {
            #if os(iOS)
            shake.stop()
            if gravityOn { gravityOn = false }
            #endif
        }
    }

    // MARK: - Pull to refresh

    /// Pulling down from anywhere on the page (outside the star) refreshes. Pushing up does nothing.
    private var pullToRefreshGesture: some Gesture {
        DragGesture(minimumDistance: 14)
            .onChanged { value in
                guard !gravityOn, !isRefreshing, motion.grabMode == .none else { return }
                let dy = value.translation.height
                pullOffset = dy > 0 ? 110 * (1 - exp(-dy / 160)) : 0
            }
            .onEnded { _ in
                guard !gravityOn, !isRefreshing else { return }
                if pullOffset > 62 {
                    isRefreshing = true
                    triggerLightHaptic()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { pullOffset = 48 }
                    Task { @MainActor in
                        await onRefresh()
                        refreshGreeting()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            pullOffset = 0
                            isRefreshing = false
                        }
                    }
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { pullOffset = 0 }
                }
            }
    }

    /// A refresh re-reads the clock. A new time slot always gets a new greeting; the same slot gets one
    /// most of the time, but not always.
    private func refreshGreeting() {
        dateLabel = FocusGreetingPicker.formattedDate()
        let slot = FocusGreetingPicker.slot()
        if slot != greetingSlot || Double.random(in: 0..<1) < 0.6 {
            greeting = FocusGreetingPicker.pickGreeting()
            greetingSlot = slot
        }
    }

    // MARK: - Shake mode

    private func showMessage(_ text: String, seconds: Double = 3.6) {
        messageTask?.cancel()
        greeting = text
        messageTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            greeting = FocusGreetingPicker.pickGreeting()
            greetingSlot = FocusGreetingPicker.slot()
        }
    }

    private func handleShake() {
        #if os(iOS)
        guard canStart, !reduceMotion, !launchOverlayActive, !isRefreshing else { return }
        let now = Date().timeIntervalSinceReferenceDate
        if FocusGravityMessages.isTired() {
            if !gravityOn && now - lastTiredMessage > 2.6 {
                lastTiredMessage = now
                motion.triggerWobble()
                showMessage(FocusGravityMessages.pick(FocusGravityMessages.tired, key: "tired"))
            }
            return
        }
        if !gravityOn {
            guard enterGravity() else { return }
        }
        gravity.kick()
        _ = gravity.addHeat(now: now)
        #endif
    }

    #if os(iOS)
    private func enterGravity() -> Bool {
        guard rootSize.width > 10, logoFrame.width > 10, greetingFrame.width > 1 else { return false }
        messageTask?.cancel()
        let heroSize = UIFontMetrics(forTextStyle: .largeTitle).scaledValue(for: 34)
        let heroFont = UIFont.systemFont(ofSize: heroSize, weight: .semibold)
        let dateFont = UIFont.systemFont(ofSize: 11, weight: .semibold)
        var blocks: [(text: String, font: UIFont, kern: CGFloat, frame: CGRect, alpha: Double)] = []
        if dateFrame.width > 1 { blocks.append((dateLabel, dateFont, 1.1, dateFrame, 0.6)) }
        blocks.append((greeting, heroFont, -0.6 * heroSize / 34, greetingFrame, 1))
        let (s, o) = AmgiLogoGeometry.scaleTransform(in: canvasSize, logicalSize: logicalLogoSize)
        func onScreen(_ p: CGPoint) -> CGPoint {
            CGPoint(x: logoFrame.minX + o.x + p.x * s, y: logoFrame.minY + o.y + p.y * s)
        }
        gravity.begin(
            size: rootSize,
            textBlocks: blocks,
            logoScale: Double(s),
            starPosition: onScreen(AmgiLogoGeometry.starCenter),
            ringPosition: onScreen(AmgiLogoGeometry.orbitCenter),
            starAngleDegrees: motion.totalStarRotation,
            ringAngleDegrees: motion.totalFlatDegrees
        )
        motion.grabMode = .none
        isPressingStar = false
        gravityOn = true
        triggerLightHaptic()
        return true
    }
    #endif

    #if os(iOS)
    private func handleGravityEvent(_ event: FocusGravityEvent) {
        switch event {
        case .none:
            break
        case .returned:
            gravityOn = false
        case .finaleFinished(let f):
            FocusGravityMessages.recordFinale()
            gravityOn = false
            showMessage(FocusGravityMessages.afterFinale(f))
            #if canImport(UIKit)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            #endif
        }
    }
    #endif

    @ViewBuilder
    private var glowView: some View {
        let baseDarkInner = isPressingStar ? 0.30 : 0.24
        let baseLightInner = isPressingStar ? 0.22 : 0.16
        let baseDarkMid = isPressingStar ? 0.13 : 0.10
        let baseLightMid = isPressingStar ? 0.09 : 0.06
        let radial = RadialGradient(
            colors: [
                palette.accent.opacity(colorScheme == .dark ? baseDarkInner : baseLightInner),
                palette.accent.opacity(colorScheme == .dark ? baseDarkMid : baseLightMid),
                palette.accent.opacity(0),
            ],
            center: .center,
            startRadius: 0,
            endRadius: 205
        )
        .frame(width: 410, height: 410)

        if !reduceMotion && animBreathe && canStart {
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSince(startTime)
                let wave = (1.0 - cos(t * 2.0 * .pi / 9.0)) * 0.5
                let pulseOpacity = 0.72 + 0.28 * wave
                let pulseScale = CGFloat(0.93 + 0.09 * wave)
                radial
                    .scaleEffect(glowScale * pulseScale * (isPressingStar ? 1.05 : 1.0))
                    .opacity(glowOpacity * pulseOpacity)
                    .animation(.easeOut(duration: 0.22), value: isPressingStar)
            }
            .allowsHitTesting(false)
        } else {
            radial
                .scaleEffect(glowScale * (isPressingStar ? 1.05 : 1.0))
                .opacity(glowOpacity * (canStart ? 1.0 : 0.55))
                .animation(.easeOut(duration: 0.22), value: isPressingStar)
                .allowsHitTesting(false)
        }
    }

    private func bloomGlow(delay: Double) {
        glowOpacity = 0
        glowScale = 0.84
        withAnimation(.easeOut(duration: reduceMotion ? 0.25 : 1.05).delay(reduceMotion ? 0 : delay)) {
            glowOpacity = 1.0
            glowScale = 1.0
        }
    }

    private func animatedLogo(at date: Date, pageBG: Color) -> AmgiVectorLogo {
        let now = date.timeIntervalSinceReferenceDate
        let elapsed = date.timeIntervalSince(startTime)
        let idle = !canStart
        #if os(iOS)
        if !gravityOn && shake.poll(now: now) {
            Task { @MainActor in handleShake() }
        }
        #endif
        motion.step(
            now: now,
            elapsed: elapsed,
            idle: idle,
            orbitEnabled: animOrbit,
            swayEnabled: animSway,
            spinEnabled: animSpin
        )

        let breathe: CGFloat = (animBreathe && !idle)
            ? CGFloat(1.0 + 0.012 * sin(elapsed * 2.0 * .pi / 6.5))
            : 1.0

        let showComet = (animOrbit && !idle) || motion.isSparkHeld || abs(motion.orbitVel) > 0.05
        let cometPhase: Double? = showComet ? motion.orbitPhase : nil

        let shineProgress: Double?
        if animShine && !idle {
            let shineCycle = elapsed.truncatingRemainder(dividingBy: 12.5)
            shineProgress = (shineCycle >= 3.0 && shineCycle <= 4.65)
                ? (shineCycle - 3.0) / 1.65
                : nil
        } else {
            shineProgress = nil
        }

        return AmgiVectorLogo(
            inkColor: palette.textPrimary,
            cutColor: pageBG,
            accentColor: palette.accent,
            logicalSize: logicalLogoSize,
            starOpacity: idle ? 0.60 : 1.0,
            starScale: breathe,
            starRotationDegrees: motion.totalStarRotation,
            stretchedTipIndex: motion.isStretched ? motion.stretchedTip : nil,
            stretchedTipOffset: CGSize(width: motion.stretchDx, height: motion.stretchDy),
            orbitOpacity: idle ? 0.60 : 1.0,
            swingDegrees: motion.swingDeg,
            flatDegrees: motion.totalFlatDegrees,
            shineProgress: shineProgress,
            tipGlintElapsed: (animSparkles && !idle) ? elapsed : nil,
            cometPhase: cometPhase,
            cometScale: motion.isSparkHeld ? 1.38 : 1.0
        )
    }

    @ViewBuilder
    private var interactiveLogo: some View {
        let pageBG = palette.pageBackground(for: colorScheme)
        let content = Group {
            if reduceMotion {
                AmgiVectorLogo(
                    inkColor: palette.textPrimary,
                    cutColor: pageBG,
                    accentColor: palette.accent,
                    logicalSize: logicalLogoSize
                )
            } else {
                TimelineView(.animation) { timeline in
                    animatedLogo(at: timeline.date, pageBG: pageBG)
                }
            }
        }

        content
            .frame(width: canvasSize.width, height: canvasSize.height)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: { logoFrame = $0 }
            .scaleEffect(isPressingStar ? 0.93 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.72), value: isPressingStar)
            .contentShape(Rectangle())
            .highPriorityGesture(unifiedLogoGesture)
            .accessibilityElement()
            .accessibilityLabel(canStart ? "Begin Session" : "All caught up")
            .accessibilityHint(canStart ? "Starts studying your due cards" : "No cards due right now")
            .accessibilityAddTraits(canStart ? .isButton : [])
    }

    /// Full interactive hit-tested gesture supporting all 5 grabs:
    /// 1. Orbit light hold, drag, and flick.
    /// 2. Star point stretch with rubber-band bounce and tangential flick-spin.
    /// 3. Star body press/long-press to begin session, or drag/fling to spin the star.
    /// 4. Ring sideways drag (3D gyroscope swing) and up/down drag (flat-plate turn).
    /// 5. Quick tap on the ring for a spring wobble.
    private var unifiedLogoGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let now = Date().timeIntervalSinceReferenceDate
                let p = AmgiLogoGeometry.toViewBox(
                    point: value.location,
                    in: canvasSize,
                    logicalSize: logicalLogoSize
                )

                if motion.grabMode == .none {
                    beginGrab(at: p, now: now)
                }

                updateGrab(at: p, now: now)
            }
            .onEnded { value in
                let p = AmgiLogoGeometry.toViewBox(
                    point: value.location,
                    in: canvasSize,
                    logicalSize: logicalLogoSize
                )
                endGrab(at: p)
            }
    }

    private func beginGrab(at p: CGPoint, now: TimeInterval) {
        motion.startViewBox = p
        motion.maxMoved = 0
        motion.scalarHist.removeAll(keepingCapacity: true)
        motion.pointHist.removeAll(keepingCapacity: true)
        motion.ringKind = .undecided
        motion.lastAngle = nil
        motion.accumAngle = 0
        motion.isTurningStar = false

        // 1. Orbit light (generous grab radius since it moves)
        let showSpark = (animOrbit && canStart) || abs(motion.orbitVel) > 0.05
        if showSpark {
            let (sp, _) = AmgiLogoGeometry.orbitCometPointInViewBox(
                phase: motion.orbitPhase,
                swingDegrees: motion.swingDeg,
                flatDegrees: motion.totalFlatDegrees
            )
            if hypot(Double(p.x - sp.x), Double(p.y - sp.y)) < 62.0 {
                motion.grabMode = .spark
                motion.isSparkHeld = true
                motion.orbitVel = 0
                isDraggingInteractive = true
                let phi = AmgiLogoGeometry.orbitPhaseAtViewBoxPoint(
                    p,
                    swingDegrees: motion.swingDeg,
                    flatDegrees: motion.totalFlatDegrees
                )
                motion.lastSparkPhi = phi
                motion.pushScalar(motion.orbitPhase, at: now)
                triggerLightHaptic()
                return
            }
        }

        // 2. A point of the star (rubber-band stretch + flick-spin)
        let q = AmgiLogoGeometry.rotatePoint(
            p,
            around: AmgiLogoGeometry.starCenter,
            degrees: -motion.totalStarRotation
        )
        var bestTip = 0
        var bestDist = Double.greatestFiniteMagnitude
        for (idx, tip) in AmgiLogoGeometry.baseTips.enumerated() {
            let d = hypot(Double(q.x - tip.x), Double(q.y - tip.y))
            if d < bestDist {
                bestDist = d
                bestTip = idx
            }
        }
        if bestDist < 66.0 && !animStretch {
            // A point is a handle: drag to turn the star, flick to spin it, tap to begin.
            motion.grabMode = .star
            motion.starStartDeg = motion.starDeg
            motion.startAngle = motion.angleAt(p, center: AmgiLogoGeometry.starCenter)
            motion.pushScalar(motion.starDeg, at: now)
            if canStart {
                isPressingStar = true
                triggerLightHaptic()
            }
            return
        }
        if bestDist < 66.0 {
            motion.grabMode = .tip
            motion.stretchedTip = bestTip
            motion.isStretching = true
            motion.stretchDx = 0
            motion.stretchDy = 0
            motion.stretchVx = 0
            motion.stretchVy = 0
            motion.pushPoint(p, at: now)
            isDraggingInteractive = true
            return
        }

        // 3. The star body: press (long-press holds dip, release opens), or drag to rotate/fling
        let starPathVB = AmgiLogoGeometry.starPath(in: AmgiLogoGeometry.viewBoxSize)
        if starPathVB.contains(q) {
            motion.grabMode = .star
            motion.starStartDeg = motion.starDeg
            motion.startAngle = motion.angleAt(p, center: AmgiLogoGeometry.starCenter)
            motion.pushScalar(motion.starDeg, at: now)
            if canStart {
                isPressingStar = true
                triggerLightHaptic()
            }
            return
        }

        // 4. The orbit ring (sideways gyroscope swing or up/down flat-plate turn)
        if AmgiLogoGeometry.isPointOnRing(
            p,
            swingDegrees: motion.swingDeg,
            flatDegrees: motion.totalFlatDegrees
        ) {
            motion.grabMode = .ring
            motion.isRingHeld = true
            motion.swingVel = 0
            motion.flatVel = 0
            motion.ringStartSwing = motion.swingDeg
            motion.ringStartFlat = motion.flatDeg
            motion.startAngle = motion.angleAt(p, center: AmgiLogoGeometry.orbitCenter)
            isDraggingInteractive = true
            return
        }

        // Fallback: allow tapping anywhere near the center to press the star
        let distCenter = hypot(Double(p.x - AmgiLogoGeometry.starCenter.x), Double(p.y - AmgiLogoGeometry.starCenter.y))
        if distCenter < 150.0 {
            motion.grabMode = .star
            motion.starStartDeg = motion.starDeg
            motion.startAngle = motion.angleAt(p, center: AmgiLogoGeometry.starCenter)
            motion.pushScalar(motion.starDeg, at: now)
            if canStart {
                isPressingStar = true
                triggerLightHaptic()
            }
        }
    }

    private func updateGrab(at p: CGPoint, now: TimeInterval) {
        let moved = hypot(Double(p.x - motion.startViewBox.x), Double(p.y - motion.startViewBox.y))
        motion.maxMoved = max(motion.maxMoved, moved)

        switch motion.grabMode {
        case .spark:
            let phi = AmgiLogoGeometry.orbitPhaseAtViewBoxPoint(
                p,
                swingDegrees: motion.swingDeg,
                flatDegrees: motion.totalFlatDegrees
            )
            var d = phi - motion.lastSparkPhi
            d = atan2(sin(d), cos(d))
            motion.orbitPhase += d
            motion.lastSparkPhi = phi
            motion.pushScalar(motion.orbitPhase, at: now)

        case .tip:
            let raw = AmgiLogoGeometry.rotatePoint(
                CGPoint(
                    x: p.x - motion.startViewBox.x + AmgiLogoGeometry.starCenter.x,
                    y: p.y - motion.startViewBox.y + AmgiLogoGeometry.starCenter.y
                ),
                around: AmgiLogoGeometry.starCenter,
                degrees: -motion.totalStarRotation
            )
            let rx = Double(raw.x - AmgiLogoGeometry.starCenter.x)
            let ry = Double(raw.y - AmgiLogoGeometry.starCenter.y)
            let len = hypot(rx, ry)
            let scale = len > 0.001 ? 120.0 * (1.0 - exp(-len / 120.0)) / len : 0.0
            motion.stretchDx = rx * scale
            motion.stretchDy = ry * scale
            motion.pushPoint(p, at: now)

        case .star:
            if !motion.isTurningStar && motion.maxMoved > 18.0 {
                motion.isTurningStar = true
                motion.isStarHeld = true
                motion.starVel = 0
                isPressingStar = false
                isDraggingInteractive = true
            }
            if motion.isTurningStar {
                let a = motion.angleAt(p, center: AmgiLogoGeometry.starCenter)
                let d = motion.unwrapDegrees(a - (motion.lastAngle ?? motion.startAngle))
                motion.accumAngle += d
                motion.lastAngle = a
                motion.starDeg = motion.starStartDeg + motion.accumAngle
                motion.pushScalar(motion.starDeg, at: now)
            } else {
                let inBounds = hypot(Double(p.x - AmgiLogoGeometry.starCenter.x), Double(p.y - AmgiLogoGeometry.starCenter.y)) < 232.0
                if canStart && isPressingStar != inBounds {
                    isPressingStar = inBounds
                }
            }

        case .ring:
            if motion.ringKind == .undecided && motion.maxMoved > 16.0 {
                let dx = abs(Double(p.x - motion.startViewBox.x))
                let dy = abs(Double(p.y - motion.startViewBox.y))
                motion.ringKind = dx >= dy * 1.15 ? .swing : .turn
            }
            if motion.ringKind == .swing {
                motion.swingDeg = motion.ringStartSwing + Double(p.x - motion.startViewBox.x) * 0.55
                motion.pushScalar(motion.swingDeg, at: now)
            } else if motion.ringKind == .turn {
                let a = motion.angleAt(p, center: AmgiLogoGeometry.orbitCenter)
                let d = motion.unwrapDegrees(a - (motion.lastAngle ?? motion.startAngle))
                motion.accumAngle += d
                motion.lastAngle = a
                motion.flatDeg = motion.ringStartFlat + motion.accumAngle
                motion.pushScalar(motion.flatDeg, at: now)
            }

        case .none:
            break
        }
    }

    private func endGrab(at p: CGPoint) {
        let mode = motion.grabMode
        motion.grabMode = .none
        isDraggingInteractive = false

        switch mode {
        case .spark:
            motion.isSparkHeld = false
            let v = motion.scalarVelocity()
            motion.orbitVel = abs(v) > 0.6 ? max(-16.0, min(16.0, v)) : 0.0

        case .tip:
            motion.isStretching = false
            if motion.maxMoved < 14.0 {
                if canStart {
                    onBeginSession()
                } else {
                    motion.triggerWobble()
                }
            } else if motion.pointHist.count >= 2,
                      let a = motion.pointHist.first,
                      let b = motion.pointHist.last {
                let span = max(0.016, b.1 - a.1)
                let vx = Double(b.0.x - a.0.x) / span
                let vy = Double(b.0.y - a.0.y) / span
                let baseTip = AmgiLogoGeometry.baseTips[motion.stretchedTip]
                let curTip = CGPoint(x: baseTip.x + CGFloat(motion.stretchDx), y: baseTip.y + CGFloat(motion.stretchDy))
                let tw = AmgiLogoGeometry.rotatePoint(curTip, around: AmgiLogoGeometry.starCenter, degrees: motion.totalStarRotation)
                let rx = Double(tw.x - AmgiLogoGeometry.starCenter.x)
                let ry = Double(tw.y - AmgiLogoGeometry.starCenter.y)
                let r2 = max(1.0, rx * rx + ry * ry)
                let wd = (rx * vy - ry * vx) / r2 * 180.0 / .pi
                if abs(wd) > 80.0 {
                    motion.starVel += max(-1440.0, min(1440.0, wd * 1.2))
                }
            }

        case .star:
            let wasPressed = isPressingStar
            isPressingStar = false
            if motion.isTurningStar {
                motion.isStarHeld = false
                let v = motion.scalarVelocity()
                if abs(v) > 60.0 {
                    motion.starVel = max(-1440.0, min(1440.0, v))
                }
            } else {
                let inBounds = hypot(Double(p.x - AmgiLogoGeometry.starCenter.x), Double(p.y - AmgiLogoGeometry.starCenter.y)) < 232.0
                if inBounds {
                    if canStart && wasPressed {
                        onBeginSession()
                    } else if !canStart {
                        motion.triggerWobble()
                    }
                }
            }

        case .ring:
            motion.isRingHeld = false
            if motion.maxMoved < 12.0 {
                let sign: Double = p.x < AmgiLogoGeometry.orbitCenter.x ? 1.0 : -1.0
                motion.triggerWobble(sign: sign)
            } else {
                let v = motion.scalarVelocity()
                if abs(v) > 40.0 {
                    if motion.ringKind == .turn {
                        motion.flatVel = max(-1440.0, min(1440.0, v))
                    } else {
                        motion.swingVel = max(-1440.0, min(1440.0, v))
                    }
                }
            }

        case .none:
            isPressingStar = false
        }
    }

    private func triggerLightHaptic() {
        #if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        #endif
    }

    // MARK: - Calm Celestial Sky Canvas

    private func celestialSkyCanvas(elapsed: TimeInterval) -> some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }
            let isLight = colorScheme == .light
            let starColor = isLight ? palette.accent : palette.textPrimary

            // 1. 14 faint background micro-stars (slow twinkle)
            for i in 0..<14 {
                let fx = pseudoUnit(seed: i * 31 + 7)
                let fy = 0.08 + pseudoUnit(seed: i * 47 + 13) * 0.78
                let r = 0.8 + pseudoUnit(seed: i * 19 + 3) * 1.1
                let speed = 0.30 + pseudoUnit(seed: i * 23 + 5) * 0.35
                let phase = pseudoUnit(seed: i * 11 + 2) * 2.0 * .pi
                let alpha = (isLight ? 0.13 : 0.18) * (0.45 + 0.55 * sin(elapsed * speed + phase))
                var dCtx = context
                dCtx.opacity = alpha
                dCtx.fill(
                    Path(ellipseIn: CGRect(x: fx * size.width - r, y: fy * size.height - r, width: r * 2, height: r * 2)),
                    with: .color(starColor)
                )
            }

            // 2. Calm 4-point sparkles (3 staggered slots, around star and sky)
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.50)
            for slot in 0..<3 {
                let period = 4.4 + Double(slot) * 1.35
                let shifted = elapsed + Double(slot) * 2.1
                let cycleIndex = Int(floor(shifted / period))
                let localT = shifted.truncatingRemainder(dividingBy: period)
                let activeDur = 2.6
                guard localT < activeDur else { continue }

                let u = localT / activeDur
                let env = sin(u * .pi)
                let alpha = env * env * (isLight ? 0.62 : 0.84)

                let seed = cycleIndex * 97 + slot * 37 + 11
                let nearStar = (slot < 2)
                let pt: CGPoint
                if nearStar {
                    let ang = pseudoUnit(seed: seed) * 2.0 * .pi
                    let rad = 74.0 + pseudoUnit(seed: seed + 1) * 78.0
                    pt = CGPoint(
                        x: center.x + CGFloat(cos(ang) * rad),
                        y: center.y + CGFloat(sin(ang) * rad * 0.72)
                    )
                } else {
                    pt = CGPoint(
                        x: size.width * (0.12 + 0.76 * pseudoUnit(seed: seed + 2)),
                        y: size.height * (0.14 + 0.64 * pseudoUnit(seed: seed + 3))
                    )
                }
                let radius = CGFloat((nearStar ? 5.2 : 3.8) * (0.72 + 0.32 * env))
                let col = (seed % 2 == 0) ? palette.accent : starColor
                var sCtx = context
                sCtx.opacity = alpha
                sCtx.fill(fourPointSparkle(at: pt, radius: radius), with: .color(col))
            }

            // 3. Occasional shooting star (every ~14.5 seconds, delicate tapered streak)
            let shootPeriod = 14.5
            let shootShifted = elapsed + 5.5
            let shootIndex = Int(floor(shootShifted / shootPeriod))
            let shootLocal = shootShifted.truncatingRemainder(dividingBy: shootPeriod)
            let shootDur = 0.78
            if shootLocal < shootDur {
                let u = shootLocal / shootDur
                let alpha = sin(u * .pi) * (isLight ? 0.55 : 0.80)
                let seed = shootIndex * 53 + 19
                let fromLeft = (seed % 3) != 0
                let startX = fromLeft
                    ? size.width * (0.08 + 0.36 * pseudoUnit(seed: seed))
                    : size.width * (0.56 + 0.34 * pseudoUnit(seed: seed))
                let startY = size.height * (0.10 + 0.28 * pseudoUnit(seed: seed + 1))
                let angle = fromLeft
                    ? (0.46 + 0.22 * pseudoUnit(seed: seed + 2))
                    : (.pi - 0.46 - 0.22 * pseudoUnit(seed: seed + 2))
                let dist = CGFloat(155.0 * u)
                let head = CGPoint(
                    x: startX + CGFloat(cos(angle)) * dist,
                    y: startY + CGFloat(sin(angle)) * dist
                )
                let tailLen: CGFloat = 54
                let tail = CGPoint(
                    x: head.x - CGFloat(cos(angle)) * tailLen,
                    y: head.y - CGFloat(sin(angle)) * tailLen
                )
                var streak = Path()
                streak.move(to: tail)
                streak.addLine(to: head)
                var stCtx = context
                stCtx.opacity = alpha
                stCtx.stroke(
                    streak,
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: .clear, location: 0),
                            .init(color: palette.accent.opacity(0.85), location: 0.65),
                            .init(color: starColor, location: 1),
                        ]),
                        startPoint: tail,
                        endPoint: head
                    ),
                    style: StrokeStyle(lineWidth: 1.6, lineCap: .round)
                )
            }
        }
    }

    private func fourPointSparkle(at center: CGPoint, radius r: CGFloat) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: center.x, y: center.y - r))
        path.addQuadCurve(to: CGPoint(x: center.x + r, y: center.y), control: center)
        path.addQuadCurve(to: CGPoint(x: center.x, y: center.y + r), control: center)
        path.addQuadCurve(to: CGPoint(x: center.x - r, y: center.y), control: center)
        path.addQuadCurve(to: CGPoint(x: center.x, y: center.y - r), control: center)
        path.closeSubpath()
        return path
    }

    private func pseudoUnit(seed: Int) -> Double {
        let x = sin(Double(seed) * 12.9898 + 78.233) * 43758.5453
        return x - floor(x)
    }
}
