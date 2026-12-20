//
//  FocusGravity.swift
//  UI
//
//  Shake mode for the Focus screen. A shake breaks the screen loose: every separate bit of ink in the
//  date and the greeting (letters, the dot of an i, the dot of a ?), the star and the ring become bodies
//  that fall with the phone's gravity, collide by their shapes and can be dragged and thrown. The star
//  stays threaded through the ring's hole. Tapping empty space puts everything back.
//
//  Shaking on heats the pieces up (heartbeat to blue, then blue, green, yellow, orange, red). Past red
//  the screen freezes, trembles and goes off in a finale (supernova, black hole or vortex), then
//  re-forms and the greeting line says something about it. After three finales in half an hour it gets
//  tired and a shake only earns a tired message.
//

#if os(iOS)
import SwiftUI
import Foundation
import CoreText
import CoreMotion
import UIKit
import Theme

// MARK: - Shake and tilt from the motion sensors

/// Polls Core Motion each frame (no callbacks, so nothing crosses threads).
@MainActor
final class FocusShakeDetector {
    private let manager = CMMotionManager()
    private var lastShake: TimeInterval = 0
    /// Gravity in screen coordinates, in g. Upright portrait is (0, 1).
    private(set) var gravity = CGVector(dx: 0, dy: 1)

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 60.0
        manager.startDeviceMotionUpdates()
    }

    func stop() {
        if manager.isDeviceMotionActive { manager.stopDeviceMotionUpdates() }
    }

    private var lastJolt: TimeInterval = 0

    /// Returns true once per shake. Breaking the screen loose takes a real shake: two jolts above 1.9 g
    /// within 0.7 s, so a bump or a quick turn of the phone doesn't set it off. Once loose (`loose`),
    /// single jolts above 1.5 g count, to keep the heat building.
    func poll(now: TimeInterval, loose: Bool = false) -> Bool {
        guard let dm = manager.deviceMotion else { return false }
        gravity = CGVector(dx: dm.gravity.x, dy: -dm.gravity.y)
        let a = dm.userAcceleration
        let mag = (a.x * a.x + a.y * a.y + a.z * a.z).squareRoot()
        let threshold = loose ? 1.5 : 1.9
        guard mag > threshold, now - lastShake > 0.22 else { return false }
        lastShake = now
        if loose { return true }
        if now - lastJolt < 0.7 {
            lastJolt = 0
            return true
        }
        lastJolt = now
        return false
    }
}

// MARK: - Bodies

enum FocusGravityKind { case ink, star, ring }

struct FocusGravityCollider { var x: Double; var y: Double; var r: Double }

struct FocusGravityPiece {
    var kind: FocusGravityKind
    var path: Path
    var inkAlpha: Double
    var colliders: [FocusGravityCollider]
    var x: Double, y: Double, a: Double
    var vx = 0.0, vy = 0.0, w = 0.0
    var im: Double, iI: Double, br: Double
    var hx: Double, hy: Double, ha: Double
    var sc = 1.0, op = 1.0, jx = 0.0, jy = 0.0
    var tint: Color?
    // where the piece was when a finale started, and a random seed
    var fx = 0.0, fy = 0.0, fa = 0.0, fr = 0.0, fth = 0.0, fhr = 0.0, fhth = 0.0, seed = 0.0

    init(kind: FocusGravityKind, path: Path = Path(), inkAlpha: Double = 1, colliders: [FocusGravityCollider], x: Double, y: Double, a: Double) {
        self.kind = kind
        self.path = path
        self.inkAlpha = inkAlpha
        self.colliders = colliders
        self.x = x; self.y = y; self.a = a
        self.hx = x; self.hy = y; self.ha = a
        var m = 0.0, inertia = 0.0, br = 0.0
        for c in colliders {
            let mi = Double.pi * c.r * c.r
            m += mi
            inertia += mi * (c.r * c.r / 2 + c.x * c.x + c.y * c.y)
            br = max(br, (c.x * c.x + c.y * c.y).squareRoot() + c.r)
        }
        self.im = 1 / max(m, 0.001)
        self.iI = 1 / max(inertia, 0.001)
        self.br = br
    }
}

/// One thing for the Canvas to draw, already in screen coordinates.
enum FocusGravityDraw {
    case fill(Path, Color, Double)
    case stroke(Path, Color, CGFloat)
    case glow(CGPoint, CGFloat, Color, Double)
    case hole(CGPoint, CGFloat, Double, Double)
}

enum FocusGravityEvent: Equatable {
    case none
    case returned
    case finaleFinished(FocusGravityEngine.Finale)
}

// MARK: - Engine

@MainActor
final class FocusGravityEngine {
    enum Finale: Equatable { case supernova, blackHole, vortex }

    static let heatMax = 7.0
    // A tad snappier than the first version: stronger gravity, less air drag, faster top speed.
    private let gAcc = 620.0, linDamp = 0.55, angDamp = 1.0, restitution = 0.32, friction = 0.25, vMax = 650.0, wMax = 8.0

    var pieces: [FocusGravityPiece] = []
    var size: CGSize = .zero
    private var logoScale = 1.0
    private var starIndex = -1, ringIndex = -1
    private var holeA = 0.0, holeB = 0.0
    /// The star starts threaded through the ring, but a hard enough pull breaks it free.
    private var linked = true
    private var pairCollides = false
    private var starVB = Path(), ringBackVB = Path(), ringFrontVB = Path()

    private var grab: (index: Int, lx: Double, ly: Double, tx: Double, ty: Double)?
    private var returnT0: TimeInterval?
    private var returnFrom: [(x: Double, y: Double, a: Double, ta: Double)] = []

