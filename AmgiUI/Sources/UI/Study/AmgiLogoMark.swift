//
//  AmgiLogoMark.swift
//  UI
//
//  Shared vector geometry for the Amgi RWKV star and tilted orbit ring,
//  plus the cold-launch and >15-minute resume launch screen overlay.
//

public import SwiftUI
import Foundation
import Theme

/// Reports the Focus screen logo's frame in global coordinates so the launch
/// overlay can glide to the exact pixel center and size of the real star.
public struct FocusStarFramePreferenceKey: PreferenceKey {
    public static let defaultValue: CGRect = .zero
    public static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let next = nextValue()
        if next.width > 1 && next.height > 1 {
            value = next
        }
    }
}

public extension EnvironmentValues {
    /// True while the launch overlay is covering the screen and gliding into Today.
    @Entry var focusLaunchOverlayActive: Bool = false
    /// Incremented at the exact handoff moment so Focus blooms its glow only on Today.
    @Entry var focusGlowTrigger: Int = 0
}

/// Exact vector geometry for the Amgi RWKV four-point star and tilted orbit ring,
/// normalized to a 640x420 reference canvas.
public enum AmgiLogoGeometry {
    public static let viewBoxSize = CGSize(width: 640, height: 420)
    public static let orbitCenter = CGPoint(x: 317.1, y: 233.5)
    public static let orbitOuterRadii = CGSize(width: 328.2, height: 80.0)
    public static let orbitInnerRadii = CGSize(width: 314.0, height: 68.0)
    public static let orbitTiltDegrees: Double = -16.9

    private static let tips: [CGPoint] = [
        CGPoint(x: 258.0, y: 4.0),
        CGPoint(x: 512.0, y: 141.0),
        CGPoint(x: 380.5, y: 402.0),
        CGPoint(x: 123.0, y: 263.0),
    ]

    private static let controls: [(CGPoint, CGPoint)] = [
        (CGPoint(x: 324.7, y: 121.4), CGPoint(x: 375.4, y: 142.5)),
        (CGPoint(x: 394.2, y: 227.8), CGPoint(x: 369.2, y: 263.3)),
        (CGPoint(x: 305.2, y: 273.2), CGPoint(x: 255.3, y: 265.3)),
        (CGPoint(x: 243.2, y: 183.2), CGPoint(x: 262.4, y: 139.4)),
    ]

    public static func scaleTransform(for size: CGSize) -> (scale: CGFloat, offset: CGPoint) {
        let sx = size.width / viewBoxSize.width
        let sy = size.height / viewBoxSize.height
        let scale = min(sx, sy)
        let ox = (size.width - viewBoxSize.width * scale) / 2
        let oy = (size.height - viewBoxSize.height * scale) / 2
        return (scale, CGPoint(x: ox, y: oy))
    }

    public static func starPath(in size: CGSize) -> Path {
        let (s, o) = scaleTransform(for: size)
        func pt(_ p: CGPoint) -> CGPoint {
            CGPoint(x: o.x + p.x * s, y: o.y + p.y * s)
        }
        var path = Path()
        path.move(to: pt(tips[0]))
        for i in 0..<4 {
            let (c1, c2) = controls[i]
            let next = tips[(i + 1) % 4]
            path.addCurve(to: pt(next), control1: pt(c1), control2: pt(c2))
        }
        path.closeSubpath()
        return path
    }

