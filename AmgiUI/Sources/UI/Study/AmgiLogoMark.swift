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

/// Reports the Focus screen logo's logical 240x154 frame in global coordinates
/// so the launch overlay glides to the exact pixel center and size of the star.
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

/// How the orbit ring is turned in 3D: the direction its face points (normal) and its own long axis.
/// Coordinates are screen-like: x right, y down, z towards the viewer. `rest` is the logo's pose.
public struct AmgiRingPose: Sendable, Equatable {
    public var normal: SIMD3<Double>
    public var axis: SIMD3<Double>

    public init(normal: SIMD3<Double>, axis: SIMD3<Double>) {
        self.normal = normal
        self.axis = axis
    }

    public static let rest: AmgiRingPose = {
        let nz0 = 80.0 / 328.2
        let k = (1 - nz0 * nz0).squareRoot()
        let a0 = -16.9 * Double.pi / 180
        return AmgiRingPose(normal: SIMD3(k * sin(a0), -k * cos(a0), nz0), axis: SIMD3(cos(a0), sin(a0), 0))
    }()
}

/// Projected 3D geometry of the tilted orbit ring for a given pose and flat turn.
public struct AmgiProjectedRing: Sendable {
    public let outerA: Double
    public let outerB: Double
    public let innerA: Double
    public let innerB: Double
    public let angleDegrees: Double
    public let sign: Double
    public let midA: Double
    public let midB: Double
}

/// Exact vector geometry for the Amgi RWKV four-point star and tilted orbit ring,
/// normalized to a 640x420 reference canvas.
public enum AmgiLogoGeometry {
    public static let viewBoxSize = CGSize(width: 640, height: 420)
    public static let starCenter = CGPoint(x: 318.4, y: 202.5)
    public static let orbitCenter = CGPoint(x: 317.1, y: 233.5)
    public static let orbitOuterRadii = CGSize(width: 328.2, height: 80.0)
    public static let orbitInnerRadii = CGSize(width: 314.0, height: 68.0)
    public static let orbitTiltDegrees: Double = -16.9

    public static let baseTips: [CGPoint] = [
        CGPoint(x: 258.0, y: 4.0),
        CGPoint(x: 512.0, y: 141.0),
        CGPoint(x: 380.5, y: 402.0),
        CGPoint(x: 123.0, y: 263.0),
    ]

    private static let baseControls: [(CGPoint, CGPoint)] = [
        (CGPoint(x: 324.7, y: 121.4), CGPoint(x: 375.4, y: 142.5)),
        (CGPoint(x: 394.2, y: 227.8), CGPoint(x: 369.2, y: 263.3)),
        (CGPoint(x: 305.2, y: 273.2), CGPoint(x: 255.3, y: 265.3)),
        (CGPoint(x: 243.2, y: 183.2), CGPoint(x: 262.4, y: 139.4)),
    ]

    /// Computes scale and origin for fitting the 640x420 viewBox into `logicalSize`
    /// centered inside the (potentially larger, unclipped) `canvasSize`.
    public static func scaleTransform(
        in canvasSize: CGSize,
        logicalSize: CGSize? = nil
    ) -> (scale: CGFloat, offset: CGPoint) {
        let box = logicalSize ?? canvasSize
        let sx = box.width / viewBoxSize.width
        let sy = box.height / viewBoxSize.height
        let scale = min(sx, sy)
        let ox = (canvasSize.width - viewBoxSize.width * scale) / 2
        let oy = (canvasSize.height - viewBoxSize.height * scale) / 2
        return (scale, CGPoint(x: ox, y: oy))
    }

    public static func toViewBox(
        point: CGPoint,
        in canvasSize: CGSize,
        logicalSize: CGSize? = nil
    ) -> CGPoint {
        let (s, o) = scaleTransform(in: canvasSize, logicalSize: logicalSize)
        guard s > 0 else { return .zero }
        return CGPoint(x: (point.x - o.x) / s, y: (point.y - o.y) / s)
    }

    public static func rotatePoint(_ p: CGPoint, around c: CGPoint, degrees: Double) -> CGPoint {
        let rad = degrees * .pi / 180
        let cosA = CGFloat(cos(rad))
        let sinA = CGFloat(sin(rad))
        let dx = p.x - c.x
        let dy = p.y - c.y
        return CGPoint(
            x: c.x + dx * cosA - dy * sinA,
            y: c.y + dx * sinA + dy * cosA
        )
    }