    var energy = 0.0
    private var heat = 0.0
    private(set) var finale: Finale?
    private var finaleT0: TimeInterval = 0
    private var center = CGPoint.zero
    private var cx: Double { Double(center.x) }
    private var cy: Double { Double(center.y) }
    private var maxR = 1.0
    private var swapped = false
    private var lastFinale: Finale?
    private var lastTick: TimeInterval?

    var isReturning: Bool { returnT0 != nil }

    // MARK: Building

    func begin(
        size: CGSize,
        textBlocks: [(text: String, font: UIFont, kern: CGFloat, frame: CGRect, alpha: Double)],
        logoScale s: Double,
        starPosition: CGPoint,
        ringPosition: CGPoint,
        starAngleDegrees: Double,
        ringAngleDegrees: Double
    ) {
        self.size = size
        logoScale = s
        pieces = []
        grab = nil; returnT0 = nil; finale = nil; energy = 0; heat = 0; lastTick = nil

        for block in textBlocks {
            for (p, c) in Self.inkPieces(text: block.text, font: block.font, kern: block.kern, frame: block.frame) {
                let r = p.boundingRect
                let rr = max(1.6, min(r.width, r.height) / 2)
                let long = max(r.width, r.height) / 2 - rr
                var cols: [FocusGravityCollider]
                if long > 1 {
                    cols = r.height >= r.width
                        ? [.init(x: 0, y: -long, r: rr), .init(x: 0, y: long, r: rr)]
                        : [.init(x: -long, y: 0, r: rr), .init(x: long, y: 0, r: rr)]
                    if long > rr * 2.2 { cols.append(.init(x: 0, y: 0, r: rr)) }
                } else {
                    cols = [.init(x: 0, y: 0, r: rr)]
                }
                pieces.append(FocusGravityPiece(kind: .ink, path: p, inkAlpha: block.alpha, colliders: cols, x: c.x, y: c.y, a: 0))
            }
        }

        let vb = AmgiLogoGeometry.viewBoxSize
        starVB = AmgiLogoGeometry.starPath(in: vb)
        ringBackVB = AmgiLogoGeometry.orbitHalfPath(in: vb, frontHalf: false)
        ringFrontVB = AmgiLogoGeometry.orbitHalfPath(in: vb, frontHalf: true)

        // The ring: circles along the middle of its band, so it is hollow.
        var ringCols: [FocusGravityCollider] = []
        let tilt = AmgiLogoGeometry.orbitTiltDegrees * .pi / 180
        for i in 0..<64 {
            let t = Double(i) / 64 * 2 * .pi
            let ex = 321 * cos(t), ey = 74 * sin(t)
            ringCols.append(.init(x: (ex * cos(tilt) - ey * sin(tilt)) * s, y: (ex * sin(tilt) + ey * cos(tilt)) * s, r: 10 * s))
        }
        ringIndex = pieces.count
        pieces.append(FocusGravityPiece(kind: .ring, colliders: ringCols, x: ringPosition.x, y: ringPosition.y, a: ringAngleDegrees * .pi / 180))

        // The star: a core and three circles along each point.
        var starCols: [FocusGravityCollider] = [.init(x: 0, y: 0, r: 92 * s)]
        let sc = AmgiLogoGeometry.starCenter
        for tip in AmgiLogoGeometry.baseTips {
            let dx = Double(tip.x - sc.x), dy = Double(tip.y - sc.y)
            for (k, r) in [(0.5, 52.0), (0.72, 32.0), (0.9, 14.0)] {
                starCols.append(.init(x: dx * k * s, y: dy * k * s, r: r * s))
            }
        }
        starIndex = pieces.count
        var a = starAngleDegrees.truncatingRemainder(dividingBy: 360)
        if a < 0 { a += 360 }
        pieces.append(FocusGravityPiece(kind: .star, colliders: starCols, x: starPosition.x, y: starPosition.y, a: a * .pi / 180))

        linked = true
        pairCollides = false
        holeA = 314 * s - 10
        holeB = 68 * s - 4
    }

    /// Splits text into its separate bits of ink, each with its holes (the inside of an o stays with the o).
    static func inkPieces(text: String, font: UIFont, kern: CGFloat, frame: CGRect) -> [(Path, CGPoint)] {
        let attr = NSAttributedString(string: text, attributes: [.font: font, .kern: kern])
        let setter = CTFramesetterCreateWithAttributedString(attr as CFAttributedString)
        let boxH: CGFloat = 2000
        let box = CGPath(rect: CGRect(x: 0, y: 0, width: frame.width + 2, height: boxH), transform: nil)
        let ctFrame = CTFramesetterCreateFrame(setter, CFRange(location: 0, length: 0), box, nil)
        let lines = (CTFrameGetLines(ctFrame) as? [CTLine]) ?? []
        guard !lines.isEmpty else { return [] }
        var origins = [CGPoint](repeating: .zero, count: lines.count)
        CTFrameGetLineOrigins(ctFrame, CFRange(location: 0, length: 0), &origins)

        var out: [(Path, CGPoint)] = []
        for (li, line) in lines.enumerated() {
            let runs = (CTLineGetGlyphRuns(line) as? [CTRun]) ?? []
            for run in runs {
                let n = CTRunGetGlyphCount(run)
                guard n > 0 else { continue }
                var glyphs = [CGGlyph](repeating: 0, count: n)
                var positions = [CGPoint](repeating: .zero, count: n)
                CTRunGetGlyphs(run, CFRange(location: 0, length: 0), &glyphs)
                CTRunGetPositions(run, CFRange(location: 0, length: 0), &positions)
                let attrs = CTRunGetAttributes(run) as NSDictionary
                let runFont = (attrs[kCTFontAttributeName as String] as? UIFont) ?? font
                let ctFont = runFont as CTFont
                for gi in 0..<n {
                    var t = CGAffineTransform(
                        a: 1, b: 0, c: 0, d: -1,
                        tx: frame.minX + origins[li].x + positions[gi].x,
                        ty: frame.minY + (boxH - origins[li].y - positions[gi].y)
                    )
                    guard let gp = CTFontCreatePathForGlyph(ctFont, glyphs[gi], &t) else { continue }
                    for group in splitContours(Path(gp)) {
                        let r = group.boundingRect
                        guard r.width * r.height > 0.5 else { continue }
                        let c = CGPoint(x: r.midX, y: r.midY)
                        out.append((group.offsetBy(dx: -c.x, dy: -c.y), c))
                    }
                }
            }
        }
        return out
    }