    /// Builds either the back half or front half of the tilted orbit ring,
    /// supporting both 3D gyroscope swing (`swingDegrees`) and flat plate rotation (`flatDegrees`).
    public static func orbitHalfPath(
        in size: CGSize,
        frontHalf: Bool,
        swingDegrees: Double = 0,
        flatDegrees: Double = 0
    ) -> Path {
        let (s, o) = scaleTransform(for: size)
        let center = CGPoint(x: o.x + orbitCenter.x * s, y: o.y + orbitCenter.y * s)
        let swingRad = swingDegrees * .pi / 180
        let cosSwing = cos(swingRad)
        let projectedScale = max(0.08, abs(cosSwing))
        let flipped = cosSwing < 0

        let aOut = orbitOuterRadii.width * s
        let bOut = orbitOuterRadii.height * s * projectedScale
        let aIn = orbitInnerRadii.width * s
        let bIn = orbitInnerRadii.height * s * projectedScale

        let totalTilt = (orbitTiltDegrees + flatDegrees) * .pi / 180
        let cosT = cos(totalTilt)
        let sinT = sin(totalTilt)

        func ellipsePoint(a: CGFloat, b: CGFloat, theta: Double) -> CGPoint {
            let ex = a * CGFloat(cos(theta))
            let ey = b * CGFloat(sin(theta))
            return CGPoint(
                x: center.x + ex * CGFloat(cosT) - ey * CGFloat(sinT),
                y: center.y + ex * CGFloat(sinT) + ey * CGFloat(cosT)
            )
        }

        // Front half covers 0...pi unless the 3D swing flipped the ring face.
        let usePositiveSin = flipped ? !frontHalf : frontHalf
        let startAngle: Double = usePositiveSin ? 0 : .pi
        let endAngle: Double = usePositiveSin ? .pi : (2 * .pi)
        let steps = 56

        var path = Path()
        for step in 0...steps {
            let t = startAngle + (endAngle - startAngle) * Double(step) / Double(steps)
            let p = ellipsePoint(a: aOut, b: bOut, theta: t)
            if step == 0 {
                path.move(to: p)
            } else {
                path.addLine(to: p)
            }
        }
        for step in stride(from: steps, through: 0, by: -1) {
            let t = startAngle + (endAngle - startAngle) * Double(step) / Double(steps)
            let p = ellipsePoint(a: aIn, b: bIn, theta: t)
            path.addLine(to: p)
        }
        path.closeSubpath()
        return path
    }

    public static func orbitCometPoint(
        in size: CGSize,
        phase: Double,
        swingDegrees: Double = 0,
        flatDegrees: Double = 0
    ) -> (point: CGPoint, isFront: Bool) {
        let (s, o) = scaleTransform(for: size)
        let center = CGPoint(x: o.x + orbitCenter.x * s, y: o.y + orbitCenter.y * s)
        let swingRad = swingDegrees * .pi / 180
        let cosSwing = cos(swingRad)
        let projectedScale = max(0.08, abs(cosSwing))
        let flipped = cosSwing < 0

        let aMid = ((orbitOuterRadii.width + orbitInnerRadii.width) * 0.5) * s
        let bMid = ((orbitOuterRadii.height + orbitInnerRadii.height) * 0.5) * s * projectedScale

        let totalTilt = (orbitTiltDegrees + flatDegrees) * .pi / 180
        let cosT = cos(totalTilt)
        let sinT = sin(totalTilt)

        let ex = aMid * CGFloat(cos(phase))
        let ey = bMid * CGFloat(sin(phase))
        let point = CGPoint(
            x: center.x + ex * CGFloat(cosT) - ey * CGFloat(sinT),
            y: center.y + ex * CGFloat(sinT) + ey * CGFloat(cosT)
        )
        let isFront = flipped ? (sin(phase) <= 0) : (sin(phase) > 0)
        return (point, isFront)
    }
}

/// Renders the Amgi RWKV star + tilted orbit ring with seamless star-clipped
/// knockout, optional shine sweep, and optional orbit comet bead.
public struct AmgiVectorLogo: View {
    let inkColor: Color
    let cutColor: Color
    let accentColor: Color
    let starOpacity: Double
    let starScale: CGFloat
    let orbitOpacity: Double
    let swingDegrees: Double
    let flatDegrees: Double
    let shineProgress: Double?
    let cometPhase: Double?

    public init(
        inkColor: Color,
        cutColor: Color,
        accentColor: Color,
        starOpacity: Double = 1,
        starScale: CGFloat = 1,
        orbitOpacity: Double = 1,
        swingDegrees: Double = 0,
        flatDegrees: Double = 0,
        shineProgress: Double? = nil,
        cometPhase: Double? = nil
    ) {
        self.inkColor = inkColor
        self.cutColor = cutColor
        self.accentColor = accentColor
        self.starOpacity = starOpacity
        self.starScale = starScale
        self.orbitOpacity = orbitOpacity
        self.swingDegrees = swingDegrees
        self.flatDegrees = flatDegrees
        self.shineProgress = shineProgress
        self.cometPhase = cometPhase
    }