    /// True 3D tilted-circle projection for any pose of the ring, matching the preview's math.
    public static func projectedRing(
        pose: AmgiRingPose = .rest,
        flatDegrees: Double = 0
    ) -> AmgiProjectedRing {
        let nz0 = Double(orbitOuterRadii.height / orbitOuterRadii.width)
        let n = pose.normal, u = pose.axis
        let hxy = hypot(n.x, n.y)
        var sign = n.z >= 0 ? 1.0 : -1.0
        var base: Double
        if hxy > 0.06 {
            base = atan2(n.x, -n.y) * 180.0 / .pi
            // Keep the long axis pointing the same way as the ring's own axis, so it never flips by half a turn.
            let a = base * .pi / 180.0
            if cos(a) * u.x + sin(a) * u.y < 0 {
                base += 180
                sign = -sign
            }
        } else {
            // Face-on: the ring is a circle round the star.
            base = atan2(u.y, u.x) * 180.0 / .pi
        }
        let ang = base + flatDegrees
        let nz = abs(n.z)
        let f = nz / nz0

        let outerA = Double(orbitOuterRadii.width)
        let outerB = Double(orbitOuterRadii.height) * f + 7.0 * max(0.0, 1.0 - f)
        let innerA = Double(orbitInnerRadii.width)
        let opening = max(0.0, min(1.0, (nz - nz0) / (1.0 - nz0)))
        let innerB = f <= 1
            ? max(0.2, Double(orbitInnerRadii.height) * f)
            : max(0.2, outerB - 12.0 - 2.0 * opening)
        let midA = (outerA + innerA) * 0.5 - 1.0
        let midB = max(1.0, (outerB + innerB) * 0.5 - 1.0)

        return AmgiProjectedRing(
            outerA: outerA,
            outerB: outerB,
            innerA: innerA,
            innerB: innerB,
            angleDegrees: ang,
            sign: sign,
            midA: midA,
            midB: midB
        )
    }

    /// Builds the four-point star path, supporting optional point stretch and star rotation.
    public static func starPath(
        in canvasSize: CGSize,
        logicalSize: CGSize? = nil,
        stretchedTipIndex: Int? = nil,
        stretchedTipOffset: CGSize = .zero,
        rotationDegrees: Double = 0
    ) -> Path {
        var tips = baseTips
        var ctrls = baseControls
        if let idx = stretchedTipIndex, idx >= 0, idx < 4,
           (abs(stretchedTipOffset.width) > 0.01 || abs(stretchedTipOffset.height) > 0.01) {
            let dx = stretchedTipOffset.width
            let dy = stretchedTipOffset.height
            tips[idx] = CGPoint(x: tips[idx].x + dx, y: tips[idx].y + dy)
            ctrls[idx].0 = CGPoint(x: ctrls[idx].0.x + dx * 0.55, y: ctrls[idx].0.y + dy * 0.55)
            let prev = (idx + 3) % 4
            ctrls[prev].1 = CGPoint(x: ctrls[prev].1.x + dx * 0.55, y: ctrls[prev].1.y + dy * 0.55)
        }

        let (s, o) = scaleTransform(in: canvasSize, logicalSize: logicalSize)
        func pt(_ raw: CGPoint) -> CGPoint {
            let p = abs(rotationDegrees) > 0.001
                ? rotatePoint(raw, around: starCenter, degrees: rotationDegrees)
                : raw
            return CGPoint(x: o.x + p.x * s, y: o.y + p.y * s)
        }

        var path = Path()
        path.move(to: pt(tips[0]))
        for i in 0..<4 {
            let (c1, c2) = ctrls[i]
            let next = tips[(i + 1) % 4]
            path.addCurve(to: pt(next), control1: pt(c1), control2: pt(c2))
        }
        path.closeSubpath()
        return path
    }