    private static func splitContours(_ path: Path) -> [Path] {
        var contours: [Path] = []
        var cur = Path()
        path.forEach { el in
            switch el {
            case .move(let p):
                if !cur.isEmpty { contours.append(cur) }
                cur = Path()
                cur.move(to: p)
            case .line(let p): cur.addLine(to: p)
            case .quadCurve(let p, let c): cur.addQuadCurve(to: p, control: c)
            case .curve(let p, let c1, let c2): cur.addCurve(to: p, control1: c1, control2: c2)
            case .closeSubpath: cur.closeSubpath()
            }
        }
        if !cur.isEmpty { contours.append(cur) }
        let sorted = contours.map { ($0, $0.boundingRect) }.sorted { $0.1.width * $0.1.height > $1.1.width * $1.1.height }
        var groups: [(Path, CGRect)] = []
        for (p, r) in sorted {
            if let idx = groups.firstIndex(where: { $0.1.insetBy(dx: -0.5, dy: -0.5).contains(r) }) {
                groups[idx].0.addPath(p)
            } else {
                groups.append((p, r))
            }
        }
        return groups.map(\.0)
    }

    // MARK: Input

    func kick() {
        guard finale == nil, returnT0 == nil else { return }
        for i in pieces.indices {
            pieces[i].vx += Double.random(in: -1...1) * 300
            pieces[i].vy += Double.random(in: -1...1) * 260 - 120
            pieces[i].w += Double.random(in: -1...1) * 3.5
        }
    }

    /// Adds heat. Returns true when it boils over into a finale.
    func addHeat(now: TimeInterval) -> Bool {
        guard finale == nil, returnT0 == nil else { return false }
        energy = min(Self.heatMax + 0.2, energy + 0.62)
        if energy >= Self.heatMax {
            startFinale(now: now)
            return true
        }
        return false
    }

    func pointerDown(at p: CGPoint) -> Bool {
        guard finale == nil, returnT0 == nil else { return false }
        for i in pieces.indices.reversed() {
            let b = pieces[i]
            if worldCircles(b).contains(where: { hypot($0.x - p.x, $0.y - p.y) < $0.r + 9 }) {
                let c = cos(-b.a), s = sin(-b.a), dx = p.x - b.x, dy = p.y - b.y
                grab = (i, dx * c - dy * s, dx * s + dy * c, Double(p.x), Double(p.y))
                return true
            }
        }
        return false
    }

    func pointerMoved(to p: CGPoint) {
        guard var g = grab else { return }
        g.tx = p.x; g.ty = p.y
        grab = g
    }

    func pointerUp() { grab = nil }

    func startReturn(now: TimeInterval) {
        guard returnT0 == nil, finale == nil else { return }
        grab = nil
        returnT0 = now
        returnFrom = pieces.map { b -> (x: Double, y: Double, a: Double, ta: Double) in
            var d = (b.a - b.ha).truncatingRemainder(dividingBy: 2 * .pi)
            if d > .pi { d -= 2 * .pi } else if d < -.pi { d += 2 * .pi }
            return (x: b.x, y: b.y, a: b.a, ta: b.a - d)
        }
    }

    // MARK: Frame

    func tick(now: TimeInterval, gravity: CGVector) -> FocusGravityEvent {
        let dt = min(0.1, max(0, now - (lastTick ?? now)))
        lastTick = now

        if let f = finale {
            if finaleFrame(f, t: now - finaleT0) {
                finale = nil
                energy = 0; heat = 0
                return .finaleFinished(f)
            }
            return .none
        }

        energy = max(0, energy - 0.45 * dt)
        heat += (energy - heat) * min(1, dt * 2.5)

        if let t0 = returnT0 {
            let k = min(1, (now - t0) / 0.85)
            let e = k < 0.5 ? 4 * k * k * k : 1 - pow(-2 * k + 2, 3) / 2
            for i in pieces.indices where i < returnFrom.count {
                let s = returnFrom[i]
                pieces[i].x = s.x + (pieces[i].hx - s.x) * e
                pieces[i].y = s.y + (pieces[i].hy - s.y) * e
                pieces[i].a = s.a + (s.ta - s.a) * e
            }
            if k >= 1 { returnT0 = nil; return .returned }
            return .none
        }

        let n = max(1, Int(ceil(dt / 0.006)))
        for _ in 0..<n { step(dt / Double(n), gravity: gravity) }
        return .none
    }

    private func worldCircles(_ b: FocusGravityPiece) -> [FocusGravityCollider] {
        let c = cos(b.a), s = sin(b.a)
        return b.colliders.map { .init(x: b.x + $0.x * c - $0.y * s, y: b.y + $0.x * s + $0.y * c, r: $0.r) }
    }