    public var body: some View {
        Canvas { context, size in
            let backRing = AmgiLogoGeometry.orbitHalfPath(
                in: size,
                frontHalf: false,
                swingDegrees: swingDegrees,
                flatDegrees: flatDegrees
            )
            let frontRing = AmgiLogoGeometry.orbitHalfPath(
                in: size,
                frontHalf: true,
                swingDegrees: swingDegrees,
                flatDegrees: flatDegrees
            )
            let star = AmgiLogoGeometry.starPath(in: size)

            // Back half of the orbit ring
            if orbitOpacity > 0.001 {
                var backCtx = context
                backCtx.opacity = orbitOpacity
                backCtx.fill(backRing, with: .color(inkColor))
            }

            // Orbit comet bead (behind star)
            if let cometPhase, orbitOpacity > 0.5 {
                let (pt, isFront) = AmgiLogoGeometry.orbitCometPoint(
                    in: size,
                    phase: cometPhase,
                    swingDegrees: swingDegrees,
                    flatDegrees: flatDegrees
                )
                if !isFront {
                    let r = max(2.2, min(size.width, size.height) * 0.024)
                    var cCtx = context
                    cCtx.opacity = 0.28 * orbitOpacity
                    cCtx.addFilter(.blur(radius: 1.5))
                    cCtx.fill(
                        Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)),
                        with: .color(accentColor)
                    )
                }
            }

            // Four-point star
            if starOpacity > 0.001 {
                var starCtx = context
                starCtx.opacity = starOpacity
                if abs(starScale - 1) > 0.0005 {
                    starCtx.translateBy(x: size.width / 2, y: size.height / 2)
                    starCtx.scaleBy(x: starScale, y: starScale)
                    starCtx.translateBy(x: -size.width / 2, y: -size.height / 2)
                }
                starCtx.fill(star, with: .color(inkColor))

                // Optional slow diagonal specular shine sweep clipped to the star
                if let shineProgress, shineProgress >= 0, shineProgress <= 1 {
                    var shineCtx = starCtx
                    shineCtx.clip(to: star)
                    let bandWidth = size.width * 0.34
                    let startX = -bandWidth * 1.4
                    let endX = size.width + bandWidth * 1.4
                    let x = startX + (endX - startX) * CGFloat(shineProgress)
                    let env = sin(shineProgress * .pi)
                    shineCtx.opacity = starOpacity * env * 0.72
                    let gradient = Gradient(stops: [
                        .init(color: accentColor.opacity(0), location: 0),
                        .init(color: accentColor.opacity(0.95), location: 0.5),
                        .init(color: accentColor.opacity(0), location: 1),
                    ])
                    var band = Path()
                    let skew = size.height * 0.32
                    band.move(to: CGPoint(x: x + skew, y: -20))
                    band.addLine(to: CGPoint(x: x + bandWidth + skew, y: -20))
                    band.addLine(to: CGPoint(x: x + bandWidth - skew, y: size.height + 20))
                    band.addLine(to: CGPoint(x: x - skew, y: size.height + 20))
                    band.closeSubpath()
                    shineCtx.fill(
                        band,
                        with: .linearGradient(
                            gradient,
                            startPoint: CGPoint(x: x, y: size.height / 2),
                            endPoint: CGPoint(x: x + bandWidth, y: size.height / 2)
                        )
                    )
                }
            }

            // Front half of the orbit ring: clip knockout stroke strictly to the star
            // so the ring stays seamless at its left and right ends.
            if orbitOpacity > 0.001 {
                var cutCtx = context
                cutCtx.opacity = orbitOpacity
                if abs(starScale - 1) > 0.0005 {
                    cutCtx.translateBy(x: size.width / 2, y: size.height / 2)
                    cutCtx.scaleBy(x: starScale, y: starScale)
                    cutCtx.translateBy(x: -size.width / 2, y: -size.height / 2)
                }
                cutCtx.clip(to: star)
                if abs(starScale - 1) > 0.0005 {
                    cutCtx.translateBy(x: size.width / 2, y: size.height / 2)
                    cutCtx.scaleBy(x: 1 / starScale, y: 1 / starScale)
                    cutCtx.translateBy(x: -size.width / 2, y: -size.height / 2)
                }
                let strokeW = max(2.2, size.width * 0.022)
                cutCtx.stroke(frontRing, with: .color(cutColor), lineWidth: strokeW)

                var frontCtx = context
                frontCtx.opacity = orbitOpacity
                frontCtx.fill(frontRing, with: .color(inkColor))
            }

