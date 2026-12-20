//
//  FocusCelestialView.swift
//  UI
//
//  Interactive Focus layout for Today: weighted time-of-day greeting,
//  gradual teal glow, calm celestial effects (sparkles, shooting stars,
//  slow specular shine, orbit comet bead, faint starfield, gentle breathing),
//  and 120 Hz spring-physics star and ring gestures.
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

private enum LogoInteractionMode {
    case idle
    case pressingStar
    case gyroscope
    case flatPlate
}

/// Frame-stepped spring and inertia physics for the Focus logo's ring and press states.
/// Mutating properties on a plain class avoids triggering SwiftUI state invalidations
/// while TimelineView renders every frame smoothly at native 60/120 Hz.
@MainActor
private final class FocusMotionEngine {
    var swingDeg: Double = 0
    var swingVel: Double = 0
    var flatDeg: Double = 0
    var flatVel: Double = 0
    var wobbleDeg: Double = 0
    var wobbleVel: Double = 0

    var isHeldRing = false
    var lastTick: TimeInterval?

    func step(now: TimeInterval) {
        guard let prev = lastTick else {
            lastTick = now
            return
        }
        let dt = min(0.05, max(0.0, now - prev))
        lastTick = now
        guard dt > 0 else { return }

        if !isHeldRing {
            // Gyroscope 3D swing: coast with fling velocity, then spring to nearest 360 multiple.
            let swingTarget = (swingDeg / 360.0).rounded() * 360.0
            let swingSpringK = 22.0
            let swingDamping = 6.2
            let swingAcc = -swingSpringK * (swingDeg - swingTarget) - swingDamping * swingVel
            swingVel += swingAcc * dt
            swingDeg += swingVel * dt
            if abs(swingDeg - swingTarget) < 0.04 && abs(swingVel) < 0.08 {
                swingDeg = 0
                swingVel = 0
            }

            // Flat plate turn: coast with fling velocity, then spring to nearest 360 multiple.
            let flatTarget = (flatDeg / 360.0).rounded() * 360.0
            let flatSpringK = 22.0
            let flatDamping = 6.4
            let flatAcc = -flatSpringK * (flatDeg - flatTarget) - flatDamping * flatVel
            flatVel += flatAcc * dt
            flatDeg += flatVel * dt
            if abs(flatDeg - flatTarget) < 0.04 && abs(flatVel) < 0.08 {
                flatDeg = 0
                flatVel = 0
            }
        }

        // Gentle spring wobble (e.g. tapping when nothing is due)
        let wobbleAcc = -110.0 * wobbleDeg - 10.5 * wobbleVel
        wobbleVel += wobbleAcc * dt
        wobbleDeg += wobbleVel * dt
        if abs(wobbleDeg) < 0.03 && abs(wobbleVel) < 0.06 {
            wobbleDeg = 0
            wobbleVel = 0
        }
    }