    private func cross(_ ax: Double, _ ay: Double, _ bx: Double, _ by: Double) -> Double { ax * by - ay * bx }

    /// Resolves a contact. n points from body i to body j; j nil means a wall.
    private func impulse(_ i: Int, _ j: Int?, px: Double, py: Double, nx: Double, ny: Double, pen: Double) {
        let A = pieces[i]
        let rax = px - A.x, ray = py - A.y
        var rbx = 0.0, rby = 0.0, imB = 0.0, iIB = 0.0, vbx = 0.0, vby = 0.0
        if let j {
            let B = pieces[j]
            rbx = px - B.x; rby = py - B.y; imB = B.im; iIB = B.iI
            vbx = B.vx - B.w * rby; vby = B.vy + B.w * rbx
        }
        let vax = A.vx - A.w * ray, vay = A.vy + A.w * rax
        let rvx = vbx - vax, rvy = vby - vay, vn = rvx * nx + rvy * ny
        let ran = cross(rax, ray, nx, ny), rbn = cross(rbx, rby, nx, ny)
        let den = A.im + imB + ran * ran * A.iI + rbn * rbn * iIB
        if vn < 0 {
            let jn = -(1 + restitution) * vn / den
            let tx = -ny, ty = nx, vt = rvx * tx + rvy * ty
            let rat = cross(rax, ray, tx, ty), rbt = cross(rbx, rby, tx, ty)
            var jt = -vt / (A.im + imB + rat * rat * A.iI + rbt * rbt * iIB)
            jt = max(-friction * jn, min(friction * jn, jt))
            let jx = nx * jn + tx * jt, jy = ny * jn + ty * jt
            pieces[i].vx -= jx * A.im; pieces[i].vy -= jy * A.im; pieces[i].w -= cross(rax, ray, jx, jy) * A.iI
            if let j {
                pieces[j].vx += jx * imB; pieces[j].vy += jy * imB; pieces[j].w += cross(rbx, rby, jx, jy) * iIB
            }
        }
        let corr = max(0, pen - 0.3) * 0.7 / (A.im + imB)
        pieces[i].x -= nx * corr * A.im; pieces[i].y -= ny * corr * A.im
        if let j { pieces[j].x += nx * corr * imB; pieces[j].y += ny * corr * imB }
    }

    private func step(_ h: Double, gravity: CGVector) {
        let gx = Double(gravity.dx) * gAcc, gy = Double(gravity.dy) * gAcc
        let top = 0.0, bottom = Double(size.height), left = 0.0, right = Double(size.width)
        for i in pieces.indices {
            pieces[i].vx += gx * h; pieces[i].vy += gy * h
            pieces[i].vx *= exp(-linDamp * h); pieces[i].vy *= exp(-linDamp * h); pieces[i].w *= exp(-angDamp * h)
            if let g = grab, g.index == i {
                let b = pieces[i], c = cos(b.a), s = sin(b.a)
                let rx = g.lx * c - g.ly * s, ry = g.lx * s + g.ly * c
                let vpx = b.vx - b.w * ry, vpy = b.vy + b.w * rx
                let dvx = (g.tx - (b.x + rx)) * 13 - vpx, dvy = (g.ty - (b.y + ry)) * 13 - vpy
                let jx = dvx * 0.38 / (b.im + ry * ry * b.iI), jy = dvy * 0.38 / (b.im + rx * rx * b.iI)
                pieces[i].vx += jx * b.im; pieces[i].vy += jy * b.im; pieces[i].w += cross(rx, ry, jx, jy) * b.iI
            }
            let sp = hypot(pieces[i].vx, pieces[i].vy)
            if sp > vMax { pieces[i].vx *= vMax / sp; pieces[i].vy *= vMax / sp }
            pieces[i].w = max(-wMax, min(wMax, pieces[i].w))
            pieces[i].x += pieces[i].vx * h; pieces[i].y += pieces[i].vy * h; pieces[i].a += pieces[i].w * h
        }
        for i in pieces.indices {
            for k in worldCircles(pieces[i]) {
                if k.x - k.r < left { impulse(i, nil, px: k.x - k.r, py: k.y, nx: -1, ny: 0, pen: left - (k.x - k.r)) }
                if k.x + k.r > right { impulse(i, nil, px: k.x + k.r, py: k.y, nx: 1, ny: 0, pen: k.x + k.r - right) }
                if k.y - k.r < top { impulse(i, nil, px: k.x, py: k.y - k.r, nx: 0, ny: -1, pen: top - (k.y - k.r)) }
                if k.y + k.r > bottom { impulse(i, nil, px: k.x, py: k.y + k.r, nx: 0, ny: 1, pen: k.y + k.r - bottom) }
            }
        }
        let world = pieces.map(worldCircles)
        for i in pieces.indices {
            for j in (i + 1)..<pieces.count {
                if (i == starIndex && j == ringIndex) || (i == ringIndex && j == starIndex) {
                    // Linked: handled below. Just broken free: let them separate before they collide again.
                    if linked || !pairCollides { continue }
                }
                if hypot(pieces[i].x - pieces[j].x, pieces[i].y - pieces[j].y) > pieces[i].br + pieces[j].br { continue }
                for p in world[i] {
                    for q in world[j] {
                        let dx = q.x - p.x, dy = q.y - p.y, rr = p.r + q.r, d2 = dx * dx + dy * dy
                        if d2 < rr * rr && d2 > 1e-6 {
                            let d = d2.squareRoot(), nx = dx / d, ny = dy / d
                            impulse(i, j, px: p.x + nx * p.r, py: p.y + ny * p.r, nx: nx, ny: ny, pen: rr - d)
                        }
                    }
                }
            }
        }
        linkStarAndRing()
    }