            // Orbit comet bead (in front of star)
            if let cometPhase, orbitOpacity > 0.5 {
                let (pt, isFront) = AmgiLogoGeometry.orbitCometPoint(
                    in: size,
                    phase: cometPhase,
                    swingDegrees: swingDegrees,
                    flatDegrees: flatDegrees
                )
                if isFront {
                    let r = max(2.6, min(size.width, size.height) * 0.028)
                    var cCtx = context
                    cCtx.opacity = 0.78 * orbitOpacity
                    cCtx.addFilter(.blur(radius: 1.4))
                    cCtx.fill(
                        Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2)),
                        with: .color(accentColor)
                    )
                }
            }
        }
    }
}

/// Separate SwiftUI layers so the launch screen animates star scale, star opacity,
/// and orbit opacity natively via Core Animation without Canvas snapping.
private struct LaunchStarLayer: View {
    let inkColor: Color
    var body: some View {
        Canvas { context, size in
            context.fill(AmgiLogoGeometry.starPath(in: size), with: .color(inkColor))
        }
    }
}

private struct LaunchOrbitBackLayer: View {
    let inkColor: Color
    var body: some View {
        Canvas { context, size in
            let backRing = AmgiLogoGeometry.orbitHalfPath(in: size, frontHalf: false)
            context.fill(backRing, with: .color(inkColor))
        }
    }
}

private struct LaunchOrbitFrontLayer: View {
    let inkColor: Color
    let cutColor: Color
    var body: some View {
        Canvas { context, size in
            let star = AmgiLogoGeometry.starPath(in: size)
            let frontRing = AmgiLogoGeometry.orbitHalfPath(in: size, frontHalf: true)
            var cutCtx = context
            cutCtx.clip(to: star)
            let strokeW = max(2.2, size.width * 0.022)
            cutCtx.stroke(frontRing, with: .color(cutColor), lineWidth: strokeW)
            context.fill(frontRing, with: .color(inkColor))
        }
    }
}

/// Launch screen choreography:
/// 1. Star grows alone on the theme page background (no glow, no orbit yet).
/// 2. Orbit ring fades in around the star as "AMGI RWKV" settles beneath.
/// 3. Logo glides smoothly onto the exact global frame of Today's Focus star
///    while the launch backdrop peels away.
/// 4. Handoff swaps to the real Focus star with zero double-star ghosting, and
///    the teal glow blooms gradually only on the Today page.
public struct AmgiLaunchOverlay: View {
    let glidableToFocus: Bool
    @Binding var targetStarFrame: CGRect
    let onHandoff: () -> Void
    let onComplete: () -> Void

    @Environment(\.palette) private var palette
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var starScale: CGFloat = 0.56
    @State private var starOpacity: Double = 0
    @State private var orbitOpacity: Double = 0
    @State private var nameOpacity: Double = 0
    @State private var nameOffsetY: CGFloat = 6
    @State private var nameTracking: CGFloat = 4.0
    @State private var bgOpacity: Double = 1
    @State private var markOpacity: Double = 1
    @State private var markScale: CGFloat = 1
    @State private var markOffset: CGSize = .zero

    private let baseLogoSize = CGSize(width: 210, height: 140)

    public init(
        glidableToFocus: Bool,
        targetStarFrame: Binding<CGRect> = .constant(.zero),
        onHandoff: @escaping () -> Void,
        onComplete: @escaping () -> Void
    ) {
        self.glidableToFocus = glidableToFocus
        self._targetStarFrame = targetStarFrame
        self.onHandoff = onHandoff
        self.onComplete = onComplete
    }