    /// Builds either the back half or front half of the projected 3D orbit ring.
    public static func orbitHalfPath(
        in canvasSize: CGSize,
        logicalSize: CGSize? = nil,
        frontHalf: Bool,
        pose: AmgiRingPose = .rest,
        flatDegrees: Double = 0
    ) -> Path {
        let (s, o) = scaleTransform(in: canvasSize, logicalSize: logicalSize)
        let center = CGPoint(x: o.x + orbitCenter.x * s, y: o.y + orbitCenter.y * s)
        let ring = projectedRing(pose: pose, flatDegrees: flatDegrees)

        let aOut = CGFloat(ring.outerA) * s
        let bOut = CGFloat(ring.outerB) * s
        let aIn = CGFloat(ring.innerA) * s
        let bIn = CGFloat(ring.innerB) * s

        let totalTilt = ring.angleDegrees * .pi / 180.0
        let cosT = CGFloat(cos(totalTilt))
        let sinT = CGFloat(sin(totalTilt))

        func ellipsePoint(a: CGFloat, b: CGFloat, theta: Double) -> CGPoint {
            let ex = a * CGFloat(cos(theta))
            let ey = b * CGFloat(sin(theta))
            return CGPoint(
                x: center.x + ex * cosT - ey * sinT,
                y: center.y + ex * sinT + ey * cosT
            )
        }

        let usePositiveSin = (ring.sign < 0) ? !frontHalf : frontHalf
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

    public static func orbitCometPointInViewBox(
        phase: Double,
        pose: AmgiRingPose = .rest,
        flatDegrees: Double = 0
    ) -> (point: CGPoint, isFront: Bool) {
        let ring = projectedRing(pose: pose, flatDegrees: flatDegrees)
        let totalTilt = ring.angleDegrees * .pi / 180.0
        let cosT = cos(totalTilt)
        let sinT = sin(totalTilt)
        let ex = ring.midA * cos(phase)
        let ey = ring.midB * sin(phase) * ring.sign
        let pt = CGPoint(
            x: Double(orbitCenter.x) + ex * cosT - ey * sinT,
            y: Double(orbitCenter.y) + ex * sinT + ey * cosT
        )
        // Front half is where local y has the ring's sign; y = midB * sin(phase) * sign, so that is sin(phase) >= 0.
        let isFront = sin(phase) >= 0
        return (pt, isFront)
    }

    public static func orbitCometPoint(
        in canvasSize: CGSize,
        logicalSize: CGSize? = nil,
        phase: Double,
        pose: AmgiRingPose = .rest,
        flatDegrees: Double = 0
    ) -> (point: CGPoint, isFront: Bool) {
        let (s, o) = scaleTransform(in: canvasSize, logicalSize: logicalSize)
        let (vbPt, isFront) = orbitCometPointInViewBox(
            phase: phase,
            pose: pose,
            flatDegrees: flatDegrees
        )
        return (CGPoint(x: o.x + vbPt.x * s, y: o.y + vbPt.y * s), isFront)
    }

    /// Returns the orbit parameter angle `phi` in radians corresponding to a viewBox point.
    public static func orbitPhaseAtViewBoxPoint(
        _ p: CGPoint,
        pose: AmgiRingPose = .rest,
        flatDegrees: Double = 0
    ) -> Double {
        let ring = projectedRing(pose: pose, flatDegrees: flatDegrees)
        let totalTilt = ring.angleDegrees * .pi / 180.0
        let cosT = cos(totalTilt)
        let sinT = sin(totalTilt)
        let dx = Double(p.x - orbitCenter.x)
        let dy = Double(p.y - orbitCenter.y)
        let x = (dx * cosT + dy * sinT) / max(1.0, ring.midA)
        let y = (-dx * sinT + dy * cosT) / (max(6.0, ring.midB) * ring.sign)
        return atan2(y, x)
    }

    /// True when the point is on the front half of the ring, near its band. The front half passes over the
    /// star, so a touch there should move the ring rather than press the star.
    public static func isPointOnRingFront(
        _ p: CGPoint,
        pose: AmgiRingPose = .rest,
        flatDegrees: Double = 0
    ) -> Bool {
        let ring = projectedRing(pose: pose, flatDegrees: flatDegrees)
        let q = rotatePoint(p, around: orbitCenter, degrees: -ring.angleDegrees)
        let dx = Double(q.x - orbitCenter.x)
        let dy = Double(q.y - orbitCenter.y)
        guard dy * ring.sign >= -4.0 else { return false }
        let rMid = hypot(dx / max(1.0, ring.midA), dy / max(1.0, ring.midB))
        return abs(rMid - 1.0) * hypot(dx, dy) < 26.0
    }

    /// Hit-tests whether a viewBox point lies on the projected orbit ring.
    public static func isPointOnRing(
        _ p: CGPoint,
        pose: AmgiRingPose = .rest,
        flatDegrees: Double = 0
    ) -> Bool {
        let ring = projectedRing(pose: pose, flatDegrees: flatDegrees)
        let q = rotatePoint(p, around: orbitCenter, degrees: -ring.angleDegrees)
        let dx = Double(q.x - orbitCenter.x)
        let dy = Double(q.y - orbitCenter.y)
        let outerB = max(ring.outerB, 22.0)
        let rOut = hypot(dx / ring.outerA, dy / outerB)
        if rOut > 1.18 { return false }
        if ring.innerB < 10.0 { return true }
        let rIn = hypot(dx / ring.innerA, dy / ring.innerB)
        return rIn >= 0.80
    }
}

/// Renders the Amgi RWKV star + tilted orbit ring with seamless star-clipped
/// knockout, optional rotation/stretch, shine sweep, and orbit comet bead.
public struct AmgiVectorLogo: View {
    let inkColor: Color
    let cutColor: Color
    let accentColor: Color
    let logicalSize: CGSize?
    let starOpacity: Double
    let starScale: CGFloat
    let starRotationDegrees: Double
    let stretchedTipIndex: Int?
    let stretchedTipOffset: CGSize
    let orbitOpacity: Double
    let pose: AmgiRingPose
    let flatDegrees: Double
    let shineProgress: Double?
    let tipGlintElapsed: TimeInterval?
    let cometPhase: Double?
    let cometScale: CGFloat