    /// The star passes through the ring's hole: its centre may move anywhere inside the hole, never past the band.
    private func linkStarAndRing() {
        guard starIndex >= 0, ringIndex >= 0 else { return }
        let R = pieces[ringIndex], S = pieces[starIndex]
        if !linked {
            if !pairCollides && hypot(S.x - R.x, S.y - R.y) > S.br + R.br { pairCollides = true }
            return
        }
        let th = R.a + AmgiLogoGeometry.orbitTiltDegrees * .pi / 180, c = cos(th), s = sin(th)
        let dx = S.x - R.x, dy = S.y - R.y
        let u = dx * c + dy * s, v = -dx * s + dy * c
        let k = hypot(u / holeA, v / holeB)
        guard k > 1 else { return }
        var nu = u / (holeA * holeA), nv = v / (holeB * holeB)
        let nl = hypot(nu, nv); nu /= nl; nv /= nl
        let nx = nu * c - nv * s, ny = nu * s + nv * c
        let eu = u - u / k, ev = v - v / k, ex = eu * c - ev * s, ey = eu * s + ev * c
        let wS = S.im / (S.im + R.im), wR = R.im / (S.im + R.im)
        pieces[starIndex].x -= ex * wS; pieces[starIndex].y -= ey * wS
        pieces[ringIndex].x += ex * wR; pieces[ringIndex].y += ey * wR
        let rvn = (S.vx - R.vx) * nx + (S.vy - R.vy) * ny
        // Pulled out hard enough (a throw or a strong shake): the star slips free of the ring.
        if rvn > 320 {
            linked = false
            return
        }
        if rvn > 0 {
            let j = rvn * 1.25 / (S.im + R.im)
            pieces[starIndex].vx -= nx * j * S.im; pieces[starIndex].vy -= ny * j * S.im
            pieces[ringIndex].vx += nx * j * R.im; pieces[ringIndex].vy += ny * j * R.im
        }
    }

    // MARK: Heat colours

    static func beat(_ t: Double, rate: Double) -> Double {
        let p = (t * rate).truncatingRemainder(dividingBy: 1)
        return min(1, exp(-pow((p - 0.08) / 0.05, 2)) + 0.65 * exp(-pow((p - 0.28) / 0.05, 2)))
    }

    private func heatColor(_ h: Double, t: Double, palette: Palette, isDark: Bool) -> (Color, Double) {
        let ink = palette.textPrimary
        guard h >= 0.04 else { return (ink, 0) }
        let orange = palette.warning.mix(with: palette.danger, by: 0.5)
        let stops = [palette.accent, palette.positive, palette.warning, orange, palette.danger]
        let b = Self.beat(t, rate: 1.05 + 0.22 * h)
        if h <= 2 {
            let k = h <= 1 ? b * h : b + (1 - b) * (h - 1)
            return (ink.mix(with: palette.accent, by: min(1, k)), b)
        }
        let x = min(4.0, h - 2), i = min(3, Int(x)), f = x - Double(i)
        let col = stops[i].mix(with: stops[i + 1], by: f)
        return (col.mix(with: isDark ? .white : .black, by: b * 0.18), b)
    }

    // MARK: Finales

    private func startFinale(now: TimeInterval) {
        let all: [Finale] = [.supernova, .blackHole, .vortex]
        let choices = all.filter { $0 != lastFinale }
        let f = choices.randomElement() ?? .supernova
        lastFinale = f
        finale = f
        finaleT0 = now
        grab = nil
        swapped = false
        center = CGPoint(x: size.width / 2, y: size.height * 0.47) // cx, cy read it
        for i in pieces.indices {
            let b = pieces[i]
            pieces[i].fx = b.x; pieces[i].fy = b.y; pieces[i].fa = b.a
            pieces[i].fr = hypot(b.x - cx, b.y - cy)
            pieces[i].fth = atan2(b.y - cy, b.x - cx)
            pieces[i].fhr = hypot(b.hx - cx, b.hy - cy)
            pieces[i].fhth = atan2(b.hy - cy, b.hx - cx)
            pieces[i].seed = Double.random(in: 0..<1)
        }
        maxR = max(1, pieces.map(\.fr).max() ?? 1)
    }

    private var flash = 0.0, flashScale = 0.2
    private var holeScale = 0.0, holeOpacity = 0.0, holeSpin = 0.0

    private func clamp01(_ x: Double) -> Double { max(0, min(1, x)) }
    private func eio(_ k: Double) -> Double { k < 0.5 ? 4 * k * k * k : 1 - pow(-2 * k + 2, 3) / 2 }
    private func eout(_ k: Double) -> Double { 1 - pow(1 - k, 3) }
    private func eback(_ k: Double) -> Double { 1 + 2.4 * pow(k - 1, 3) + 1.4 * pow(k - 1, 2) }

