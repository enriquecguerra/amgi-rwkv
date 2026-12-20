//
//  FocusCelestialView.swift
//  UI
//
//  Interactive Focus layout for Today: weighted time-of-day greeting,
//  gradual teal glow, calm celestial effects (sparkles, shooting stars,
//  slow specular shine, orbit comet bead, faint starfield, gentle breathing),
//  and interactive star/ring gestures.
//

public import SwiftUI
import Foundation
import Theme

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

private enum DragMode {
    case undecided
    case gyroscope
    case flatPlate
}

public struct FocusCelestialView: View {
    let canStart: Bool
    let onBeginSession: () -> Void
    let onRefresh: () async -> Void

    @Environment(\.palette) private var palette
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var greeting: String = FocusGreetingPicker.pickGreeting()
    @State private var dateLabel: String = FocusGreetingPicker.formattedDate()
    @State private var glowOpacity: Double = 0
    @State private var glowScale: CGFloat = 0.84

    // Interactive star & ring state
    @State private var isPressingStar = false
    @State private var swingDegrees: Double = 0
    @State private var flatDegrees: Double = 0
    @State private var dragMode: DragMode = .undecided
    @State private var dragStartSwing: Double = 0
    @State private var dragStartFlat: Double = 0
    @State private var startTime: Date = Date()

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
                    TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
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
                                palette.accent.opacity(colorScheme == .dark ? 0.24 : 0.16),
                                palette.accent.opacity(colorScheme == .dark ? 0.10 : 0.06),
                                palette.accent.opacity(0),
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: 205
                        )
                        .frame(width: 410, height: 410)
                        .scaleEffect(glowScale)
                        .opacity(glowOpacity)
                        .allowsHitTesting(false)

                        interactiveLogo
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
        .amgiPageBackground()
        .refreshable {
            dateLabel = FocusGreetingPicker.formattedDate()
            await onRefresh()
        }
        .onAppear {
            dateLabel = FocusGreetingPicker.formattedDate()
            // Gradual, smooth teal glow bloom on Today
            glowOpacity = 0
            glowScale = 0.84
            withAnimation(.easeOut(duration: reduceMotion ? 0.25 : 0.95).delay(reduceMotion ? 0 : 0.12)) {
                glowOpacity = 1.0
                glowScale = 1.0
            }
        }
    }

    @ViewBuilder
    private var interactiveLogo: some View {
        let content = Group {
            if reduceMotion {
                AmgiVectorLogo(
                    inkColor: palette.textPrimary,
                    cutColor: palette.background,
                    accentColor: palette.accent,
                    swingDegrees: swingDegrees,
                    flatDegrees: flatDegrees
                )
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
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
                        cutColor: palette.background,
                        accentColor: palette.accent,
                        starScale: CGFloat(breathe),
                        swingDegrees: swingDegrees,
                        flatDegrees: flatDegrees,
                        shineProgress: shineProgress,
                        cometPhase: cometPhase
                    )
                }
            }
        }

        content
            .frame(width: 240, height: 154)
            .scaleEffect(isPressingStar ? 0.94 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.72), value: isPressingStar)
            .contentShape(Rectangle().inset(by: -18))
            .gesture(ringDragGesture)
            .onTapGesture {
                guard canStart else {
                    // Subtle ring wobble when nothing is due
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.45)) {
                        flatDegrees = 6
                    }
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.55).delay(0.12)) {
                        flatDegrees = 0
                    }
                    return
                }
                isPressingStar = true
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(95))
                    isPressingStar = false
                    onBeginSession()
                }
            }
            .accessibilityElement()
            .accessibilityLabel(canStart ? "Begin Session" : "All caught up")
            .accessibilityHint(canStart ? "Starts studying your due cards" : "No cards due right now")
            .accessibilityAddTraits(canStart ? .isButton : [])
    }

    private var ringDragGesture: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                if dragMode == .undecided {
                    dragStartSwing = swingDegrees
                    dragStartFlat = flatDegrees
                    let dx = abs(value.translation.width)
                    let dy = abs(value.translation.height)
                    dragMode = dx >= dy ? .gyroscope : .flatPlate
                }
                switch dragMode {
                case .gyroscope:
                    // Sideways drag: 3D gyroscope swing around the star
                    let delta = Double(value.translation.width) * 0.65
                    swingDegrees = dragStartSwing + delta
                case .flatPlate:
                    // Up/down drag on ring ends: flat plate rotation
                    let sideSign: Double = value.startLocation.x >= 120 ? 1 : -1
                    let delta = Double(value.translation.height) * 0.55 * sideSign
                    flatDegrees = dragStartFlat + delta
                case .undecided:
                    break
                }
            }
            .onEnded { value in
                let mode = dragMode
                dragMode = .undecided
                switch mode {
                case .gyroscope:
                    let flick = Double(value.predictedEndTranslation.width - value.translation.width) * 0.35
                    let peak = swingDegrees + flick
                    withAnimation(.easeOut(duration: 0.24)) {
                        swingDegrees = peak
                    }
                    withAnimation(.spring(response: 0.78, dampingFraction: 0.66).delay(0.18)) {
                        swingDegrees = 0
                    }
                case .flatPlate:
                    let sideSign: Double = value.startLocation.x >= 120 ? 1 : -1
                    let flick = Double(value.predictedEndTranslation.height - value.translation.height) * 0.35 * sideSign
                    let peak = flatDegrees + flick
                    withAnimation(.easeOut(duration: 0.24)) {
                        flatDegrees = peak
                    }
                    withAnimation(.spring(response: 0.78, dampingFraction: 0.68).delay(0.18)) {
                        flatDegrees = 0
                    }
                case .undecided:
                    break
                }
            }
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

            // 2. Calm 4-point sparkles (3 staggered slots, ~4.2–5.8s cycle each, around star + sky)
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