    func triggerWobble() {
        wobbleVel += 125.0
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

    @State private var greeting: String = FocusGreetingPicker.pickGreeting()
    @State private var dateLabel: String = FocusGreetingPicker.formattedDate()
    @State private var glowOpacity: Double = 0
    @State private var glowScale: CGFloat = 0.84

    @State private var interactionMode: LogoInteractionMode = .idle
    @State private var isPressingStar = false
    @State private var isDraggingRing = false
    @State private var dragStartSwing: Double = 0
    @State private var dragStartFlat: Double = 0
    @State private var lastDragLocation: CGPoint?
    @State private var lastDragTime: TimeInterval?
    @State private var estimatedVelocity: CGSize = .zero
    @State private var startTime: Date = Date()
    @State private var motion = FocusMotionEngine()

    private let logoSize = CGSize(width: 240, height: 154)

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
        ScrollView {
            ZStack {
                // Background celestial sky: faint starfield dust, calm sparkles, rare shooting stars
                if !reduceMotion {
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
                        Text(greeting)
                            .amgiFont(.displayHero)
                            .foregroundStyle(palette.textPrimary)
                    }
                    .padding(.top, AmgiSpacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Spacer(minLength: AmgiSpacing.xl)

                    // Centerpiece star + orbit ring + gradual teal glow
                    ZStack {
                        RadialGradient(
                            colors: [
                                palette.accent.opacity(colorScheme == .dark ? (isPressingStar ? 0.30 : 0.24) : (isPressingStar ? 0.22 : 0.16)),
                                palette.accent.opacity(colorScheme == .dark ? (isPressingStar ? 0.13 : 0.10) : (isPressingStar ? 0.09 : 0.06)),
                                palette.accent.opacity(0),
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: 205
                        )
                        .frame(width: 410, height: 410)
                        .scaleEffect(glowScale * (isPressingStar ? 1.04 : 1.0))
                        .opacity(glowOpacity)
                        .animation(.easeOut(duration: 0.22), value: isPressingStar)
                        .allowsHitTesting(false)

                        interactiveLogo
                            .opacity(launchOverlayActive ? 0 : 1)
                            .background(
                                GeometryReader { proxy in
                                    Color.clear.preference(
                                        key: FocusStarFramePreferenceKey.self,
                                        value: proxy.frame(in: .global)
                                    )
                                }
                            )
                    }
                    .frame(maxWidth: .infinity)

                    Spacer(minLength: AmgiSpacing.lg)

                    // Quiet hint below star
                    Text(canStart ? "Tap the star to begin" : "All caught up")
                        .amgiFont(.caption)
                        .foregroundStyle(palette.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, AmgiSpacing.xl)
                }
                .padding(.horizontal, AmgiSpacing.screenHorizontal)
            }
            .frame(maxWidth: .infinity)
            .containerRelativeFrame(.vertical) { height, _ in max(height, 340) }
        }
        .scrollDisabled(isDraggingRing)
        .amgiPageBackground()
        .refreshable {
            dateLabel = FocusGreetingPicker.formattedDate()
            await onRefresh()
        }
        .onAppear {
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
    }

    private func bloomGlow(delay: Double) {
        glowOpacity = 0
        glowScale = 0.84
        withAnimation(.easeOut(duration: reduceMotion ? 0.25 : 1.05).delay(reduceMotion ? 0 : delay)) {
            glowOpacity = 1.0
            glowScale = 1.0
        }
    }

    @ViewBuilder
    private var interactiveLogo: some View {
        let pageBG = palette.pageBackground(for: colorScheme)
        let content = Group {
            if reduceMotion {
                AmgiVectorLogo(
                    inkColor: palette.textPrimary,
                    cutColor: pageBG,
                    accentColor: palette.accent
                )
            } else {
                TimelineView(.animation) { timeline in
                    let now = timeline.date.timeIntervalSinceReferenceDate
                    let _ = motion.step(now: now)
                    let t = timeline.date.timeIntervalSince(startTime)
                    let breathe = 1.0 + 0.014 * sin(t * 2.0 * .pi / 6.5)
                    let cometPhase = (t * 2.0 * .pi / 16.0).truncatingRemainder(dividingBy: 2.0 * .pi)
                    // Slow 1.65s specular shine once every 12.5 seconds
                    let shineCycle = t.truncatingRemainder(dividingBy: 12.5)
                    let shineProgress: Double? = (shineCycle >= 3.0 && shineCycle <= 4.65)
                        ? (shineCycle - 3.0) / 1.65
                        : nil

                    AmgiVectorLogo(
                        inkColor: palette.textPrimary,
                        cutColor: pageBG,
                        accentColor: palette.accent,
                        starScale: CGFloat(breathe),
                        swingDegrees: motion.swingDeg,
                        flatDegrees: motion.flatDeg + motion.wobbleDeg,
                        shineProgress: shineProgress,
                        cometPhase: cometPhase
                    )
                }
            }
        }

        content
            .frame(width: logoSize.width, height: logoSize.height)
            .scaleEffect(isPressingStar ? 0.93 : 1.0)
            .animation(.spring(response: 0.24, dampingFraction: 0.72), value: isPressingStar)
            .contentShape(Rectangle().inset(by: -18))
            .highPriorityGesture(unifiedLogoGesture)
            .accessibilityElement()
            .accessibilityLabel(canStart ? "Begin Session" : "All caught up")
            .accessibilityHint(canStart ? "Starts studying your due cards" : "No cards due right now")
            .accessibilityAddTraits(canStart ? .isButton : [])
    }

    /// Unified touch gesture:
    /// - Touch-down immediately dips the star and brightens the glow (long press holds the dip).
    /// - Lifting inside the hit bounds opens the session (or wobbles if nothing is due).
    /// - Dragging more than 12pt transitions smoothly into 3D gyroscope swing (sideways)
    ///   or flat-plate rotation (up/down) with real fling velocity on release.
    private var unifiedLogoGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let now = Date().timeIntervalSinceReferenceDate
                if let prevLoc = lastDragLocation, let prevT = lastDragTime {
                    let dt = max(0.008, now - prevT)
                    let vx = (value.location.x - prevLoc.x) / dt
                    let vy = (value.location.y - prevLoc.y) / dt
                    estimatedVelocity = CGSize(
                        width: estimatedVelocity.width * 0.45 + vx * 0.55,
                        height: estimatedVelocity.height * 0.45 + vy * 0.55
                    )
                }
                lastDragLocation = value.location
                lastDragTime = now

                let dx = value.translation.width
                let dy = value.translation.height
                let dist = hypot(dx, dy)

                if interactionMode == .idle {
                    interactionMode = .pressingStar
                    if canStart {
                        isPressingStar = true
                        triggerLightHaptic()
                    }
                    dragStartSwing = motion.swingDeg
                    dragStartFlat = motion.flatDeg
                }

                if interactionMode == .pressingStar && dist > 12 {
                    isPressingStar = false
                    isDraggingRing = true
                    motion.isHeldRing = true
                    motion.swingVel = 0
                    motion.flatVel = 0
                    interactionMode = abs(dx) >= abs(dy) * 1.15 ? .gyroscope : .flatPlate
                }

                switch interactionMode {
                case .gyroscope:
                    motion.swingDeg = dragStartSwing + Double(dx) * 0.65
                case .flatPlate:
                    let sideSign: Double = value.startLocation.x >= (logoSize.width * 0.5) ? 1 : -1
                    motion.flatDeg = dragStartFlat + Double(dy) * 0.58 * sideSign
                case .pressingStar:
                    let inBounds = CGRect(origin: .zero, size: logoSize).insetBy(dx: -28, dy: -28).contains(value.location)
                    if canStart && isPressingStar != inBounds {
                        isPressingStar = inBounds
                    }
                case .idle:
                    break
                }
            }
            .onEnded { value in
                let mode = interactionMode
                interactionMode = .idle
                isDraggingRing = false
                motion.isHeldRing = false
                let vel = estimatedVelocity
                lastDragLocation = nil
                lastDragTime = nil
                estimatedVelocity = .zero

                switch mode {
                case .pressingStar:
                    let wasPressed = isPressingStar
                    isPressingStar = false
                    let inBounds = CGRect(origin: .zero, size: logoSize).insetBy(dx: -28, dy: -28).contains(value.location)
                    if inBounds {
                        if canStart && wasPressed {
                            onBeginSession()
                        } else if !canStart {
                            motion.triggerWobble()
                        }
                    }
                case .gyroscope:
                    let fling = max(-1100.0, min(1100.0, Double(vel.width) * 0.55))
                    motion.swingVel = fling
                case .flatPlate:
                    let sideSign: Double = value.startLocation.x >= (logoSize.width * 0.5) ? 1 : -1
                    let fling = max(-1100.0, min(1100.0, Double(vel.height) * 0.50 * sideSign))
                    motion.flatVel = fling
                case .idle:
                    isPressingStar = false
                }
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