    /// Moves every piece for the current moment of the finale. Returns true when it is over.
    private func finaleFrame(_ f: Finale, t: Double) -> Bool {
        flash = 0; holeOpacity = 0
        for i in pieces.indices { pieces[i].jx = 0; pieces[i].jy = 0 }

        // Everything stops where it is and trembles harder and harder.
        if t < 0.9 {
            let k = t / 0.9, amp = 1 + 5 * k * k
            for i in pieces.indices {
                pieces[i].x = pieces[i].fx; pieces[i].y = pieces[i].fy; pieces[i].a = pieces[i].fa
                pieces[i].jx = Double.random(in: -1...1) * amp; pieces[i].jy = Double.random(in: -1...1) * amp
                pieces[i].sc = 1; pieces[i].op = 1; pieces[i].tint = nil
            }
            pieces[starIndex].sc = 1 + 0.08 * Self.beat(t, rate: 3.2)
            return false
        }

        switch f {
        case .supernova:
            let S = starIndex, R = ringIndex
            if t < 1.7 {
                // The star glides to the middle, spinning up and heating to white.
                let k = eio((t - 0.9) / 0.8)
                let sx = pieces[S].fx + (cx - pieces[S].fx) * k, sy = pieces[S].fy + (cy - pieces[S].fy) * k
                pieces[S].x = sx; pieces[S].y = sy; pieces[S].a = pieces[S].fa + k * k * 4; pieces[S].sc = 1 + 0.3 * k
                pieces[R].x = sx + (pieces[R].fx - pieces[S].fx); pieces[R].y = sy + (pieces[R].fy - pieces[S].fy)
                pieces[R].a = pieces[R].fa + k * k * 1.5; pieces[R].sc = 1 + 0.15 * k
                pieces[S].tint = whiteHot(k); pieces[R].tint = whiteHot(k)
                for i in pieces.indices where i != S && i != R {
                    let a = 1 + 6 * k
                    pieces[i].jx = Double.random(in: -1...1) * a; pieces[i].jy = Double.random(in: -1...1) * a
                }
                return false
            }
            if t < 2.05 {
                // It swells and flashes; everything else is blown outward.
                let k = clamp01((t - 1.7) / 0.35)
                pieces[S].sc = 1.3 + 1.4 * k * k; pieces[S].a += 0.2; pieces[R].sc = 1.15 + 0.8 * k * k
                for i in pieces.indices where i != S && i != R {
                    let d = max(1, hypot(pieces[i].fx - cx, pieces[i].fy - cy))
                    pieces[i].x = pieces[i].fx + (pieces[i].fx - cx) / d * 160 * k * k
                    pieces[i].y = pieces[i].fy + (pieces[i].fy - cy) / d * 160 * k * k
                    pieces[i].tint = whiteHot(k)
                }
                flash = k; flashScale = 0.2 + 3.2 * k
                return false
            }
            if !swapped {
                swapped = true
                for i in pieces.indices {
                    pieces[i].x = pieces[i].hx; pieces[i].y = pieces[i].hy; pieces[i].a = pieces[i].ha
                    pieces[i].sc = 1.25; pieces[i].op = 0; pieces[i].tint = nil
                }
            }
            // The light fades and the screen re-forms out of it.
            let k = clamp01((t - 2.05) / 0.95)
            flash = 1 - eout(k); flashScale = 3.4 + 1.5 * k
            for i in pieces.indices {
                let d = clamp01((k - pieces[i].fhr / maxR * 0.25) / 0.75)
                pieces[i].op = eout(d); pieces[i].sc = 1.25 - 0.25 * eout(d)
            }
            return t >= 3.05

        case .blackHole:
            if t < 1.4 { holeScale = eback(clamp01((t - 0.9) / 0.5)) }
            else if t < 2.9 { holeScale = 1 + 0.06 * sin(t * 14) }
            else if t < 3.3 { holeScale = 1 - 0.45 * eio((t - 2.9) / 0.4) }
            else { let k = clamp01((t - 3.3) / 0.5); holeScale = 0.55 * (1 - k) }
            holeOpacity = t < 3.3 ? 1 : 1 - clamp01((t - 3.3) / 0.5)
            holeSpin = t * 7.3
            if t < 3.3 {
                // Pulled in on a tightening spiral, smallest pieces first.
                for i in pieces.indices {
                    let d = (1 - min(1, pieces[i].br / 60)) * 0.2 + pieces[i].fr / maxR * 0.35
                    let p = clamp01((t - 1.3 - d) / 1.15), e = p * p * p
                    let r = pieces[i].fr * (1 - e), th = pieces[i].fth + e * 7.5
                    pieces[i].x = cx + r * cos(th); pieces[i].y = cy + r * sin(th)
                    pieces[i].a = pieces[i].fa + e * 12; pieces[i].sc = 1 - 0.97 * e; pieces[i].op = p >= 1 ? 0 : 1
                    pieces[i].tint = nil
                }
                return false
            }
            // And flung back out, each piece landing in its place.
            for i in pieces.indices {
                let d = pieces[i].fhr / maxR * 0.3, p = clamp01((t - 3.3 - d) / 0.95), e = eout(p)
                let r = pieces[i].fhr * e, th = pieces[i].fhth - (1 - e) * 6
                pieces[i].x = cx + r * cos(th); pieces[i].y = cy + r * sin(th)
                pieces[i].a = pieces[i].ha - (1 - e) * 9; pieces[i].sc = 0.03 + 0.97 * e; pieces[i].op = p > 0 ? 1 : 0
                pieces[i].tint = nil
            }
            return t >= 4.55

        case .vortex:
            func orbitR(_ i: Int) -> Double { (i == starIndex || i == ringIndex) ? 0 : 92 + Double(i % 6) * 13 + pieces[i].seed * 10 }
            if t < 2.6 {
                // A rainbow whirlpool around the star and ring, which spin in the middle.
                let k = (t - 0.9) / 1.7
                for i in pieces.indices {
                    let R = orbitR(i), rr = pieces[i].fr + (R - pieces[i].fr) * eio(min(1, k * 1.4))
                    let th = pieces[i].fth + 2.2 * (k + 2.5 * k * k * k) * (1 + pieces[i].seed * 0.3)
                    pieces[i].x = cx + rr * cos(th); pieces[i].y = cy + rr * 0.8 * sin(th)
                    pieces[i].a = pieces[i].fa + k * k * 9; pieces[i].sc = 1; pieces[i].op = 1
                    pieces[i].tint = Color(hue: ((Double(i) * 23 + t * 300).truncatingRemainder(dividingBy: 360)) / 360, saturation: 0.85, brightness: 1)
                }
                return false
            }
            if t < 2.95 {
                // It crunches into a white point...
                let k = eio(clamp01((t - 2.6) / 0.35))
                for i in pieces.indices {
                    let R = orbitR(i), th = pieces[i].fth + 2.2 * 3.5 * (1 + pieces[i].seed * 0.3) + k * 2, rr = R * (1 - k)
                    pieces[i].x = cx + rr * cos(th); pieces[i].y = cy + rr * 0.8 * sin(th)
                    pieces[i].sc = 1 - 0.7 * k; pieces[i].tint = .white
                }
                return false
            }
            // ...and pops back into place.
            let p = clamp01((t - 2.95) / 1.0)
            for i in pieces.indices {
                let d = clamp01((p - pieces[i].seed * 0.15) / 0.85), e = eback(d)
                pieces[i].x = cx + (pieces[i].hx - cx) * e; pieces[i].y = cy + (pieces[i].hy - cy) * e
                pieces[i].a = pieces[i].ha + (1 - d) * 5; pieces[i].sc = 0.3 + 0.7 * min(1, e)
                pieces[i].tint = d >= 1 ? nil : Color.white.opacity(1 - d)
            }
            return t >= 4.0
        }
    }

