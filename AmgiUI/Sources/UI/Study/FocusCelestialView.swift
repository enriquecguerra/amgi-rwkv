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

    // Free 3D ring: its pose, its spin (radians per second about any axis) and the trackball grab
    var ringPose = AmgiRingPose.rest
    var ringSpin = SIMD3<Double>(0, 0, 0)
    var ballPrev = SIMD3<Double>(0, 0, 1)
    var rollHist: [(SIMD3<Double>, TimeInterval)] = []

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

    // Dragging the star's body moves it round the screen (points, relative to its home in the ring)
    var grabFromTip = false
    var isMovingStar = false
    var starOffX = 0.0, starOffY = 0.0
    var starOffVX = 0.0, starOffVY = 0.0
    var starOffStartX = 0.0, starOffStartY = 0.0
    var logoScale = 0.375
    var starBounds = CGRect(x: -1000, y: -1000, width: 2000, height: 2000)
    var isStarLoose: Bool { abs(starOffX) > 0.5 || abs(starOffY) > 0.5 || isMovingStar }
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
                ringSpinStep(h)
            }

            if !isMovingStar { looseStarStep(h) }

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

    /// A thrown star glides, bounces off the screen edges, and once slow is pulled gently back into the ring.
    func looseStarStep(_ h: Double) {
        guard starOffX != 0 || starOffY != 0 || starOffVX != 0 || starOffVY != 0 else { return }
        let drag = exp(-1.3 * h)
        starOffVX *= drag
        starOffVY *= drag
        let speed = (starOffVX * starOffVX + starOffVY * starOffVY).squareRoot()
        if speed < 260 {
            starOffVX += (-24.0 * starOffX - 7.0 * starOffVX) * h
            starOffVY += (-24.0 * starOffY - 7.0 * starOffVY) * h
        }
        starOffX += starOffVX * h
        starOffY += starOffVY * h
        let b = starBounds
        if starOffX < Double(b.minX) { starOffX = Double(b.minX); starOffVX = abs(starOffVX) * 0.6 }
        if starOffX > Double(b.maxX) { starOffX = Double(b.maxX); starOffVX = -abs(starOffVX) * 0.6 }
        if starOffY < Double(b.minY) { starOffY = Double(b.minY); starOffVY = abs(starOffVY) * 0.6 }
        if starOffY > Double(b.maxY) { starOffY = Double(b.maxY); starOffVY = -abs(starOffVY) * 0.6 }
        if abs(starOffX) < 0.3 && abs(starOffY) < 0.3 && abs(starOffVX) < 2 && abs(starOffVY) < 2 {
            starOffX = 0; starOffY = 0; starOffVX = 0; starOffVY = 0
        }
    }

    // MARK: Free ring

    private static func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { a.x * b.x + a.y * b.y + a.z * b.z }
    private static func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
    }
    private static func unit(_ a: SIMD3<Double>) -> SIMD3<Double> {
        let l = dot(a, a).squareRoot()
        return l > 1e-12 ? a / l : a
    }
    /// Rodrigues rotation of v about a unit axis.
    private static func rotate(_ v: SIMD3<Double>, about k: SIMD3<Double>, by angle: Double) -> SIMD3<Double> {
        let c = cos(angle), s = sin(angle)
        let a: SIMD3<Double> = v * c
        let b: SIMD3<Double> = cross(k, v) * s
        let d: SIMD3<Double> = k * (dot(k, v) * (1 - c))
        return a + b + d
    }

    func turnRing(axis: SIMD3<Double>, angle: Double) {
        guard abs(angle) > 1e-9 else { return }
        let n = Self.unit(Self.rotate(ringPose.normal, about: axis, by: angle))
        var u = Self.rotate(ringPose.axis, about: axis, by: angle)
        u = Self.unit(u - n * Self.dot(u, n))
        ringPose = AmgiRingPose(normal: n, axis: u)
    }

    /// The spin slows by itself; once slow, a spring tips the ring's face back to the logo's tilt.
    /// A ring looks the same flipped over, so it settles to whichever face is nearer.
    func ringSpinStep(_ h: Double) {
        ringSpin *= exp(-0.9 * h)
        let speed = Self.dot(ringSpin, ringSpin).squareRoot()
        if speed < 2.6 {
            let rest = AmgiRingPose.rest.normal
            let n = ringPose.normal
            let target = Self.dot(n, rest) >= 0 ? rest : -rest
            let torque = Self.cross(n, target)
            let wn = Self.dot(ringSpin, n)
            let perp = ringSpin - n * wn
            // Split into typed steps: one long SIMD expression is too slow for the type checker.
            let pull: SIMD3<Double> = torque * 30.0
            let dampSide: SIMD3<Double> = perp * 6.5
            let dampTwist: SIMD3<Double> = n * (wn * 4.0)
            let accel: SIMD3<Double> = pull - dampSide - dampTwist
            ringSpin += accel * h
        }
        let w = Self.dot(ringSpin, ringSpin).squareRoot()
        if w > 1e-6 { turnRing(axis: ringSpin / w, angle: w * h) }
    }

    /// The grab point on an invisible ball around the ring, in viewBox units (x right, y down, z towards you).
    func ballPoint(_ p: CGPoint) -> SIMD3<Double> {
        let r = Double(AmgiLogoGeometry.orbitOuterRadii.width) * 1.02
        let x = Double(p.x - AmgiLogoGeometry.orbitCenter.x) / r
        let y = Double(p.y - AmgiLogoGeometry.orbitCenter.y) / r
        let d = x * x + y * y
        return d < 1 ? SIMD3(x, y, (1 - d).squareRoot()) : Self.unit(SIMD3(x, y, 0))
    }

    /// Rolls the ball from the previous grab point to this one.
    func roll(to p: CGPoint, at now: TimeInterval) {
        let b = ballPoint(p)
        let axis = Self.cross(ballPrev, b)
        let s = Self.dot(axis, axis).squareRoot()
        if s > 1e-6 {
            let angle = atan2(s, Self.dot(ballPrev, b))
            turnRing(axis: axis / s, angle: angle)
            rollHist.append((axis / s * angle, now))
            if rollHist.count > 12 { rollHist.removeFirst() }
        }
        ballPrev = b
    }

    /// The last tenth of a second of rolling becomes a spin about that axis, either way round.
    func flingRing(at now: TimeInterval) {
        let recent = rollHist.filter { now - $0.1 < 0.11 }
        guard let first = recent.first else { return }
        let span = max(0.03, now - first.1)
        var sum = SIMD3<Double>(0, 0, 0)
        for r in recent { sum += r.0 }
        sum /= span
        let w = Self.dot(sum, sum).squareRoot()
        ringSpin = w > 25 ? sum * (25 / w) : sum
    }
    var totalFlatDegrees: Double { wobbleDeg + swayDeg }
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
                    // The same grey spinner the other tabs show when pulled.
                    ProgressView()
                        .progressViewStyle(.circular)
                        .tint(Color.secondary)
                        .opacity(isRefreshing ? 1 : Double(min(1, pullOffset / 64)))
                        .padding(.top, max(4, pullOffset / 2 - 10))
                    Spacer()
                }
                .allowsHitTesting(false)
            }

            if !reduceMotion && !gravityOn {
                TimelineView(.animation) { _ in
                    looseStarLayer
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

    /// The star when it has been dragged out of the ring, drawn over the whole page.
    private var looseStarLayer: some View {
        let loose = motion.isStarLoose
        let ox = motion.starOffX, oy = motion.starOffY
        let rot = motion.totalStarRotation
        let frame = logoFrame
        let (s, o) = AmgiLogoGeometry.scaleTransform(in: canvasSize, logicalSize: logicalLogoSize)
        let ink = palette.textPrimary
        let accent = palette.accent
        return Canvas { ctx, _ in
            guard loose, frame.width > 1 else { return }
            let star = AmgiLogoGeometry.starPath(in: AmgiLogoGeometry.viewBoxSize, rotationDegrees: rot)
            let t = CGAffineTransform(scaleX: s, y: s)
                .concatenating(CGAffineTransform(translationX: frame.minX + o.x + CGFloat(ox), y: frame.minY + o.y + CGFloat(oy)))
            let c = CGPoint(
                x: frame.minX + o.x + AmgiLogoGeometry.starCenter.x * s + CGFloat(ox),
                y: frame.minY + o.y + AmgiLogoGeometry.starCenter.y * s + CGFloat(oy)
            )
            let r: CGFloat = 120
            var g = ctx
            g.opacity = 0.18
            g.fill(
                Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                with: .radialGradient(Gradient(colors: [accent, accent.opacity(0)]), center: c, startRadius: 0, endRadius: r)
            )
            ctx.fill(star.applying(t), with: .color(ink))
        }
    }

    // MARK: - Pull to refresh

    /// Pulling down from anywhere on the page (outside the star) refreshes. Pushing up does nothing.
    private var pullToRefreshGesture: some Gesture {
        DragGesture(minimumDistance: 14)
            .onChanged { value in
                // Drags that start on the star, its ring or a loose star belong to them, not to refresh.
                guard !gravityOn, !isRefreshing, motion.grabMode == .none, !motion.isStarLoose,
                      !logoFrame.contains(value.startLocation) else { return }
                let dy = value.translation.height
                pullOffset = dy > 0 ? 110 * (1 - exp(-dy / 160)) : 0
            }
            .onEnded { value in
                guard !gravityOn, !isRefreshing, !logoFrame.contains(value.startLocation) else {
                    if pullOffset != 0 { withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { pullOffset = 0 } }
                    return
                }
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
        let (ls, lo) = AmgiLogoGeometry.scaleTransform(in: canvasSize, logicalSize: logicalLogoSize)
        motion.logoScale = Double(ls)
        if rootSize.width > 10 && logoFrame.width > 10 {
            let home = CGPoint(
                x: logoFrame.minX + lo.x + AmgiLogoGeometry.starCenter.x * ls,
                y: logoFrame.minY + lo.y + AmgiLogoGeometry.starCenter.y * ls
            )
            let m: CGFloat = 46
            motion.starBounds = CGRect(
                x: m - home.x, y: m - home.y,
                width: max(1, rootSize.width - 2 * m), height: max(1, rootSize.height - 2 * m)
            )
        }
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
            starOpacity: motion.isStarLoose ? 0 : (idle ? 0.60 : 1.0),
            starScale: breathe,
            starRotationDegrees: motion.totalStarRotation,
            stretchedTipIndex: motion.isStretched ? motion.stretchedTip : nil,
            stretchedTipOffset: CGSize(width: motion.stretchDx, height: motion.stretchDy),
            orbitOpacity: idle ? 0.60 : 1.0,
            pose: motion.ringPose,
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
                pose: motion.ringPose,
                flatDegrees: motion.totalFlatDegrees
            )
            if hypot(Double(p.x - sp.x), Double(p.y - sp.y)) < 62.0 {
                motion.grabMode = .spark
                motion.isSparkHeld = true
                motion.orbitVel = 0
                isDraggingInteractive = true
                let phi = AmgiLogoGeometry.orbitPhaseAtViewBoxPoint(
                    p,
                    pose: motion.ringPose,
                    flatDegrees: motion.totalFlatDegrees
                )
                motion.lastSparkPhi = phi
                motion.pushScalar(motion.orbitPhase, at: now)
                triggerLightHaptic()
                return
            }
        }

        // 2. The front of the ring passes over the star, so a touch on that band takes the ring, not the star.
        if AmgiLogoGeometry.isPointOnRingFront(
            p,
            pose: motion.ringPose,
            flatDegrees: motion.totalFlatDegrees
        ) {
            beginRingGrab(at: p)
            return
        }

        // 3. A point of the star (rubber-band stretch + flick-spin)
        motion.isMovingStar = false
        // Where the star actually is, if it has been dragged out of the ring.
        let pStar = CGPoint(
            x: p.x - CGFloat(motion.starOffX / motion.logoScale),
            y: p.y - CGFloat(motion.starOffY / motion.logoScale)
        )
        let q = AmgiLogoGeometry.rotatePoint(
            pStar,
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
            motion.grabFromTip = true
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
            motion.grabFromTip = false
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
            pose: motion.ringPose,
            flatDegrees: motion.totalFlatDegrees
        ) {
            beginRingGrab(at: p)
            return
        }

        // Fallback: allow tapping anywhere near the center to press the star
        let distCenter = hypot(Double(p.x - AmgiLogoGeometry.starCenter.x), Double(p.y - AmgiLogoGeometry.starCenter.y))
        if distCenter < 150.0 {
            motion.grabMode = .star
            motion.grabFromTip = false
            motion.starStartDeg = motion.starDeg
            motion.startAngle = motion.angleAt(p, center: AmgiLogoGeometry.starCenter)
            motion.pushScalar(motion.starDeg, at: now)
            if canStart {
                isPressingStar = true
                triggerLightHaptic()
            }
        }
    }

    private func beginRingGrab(at p: CGPoint) {
        motion.grabMode = .ring
        motion.isRingHeld = true
        motion.ringSpin = SIMD3(0, 0, 0)
        motion.rollHist.removeAll(keepingCapacity: true)
        motion.ballPrev = motion.ballPoint(p)
        isDraggingInteractive = true
    }

    private func updateGrab(at p: CGPoint, now: TimeInterval) {
        let moved = hypot(Double(p.x - motion.startViewBox.x), Double(p.y - motion.startViewBox.y))
        motion.maxMoved = max(motion.maxMoved, moved)

        switch motion.grabMode {
        case .spark:
            let phi = AmgiLogoGeometry.orbitPhaseAtViewBoxPoint(
                p,
                pose: motion.ringPose,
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
            if !motion.isTurningStar && !motion.isMovingStar && motion.maxMoved > 18.0 && !motion.grabFromTip {
                // Dragged by its body: the star comes out of the ring and follows the finger.
                motion.isMovingStar = true
                motion.starOffStartX = motion.starOffX
                motion.starOffStartY = motion.starOffY
                motion.starOffVX = 0
                motion.starOffVY = 0
                motion.pointHist.removeAll(keepingCapacity: true)
                isPressingStar = false
                isDraggingInteractive = true
            }
            if motion.isMovingStar {
                motion.starOffX = motion.starOffStartX + Double(p.x - motion.startViewBox.x) * motion.logoScale
                motion.starOffY = motion.starOffStartY + Double(p.y - motion.startViewBox.y) * motion.logoScale
                motion.pushPoint(p, at: now)
                return
            }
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
            // A trackball: sideways swings the ring, the middle up or down skips it like a rope,
            // round an end turns it flat, and anything in between mixes them.
            motion.roll(to: p, at: now)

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
            if motion.isMovingStar {
                // Thrown: keep the finger's speed, then bounce round and drift home.
                motion.isMovingStar = false
                if motion.pointHist.count >= 2, let a = motion.pointHist.first, let b = motion.pointHist.last {
                    let span = max(0.016, b.1 - a.1)
                    var vx = Double(b.0.x - a.0.x) / span * motion.logoScale
                    var vy = Double(b.0.y - a.0.y) / span * motion.logoScale
                    let sp = (vx * vx + vy * vy).squareRoot()
                    if sp > 1600 { vx *= 1600 / sp; vy *= 1600 / sp }
                    motion.starOffVX = vx
                    motion.starOffVY = vy
                }
            } else if motion.isTurningStar {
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
                motion.flingRing(at: Date().timeIntervalSinceReferenceDate)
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