    public init(
        inkColor: Color,
        cutColor: Color,
        accentColor: Color,
        logicalSize: CGSize? = nil,
        starOpacity: Double = 1,
        starScale: CGFloat = 1,
        starRotationDegrees: Double = 0,
        stretchedTipIndex: Int? = nil,
        stretchedTipOffset: CGSize = .zero,
        orbitOpacity: Double = 1,
        pose: AmgiRingPose = .rest,
        flatDegrees: Double = 0,
        shineProgress: Double? = nil,
        tipGlintElapsed: TimeInterval? = nil,
        cometPhase: Double? = nil,
        cometScale: CGFloat = 1
    ) {
        self.inkColor = inkColor
        self.cutColor = cutColor
        self.accentColor = accentColor
        self.logicalSize = logicalSize
        self.starOpacity = starOpacity
        self.starScale = starScale
        self.starRotationDegrees = starRotationDegrees
        self.stretchedTipIndex = stretchedTipIndex
        self.stretchedTipOffset = stretchedTipOffset
        self.orbitOpacity = orbitOpacity
        self.pose = pose
        self.flatDegrees = flatDegrees
        self.shineProgress = shineProgress
        self.tipGlintElapsed = tipGlintElapsed
        self.cometPhase = cometPhase
        self.cometScale = cometScale
    }