    private func whiteHot(_ k: Double) -> Color { Color(red: 1, green: 0.38, blue: 0.53).mix(with: .white, by: k) }

    // MARK: Drawing

    func drawList(now: TimeInterval, palette: Palette, pageBackground: Color, isDark: Bool) -> [FocusGravityDraw] {
        var out: [FocusGravityDraw] = []
        let (heatCol, b) = heatColor(heat * 6 / Self.heatMax * 1.17, t: now, palette: palette, isDark: isDark)
        if finale == nil && starIndex >= 0 { pieces[starIndex].sc = 1 + 0.07 * b * min(1, heat) }
        let finaleRed = finale != nil && finaleT0 > 0 && (now - finaleT0) < 0.9
        let baseColor = finaleRed ? palette.danger.mix(with: .white, by: Self.beat(now, rate: 3.2) * 0.25) : heatCol

        func color(_ p: FocusGravityPiece) -> Color {
            if let t = p.tint { return t }
            if finale == .blackHole { return palette.danger.mix(with: palette.accent, by: 0.5) }
            return baseColor
        }
        func transform(_ p: FocusGravityPiece, vbCenter: CGPoint?) -> CGAffineTransform {
            var t = CGAffineTransform.identity
            if let c = vbCenter {
                t = t.concatenating(CGAffineTransform(translationX: -c.x, y: -c.y))
                t = t.concatenating(CGAffineTransform(scaleX: logoScale * p.sc, y: logoScale * p.sc))
            } else {
                t = t.concatenating(CGAffineTransform(scaleX: p.sc, y: p.sc))
            }
            t = t.concatenating(CGAffineTransform(rotationAngle: p.a))
            t = t.concatenating(CGAffineTransform(translationX: p.x + p.jx, y: p.y + p.jy))
            return t
        }

        if starIndex >= 0 {
            let s = pieces[starIndex]
            out.append(.glow(CGPoint(x: s.x, y: s.y), 150, palette.accent, 0.22 * s.op))
        }
        if ringIndex >= 0 {
            let r = pieces[ringIndex]
            out.append(.fill(ringBackVB.applying(transform(r, vbCenter: AmgiLogoGeometry.orbitCenter)), color(r), r.op))
        }
        if starIndex >= 0 {
            let s = pieces[starIndex]
            out.append(.fill(starVB.applying(transform(s, vbCenter: AmgiLogoGeometry.starCenter)), color(s), s.op))
        }
        if ringIndex >= 0 {
            let r = pieces[ringIndex]
            let front = ringFrontVB.applying(transform(r, vbCenter: AmgiLogoGeometry.orbitCenter))
            out.append(.stroke(front, pageBackground, 3))
            out.append(.fill(front, color(r), r.op))
        }
        for p in pieces where p.kind == .ink && p.op > 0.001 {
            out.append(.fill(p.path.applying(transform(p, vbCenter: nil)), color(p), p.op * p.inkAlpha))
        }
        if holeOpacity > 0.001 && holeScale > 0.001 {
            out.append(.hole(center, 48 * holeScale, holeSpin, holeOpacity))
        }
        if flash > 0.001 {
            out.append(.glow(center, 150 * flashScale, .white, flash))
        }
        return out
    }
}

// MARK: - Messages and tiredness

enum FocusGravityMessages {
    private static let finalesKey = "amgi.focus.gravity.finales"
    @MainActor private static var lastPicked: [String: String] = [:]

    static let first = ["Oof, that was wild.", "Whoa. Everyone okay?", "Well, that escalated.", "Okay, that was a lot.", "Back in one piece.", "Nobody saw that.", "Phew. Where were we?", "The universe is back in order.", "That's one way to warm up.", "All pieces accounted for.", "Did the floor move?", "Big bang, small mess."]
    static let supernova = ["Supernova survived.", "Went nova. Came back.", "That was bright."]
    static let blackHole = ["Spaghettified and back.", "Escaped the event horizon.", "Back from the other side."]
    static let vortex = ["Dizzy, but fine.", "Still spinning a little.", "Round and round and back."]
    static let second = ["Twice! You're enjoying this.", "Round two, done.", "Again? Okay, again.", "That never gets old. Almost."]
    static let third = ["Okay, last one. I'm wiped.", "That's three. I need a break.", "No more, I'm out of stardust."]
    static let tired = ["Too tired to explode. Review?", "Shaking won't do the reviews.", "Still waiting for you.", "Zzz. Tap the star when you're ready.", "That's enough cosmos for today.", "Let's put that energy into cards.", "I'm out of energy. Your cards aren't.", "Your cards are still here."]