    public var body: some View {
        let pageBG = palette.pageBackground(for: colorScheme)
        GeometryReader { proxy in
            let globalFrame = proxy.frame(in: .global)
            let startCenter = CGPoint(x: globalFrame.midX, y: globalFrame.midY - 18)

            ZStack {
                pageBG
                    .ignoresSafeArea()
                    .opacity(bgOpacity)

                // Layered vector logo driven by native Core Animation modifiers
                ZStack {
                    LaunchOrbitBackLayer(inkColor: palette.textPrimary)
                        .opacity(orbitOpacity)

                    LaunchStarLayer(inkColor: palette.textPrimary)
                        .scaleEffect(starScale)
                        .opacity(starOpacity)

                    LaunchOrbitFrontLayer(inkColor: palette.textPrimary, cutColor: pageBG)
                        .opacity(orbitOpacity)
                }
                .frame(width: baseLogoSize.width, height: baseLogoSize.height)
                .scaleEffect(markScale)
                .position(
                    x: proxy.size.width / 2 + markOffset.width,
                    y: proxy.size.height / 2 - 18 + markOffset.height
                )
                .opacity(markOpacity)

                Text("AMGI RWKV")
                    .font(.system(size: 13, weight: .semibold))
                    .tracking(nameTracking)
                    .foregroundStyle(palette.textPrimary)
                    .opacity(nameOpacity)
                    .position(
                        x: proxy.size.width / 2,
                        y: proxy.size.height / 2 - 18 + baseLogoSize.height / 2 + 28 + nameOffsetY
                    )
            }
            .allowsHitTesting(bgOpacity > 0.2)
            .accessibilityHidden(true)
            .task {
                await runSequence(startCenter: startCenter)
            }
        }
        .ignoresSafeArea()
    }

    @MainActor
    private func runSequence(startCenter: CGPoint) async {
        if reduceMotion {
            starScale = 1
            starOpacity = 1
            orbitOpacity = 1
            nameOpacity = 0.85
            nameOffsetY = 0
            nameTracking = 2.4
            try? await Task.sleep(for: .milliseconds(420))
            onHandoff()
            withAnimation(.easeOut(duration: 0.36)) {
                bgOpacity = 0
                markOpacity = 0
                nameOpacity = 0
            }
            try? await Task.sleep(for: .milliseconds(380))
            onComplete()
            return
        }

        // Step 1 (0.00 to 0.46 s): Star grows smoothly alone (no glow, no orbit yet)
        withAnimation(.spring(response: 0.48, dampingFraction: 0.84)) {
            starScale = 1.0
            starOpacity = 1.0
        }

        // Step 2 (0.36 to 0.80 s): Orbit fades in smoothly + wordmark settles beneath
        try? await Task.sleep(for: .milliseconds(360))
        withAnimation(.easeOut(duration: 0.44)) {
            orbitOpacity = 1.0
        }
        withAnimation(.spring(response: 0.44, dampingFraction: 0.86)) {
            nameOpacity = 0.86
            nameOffsetY = 0
            nameTracking = 2.4
        }

        // Step 3 (0.90 to 1.42 s): Glide smoothly into Today's Focus star while backdrop fades
        try? await Task.sleep(for: .milliseconds(540))
        withAnimation(.easeIn(duration: 0.20)) {
            nameOpacity = 0
            nameOffsetY = -4
        }

        let hasExactTarget = glidableToFocus && targetStarFrame.width > 10 && targetStarFrame.height > 10
        if hasExactTarget {
            let dx = targetStarFrame.midX - startCenter.x
            let dy = targetStarFrame.midY - startCenter.y
            let targetScale = targetStarFrame.width / baseLogoSize.width
            withAnimation(.timingCurve(0.4, 0.0, 0.2, 1.0, duration: 0.50)) {
                markOffset = CGSize(width: dx, height: dy)
                markScale = targetScale
            }
            try? await Task.sleep(for: .milliseconds(60))
            withAnimation(.easeOut(duration: 0.42)) {
                bgOpacity = 0
            }
            try? await Task.sleep(for: .milliseconds(440))
            // Exact frame handoff: swap to real Focus star and begin gradual glow bloom
            onHandoff()
            markOpacity = 0
            onComplete()
        } else {
            withAnimation(.easeOut(duration: 0.42)) {
                bgOpacity = 0
                markOpacity = 0
                markScale = 0.96
            }
            try? await Task.sleep(for: .milliseconds(430))
            onHandoff()
            onComplete()
        }
    }
}