    public var body: some View {
        Canvas { context, size in
            let refSize = logicalSize ?? size
            let backRing = AmgiLogoGeometry.orbitHalfPath(
                in: size,
                logicalSize: logicalSize,
                frontHalf: false,
                pose: pose,
                flatDegrees: flatDegrees
            )
            let frontRing = AmgiLogoGeometry.orbitHalfPath(
                in: size,
                logicalSize: logicalSize,
                frontHalf: true,
                pose: pose,
                flatDegrees: flatDegrees
            )
            let star = AmgiLogoGeometry.starPath(
                in: size,
                logicalSize: logicalSize,
                stretchedTipIndex: stretchedTipIndex,
                stretchedTipOffset: stretchedTipOffset,
                rotationDegrees: starRotationDegrees
            )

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
                    logicalSize: logicalSize,
                    phase: cometPhase,
                    pose: pose,
                    flatDegrees: flatDegrees
                )
                // Behind the star the light keeps its full strength. It is drawn before the star, so the
                // star hides it only where it actually covers it (it used to fade to 30% for half the lap).
                if !isFront {
                    let haloR = max(5.5, min(refSize.width, refSize.height) * 0.055) * cometScale
                    var haloCtx = context
                    haloCtx.opacity = 0.42 * orbitOpacity
                    haloCtx.addFilter(.blur(radius: 3.0))
                    haloCtx.fill(
                        Path(ellipseIn: CGRect(x: pt.x - haloR, y: pt.y - haloR, width: haloR * 2, height: haloR * 2)),
                        with: .color(accentColor)
                    )
                    let coreR = max(2.6, min(refSize.width, refSize.height) * 0.025) * cometScale
                    var coreCtx = context
                    coreCtx.opacity = 0.92 * orbitOpacity
                    coreCtx.fill(
                        Path(ellipseIn: CGRect(x: pt.x - coreR, y: pt.y - coreR, width: coreR * 2, height: coreR * 2)),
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
                    let bandWidth = refSize.width * 0.34
                    let startX = (size.width - refSize.width) / 2 - bandWidth * 1.4
                    let endX = (size.width + refSize.width) / 2 + bandWidth * 1.4
                    let x = startX + (endX - startX) * CGFloat(shineProgress)
                    let env = sin(shineProgress * .pi)
                    shineCtx.opacity = starOpacity * env * 0.72
                    let gradient = Gradient(stops: [
                        .init(color: accentColor.opacity(0), location: 0),
                        .init(color: accentColor.opacity(0.95), location: 0.5),
                        .init(color: accentColor.opacity(0), location: 1),
                    ])
                    var band = Path()
                    let skew = refSize.height * 0.32
                    band.move(to: CGPoint(x: x + skew, y: 0))
                    band.addLine(to: CGPoint(x: x + bandWidth + skew, y: 0))
                    band.addLine(to: CGPoint(x: x + bandWidth - skew, y: size.height))
                    band.addLine(to: CGPoint(x: x - skew, y: size.height))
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

                // Optional staggered 4-point tip glints on the star's points
                if let glintT = tipGlintElapsed {
                    let (s, o) = AmgiLogoGeometry.scaleTransform(in: size, logicalSize: logicalSize)
                    let rotDeg = (glintT * 20.0).truncatingRemainder(dividingBy: 360.0)
                    let rotRad = rotDeg * .pi / 180.0
                    for i in 0..<4 {
                        let ph = (glintT + Double(i) * 2.75 + 4.0).truncatingRemainder(dividingBy: 11.0)
                        guard ph < 1.35 else { continue }
                        let scaleEnv = sin(ph / 1.35 * .pi) * 0.92
                        guard scaleEnv > 0.02 else { continue }
                        var tipVB = AmgiLogoGeometry.baseTips[i]
                        if let stIdx = stretchedTipIndex, stIdx == i {
                            tipVB = CGPoint(x: tipVB.x + stretchedTipOffset.width, y: tipVB.y + stretchedTipOffset.height)
                        }
                        if abs(starRotationDegrees) > 0.001 {
                            tipVB = AmgiLogoGeometry.rotatePoint(tipVB, around: AmgiLogoGeometry.starCenter, degrees: starRotationDegrees)
                        }
                        let pt = CGPoint(x: o.x + tipVB.x * s, y: o.y + tipVB.y * s)
                        let r = CGFloat(22.0 * scaleEnv) * s
                        var glintPath = Path()
                        func rp(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                            let c = CGFloat(cos(rotRad))
                            let sn = CGFloat(sin(rotRad))
                            return CGPoint(x: pt.x + x * c - y * sn, y: pt.y + x * sn + y * c)
                        }
                        glintPath.move(to: rp(0, -r))
                        glintPath.addQuadCurve(to: rp(r, 0), control: pt)
                        glintPath.addQuadCurve(to: rp(0, r), control: pt)
                        glintPath.addQuadCurve(to: rp(-r, 0), control: pt)
                        glintPath.addQuadCurve(to: rp(0, -r), control: pt)
                        glintPath.closeSubpath()
                        var gCtx = starCtx
                        gCtx.opacity = starOpacity * scaleEnv * 0.95
                        gCtx.fill(glintPath, with: .color(accentColor))
                    }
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
                let strokeW = max(2.2, refSize.width * 0.022)
                cutCtx.stroke(frontRing, with: .color(cutColor), lineWidth: strokeW)

                var frontCtx = context
                frontCtx.opacity = orbitOpacity
                frontCtx.fill(frontRing, with: .color(inkColor))
            }

            // Orbit comet bead (in front of star)
            if let cometPhase, orbitOpacity > 0.5 {
                let (pt, isFront) = AmgiLogoGeometry.orbitCometPoint(
                    in: size,
                    logicalSize: logicalSize,
                    phase: cometPhase,
                    pose: pose,
                    flatDegrees: flatDegrees
                )
                if isFront {
                    let haloR = max(5.5, min(refSize.width, refSize.height) * 0.055) * cometScale
                    var haloCtx = context
                    haloCtx.opacity = 0.42 * orbitOpacity
                    haloCtx.addFilter(.blur(radius: 3.0))
                    haloCtx.fill(
                        Path(ellipseIn: CGRect(x: pt.x - haloR, y: pt.y - haloR, width: haloR * 2, height: haloR * 2)),
                        with: .color(accentColor)
                    )

                    let coreR = max(2.6, min(refSize.width, refSize.height) * 0.025) * cometScale
                    var coreCtx = context
                    coreCtx.opacity = 0.92 * orbitOpacity
                    coreCtx.fill(
                        Path(ellipseIn: CGRect(x: pt.x - coreR, y: pt.y - coreR, width: coreR * 2, height: coreR * 2)),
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