    @MainActor static func pick(_ pool: [String], key: String) -> String {
        let options = pool.filter { $0 != lastPicked[key] }
        let m = options.randomElement() ?? pool[0]
        lastPicked[key] = m
        return m
    }

    /// Finale times from the last half hour, kept across launches.
    static func recentFinales() -> [Double] {
        let now = Date().timeIntervalSince1970
        let all = UserDefaults.standard.array(forKey: finalesKey) as? [Double] ?? []
        return all.filter { now - $0 < 30 * 60 }
    }

    static func isTired() -> Bool { recentFinales().count >= 3 }

    static func recordFinale() {
        UserDefaults.standard.set(recentFinales() + [Date().timeIntervalSince1970], forKey: finalesKey)
    }

    @MainActor static func afterFinale(_ f: FocusGravityEngine.Finale) -> String {
        let n = recentFinales().count
        if n >= 3 { return pick(third, key: "third") }
        if n == 2 { return pick(second, key: "second") }
        if Double.random(in: 0..<1) < 0.35 {
            switch f {
            case .supernova: return pick(supernova, key: "supernova")
            case .blackHole: return pick(blackHole, key: "blackHole")
            case .vortex: return pick(vortex, key: "vortex")
            }
        }
        return pick(first, key: "first")
    }
}

// MARK: - The layer

struct FocusGravityLayer: View {
    let engine: FocusGravityEngine
    let detector: FocusShakeDetector
    let palette: Palette
    let pageBackground: Color
    let isDark: Bool
    let onShake: @MainActor () -> Void
    let onEvent: @MainActor (FocusGravityEvent) -> Void

    @State private var downPoint: CGPoint?
    @State private var grabbed = false
    @State private var moved: CGFloat = 0

    var body: some View {
        TimelineView(.animation) { timeline in
            gravityFrame(at: timeline.date)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    if downPoint == nil {
                        downPoint = value.location
                        moved = 0
                        grabbed = engine.pointerDown(at: value.location)
                    } else {
                        moved = max(moved, hypot(value.location.x - value.startLocation.x, value.location.y - value.startLocation.y))
                        engine.pointerMoved(to: value.location)
                    }
                }
                .onEnded { _ in
                    engine.pointerUp()
                    if !grabbed && moved < 8 {
                        engine.startReturn(now: Date().timeIntervalSinceReferenceDate)
                    }
                    downPoint = nil
                    grabbed = false
                }
        )
    }

    private func gravityFrame(at date: Date) -> some View {
        let now = date.timeIntervalSinceReferenceDate
        if detector.poll(now: now, loose: true) {
            Task { @MainActor in onShake() }
        }
        let event = engine.tick(now: now, gravity: detector.gravity)
        if event != .none {
            Task { @MainActor in onEvent(event) }
        }
        let items = engine.drawList(now: now, palette: palette, pageBackground: pageBackground, isDark: isDark)
        return Canvas { ctx, _ in
            for item in items {
                switch item {
                case .fill(let path, let color, let opacity):
                    var c = ctx
                    c.opacity = opacity
                    c.fill(path, with: .color(color))
                case .stroke(let path, let color, let width):
                    ctx.stroke(path, with: .color(color), lineWidth: width)
                case .glow(let p, let r, let color, let opacity):
                    var c = ctx
                    c.opacity = opacity
                    let rect = CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)
                    c.fill(
                        Path(ellipseIn: rect),
                        with: .radialGradient(
                            Gradient(colors: [color, color.opacity(0.6), color.opacity(0)]),
                            center: p, startRadius: 0, endRadius: r
                        )
                    )
                case .hole(let p, let r, let spin, let opacity):
                    var c = ctx
                    c.opacity = opacity
                    let glowR = r * 1.9
                    c.fill(
                        Path(ellipseIn: CGRect(x: p.x - glowR, y: p.y - glowR, width: glowR * 2, height: glowR * 2)),
                        with: .radialGradient(
                            Gradient(colors: [Color(red: 1, green: 0.38, blue: 0.53).opacity(0.45), .clear]),
                            center: p, startRadius: r * 0.6, endRadius: glowR
                        )
                    )
                    let ringR = r * 0.82
                    c.stroke(
                        Path(ellipseIn: CGRect(x: p.x - ringR, y: p.y - ringR, width: ringR * 2, height: ringR * 2)),
                        with: .conicGradient(
                            Gradient(colors: [
                                Color(red: 1, green: 0.38, blue: 0.53), Color(red: 0.99, green: 0.6, blue: 0.4), .clear,
                                Color(red: 0.47, green: 0.86, blue: 0.91), .clear, Color(red: 1, green: 0.85, blue: 0.4),
                                Color(red: 1, green: 0.38, blue: 0.53),
                            ]),
                            center: p, angle: .radians(spin)
                        ),
                        lineWidth: r * 0.32
                    )
                    let diskR = r * 0.62
                    c.fill(Path(ellipseIn: CGRect(x: p.x - diskR, y: p.y - diskR, width: diskR * 2, height: diskR * 2)), with: .color(.black))
                }
            }
        }
    }
}
#endif
