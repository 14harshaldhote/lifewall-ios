import SwiftUI

/// Original character: a quiet swordsman drawn as a white outline with a red scarf.
enum RoninPose: String, Codable {
    case stance, train, meditate, walk
}

struct RoninStyle {
    var background: Color
    var outline = Color(red: 0.91, green: 0.89, blue: 0.87)
    var accent = Color(red: 0.886, green: 0.294, blue: 0.290)
    var accentDark = Color(red: 0.639, green: 0.176, blue: 0.176)
    var steel = Color(red: 0.60, green: 0.64, blue: 0.68)
    var lineWidth: CGFloat = 2.2
}

/// Draws the Ronin in a 100×140 unit box. `t` is time in seconds; `speed` scales all motion.
enum RoninArt {
    static let unitSize = CGSize(width: 100, height: 140)

    static func draw(_ g: inout GraphicsContext, size: CGSize, pose: RoninPose,
                     t: Double, speed: Double, animated: Bool, style: RoninStyle) {
        let s = min(size.width / unitSize.width, size.height / unitSize.height)
        g.translateBy(x: (size.width - unitSize.width * s) / 2, y: (size.height - unitSize.height * s) / 2)
        g.scaleBy(x: s, y: s)
        let time = animated ? t * speed : 0
        var p = Painter(g: g, style: style)
        switch pose {
        case .stance: drawStanding(&p, t: time, swing: false, glint: animated)
        case .train: drawStanding(&p, t: time, swing: true, glint: false)
        case .meditate: drawMeditating(&p, t: time)
        case .walk: drawWalking(&p, t: time)
        }
    }

    // MARK: Poses

    private static func drawStanding(_ p: inout Painter, t: Double, swing: Bool, glint: Bool) {
        let dy = -breath(t, period: swing ? 3 : 4) * 0.8
        p.outlined(poly([pt(40, 99), pt(48, 99), pt(42, 132), pt(33, 132)]))
        p.outlined(poly([pt(52, 99), pt(60, 99), pt(67, 132), pt(58, 132)]))
        p.outlined(poly([pt(38, 35 + dy), pt(62, 35 + dy), pt(66, 62), pt(72, 100), pt(28, 100), pt(34, 62)]))
        p.line(pt(35.2, 66), pt(64.8, 66), width: 3.6, color: p.style.accentDark)
        p.outlined(circle(pt(50, 9.5 + dy), 3.2))
        p.outlined(circle(pt(50, 20 + dy), 8.5))
        scarf(&p, t: t, band: CGRect(x: 41, y: 30 + dy, width: 18, height: 5.5),
              base: [pt(42, 31 + dy), pt(42, 36 + dy)],
              tips: [pt(18, 26 + dy), pt(13, 31 + dy), pt(22, 33.5 + dy)], amp: 2.4, rate: 0.9)

        // Sword arm; in training it swings around the shoulder (practice cuts).
        let shoulder = pt(61.5, 38 + dy)
        let angle = swing ? 10 * sin(2 * .pi * t * 0.6) : 0
        func r(_ q: CGPoint) -> CGPoint { rotate(q, around: shoulder, degrees: angle) }
        let grip = r(pt(71, 58)), tip = r(pt(94, 16)), pommel = r(pt(65, 68))
        p.line(grip, tip, width: 2.6, color: p.style.steel)
        p.line(grip, pommel, width: 3.4, color: p.style.accentDark)
        p.line(r(pt(67.9, 56.3)), r(pt(74.1, 59.7)), width: 2.8, color: p.style.accent)
        if glint {
            let f = (t * 0.4).truncatingRemainder(dividingBy: 1)
            if f < 0.5 {
                let k = f / 0.5
                let at = CGPoint(x: grip.x + (tip.x - grip.x) * k, y: grip.y + (tip.y - grip.y) * k)
                p.fill(circle(at, 1.7), color: .white.opacity(0.95))
            }
        }
        p.outlined(poly([pt(59, 37 + dy), pt(64, 38.5 + dy), r(pt(73, 56)), r(pt(68, 59.5))]))
        p.outlined(circle(r(pt(70.5, 58)), 3.3))
    }

    private static func drawMeditating(_ p: inout Painter, t: Double) {
        let dy = -breath(t, period: 5) * 0.9
        p.outlined(poly([pt(20, 93), pt(30, 84), pt(70, 84), pt(80, 93), pt(76, 101), pt(24, 101)]))
        p.outlined(poly([pt(38, 59 + dy), pt(62, 59 + dy), pt(66, 88), pt(34, 88)]))
        p.outlined(circle(pt(50, 33.5 + dy), 3.2))
        p.outlined(circle(pt(50, 44 + dy), 8.5))
        // Scarf flows up and to the right in the wind while the body stays still.
        scarf(&p, t: t, band: CGRect(x: 41, y: 54 + dy, width: 18, height: 5.5),
              base: [pt(58, 55 + dy), pt(58, 59.5 + dy)],
              tips: [pt(80, 60 + dy), pt(86, 66 + dy), pt(76, 64.5 + dy)], amp: 3.6, rate: 0.7)
        p.line(pt(36, 91), pt(92, 91), width: 2.6, color: p.style.steel)
        p.line(pt(36, 87), pt(36, 95), width: 2.6, color: p.style.accent)
        p.line(pt(36, 91), pt(22, 91), width: 3.2, color: p.style.accentDark)
        p.outlined(circle(pt(45, 90), 3))
        p.outlined(circle(pt(56, 90), 3))
    }

    private static func drawWalking(_ p: inout Painter, t: Double) {
        let phase = 2 * .pi * t * 0.9
        let bob = -abs(sin(phase)) * 1.2
        let legSwing = 15 * sin(phase)
        p.line(pt(28, 100 + bob), pt(72, 26 + bob), width: 3.4, color: p.style.accentDark)
        p.line(pt(72, 26 + bob), pt(78, 16 + bob), width: 3, color: p.style.steel)
        let hipBack = pt(44, 96 + bob), hipFront = pt(58, 96 + bob)
        p.outlined(poly([pt(40, 96 + bob), pt(48, 96 + bob), pt(46, 132 + bob), pt(38, 132 + bob)]
            .map { rotate($0, around: hipBack, degrees: legSwing) }))
        p.outlined(poly([pt(54, 96 + bob), pt(62, 96 + bob), pt(62, 132 + bob), pt(54, 132 + bob)]
            .map { rotate($0, around: hipFront, degrees: -legSwing) }))
        p.outlined(poly([pt(40, 35 + bob), pt(63, 35 + bob), pt(68, 62 + bob), pt(74, 98 + bob),
                         pt(30, 98 + bob), pt(36, 62 + bob)]))
        p.line(pt(37.2, 66 + bob), pt(67, 66 + bob), width: 3.6, color: p.style.accentDark)
        p.outlined(circle(pt(53, 9.5 + bob), 3.2))
        p.outlined(circle(pt(52, 20 + bob), 8.5))
        scarf(&p, t: t, band: CGRect(x: 43, y: 30 + bob, width: 18, height: 5.5),
              base: [pt(44, 31 + bob), pt(44, 36 + bob)],
              tips: [pt(20, 34 + bob), pt(15, 40 + bob), pt(26, 38 + bob)], amp: 2.6, rate: 1.6)
        let shoulder = pt(61, 38 + bob)
        let armSwing = -18 * sin(phase)
        p.outlined(poly([pt(60, 40 + bob), pt(65, 42 + bob), pt(77, 66 + bob), pt(72, 68.5 + bob)]
            .map { rotate($0, around: shoulder, degrees: armSwing) }))
        p.outlined(circle(rotate(pt(75, 68 + bob), around: shoulder, degrees: armSwing), 3))
    }

    // MARK: Parts

    /// Red scarf: a band at the neck plus a tail whose tips wave over time.
    private static func scarf(_ p: inout Painter, t: Double, band: CGRect, base: [CGPoint],
                              tips: [CGPoint], amp: Double, rate: Double) {
        p.fill(Path(band), color: p.style.accent)
        var points: [CGPoint] = [base[0]]
        for (i, tip) in tips.enumerated() {
            let w = sin(2 * .pi * t * rate + Double(i) * 1.1) * amp * (i == 2 ? 0.6 : 1)
            points.append(CGPoint(x: tip.x + w * 0.4, y: tip.y + w))
        }
        points.append(base[1])
        p.fill(poly(points), color: p.style.accent)
    }

    private static func breath(_ t: Double, period: Double) -> Double {
        sin(2 * .pi * t / period)
    }

    static func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }

    static func poly(_ points: [CGPoint]) -> Path {
        var path = Path()
        path.addLines(points)
        path.closeSubpath()
        return path
    }

    static func circle(_ c: CGPoint, _ r: Double) -> Path {
        Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
    }

    static func rotate(_ q: CGPoint, around c: CGPoint, degrees: Double) -> CGPoint {
        guard degrees != 0 else { return q }
        let a = degrees * .pi / 180
        let dx = q.x - c.x, dy = q.y - c.y
        return CGPoint(x: c.x + dx * cos(a) - dy * sin(a), y: c.y + dx * sin(a) + dy * cos(a))
    }
}

/// Back-to-front painter: each outlined shape is filled with the background first,
/// so shapes in front hide the lines behind them (clean line art, no boolean ops).
struct Painter {
    var g: GraphicsContext
    let style: RoninStyle

    func outlined(_ path: Path) {
        g.fill(path, with: .color(style.background))
        g.stroke(path, with: .color(style.outline),
                 style: StrokeStyle(lineWidth: style.lineWidth, lineCap: .round, lineJoin: .round))
    }

    func fill(_ path: Path, color: Color) {
        g.fill(path, with: .color(color))
    }

    func line(_ a: CGPoint, _ b: CGPoint, width: CGFloat, color: Color) {
        var path = Path()
        path.move(to: a)
        path.addLine(to: b)
        g.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }
}

/// SwiftUI view. Animated = live (Desk, Ronin screen); not animated = still pose (wallpaper image).
struct RoninFigure: View {
    var pose: RoninPose
    var background: Color
    var speed: Double = 1
    var animated = true

    var body: some View {
        if animated {
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                canvas(t: timeline.date.timeIntervalSinceReferenceDate)
            }
        } else {
            canvas(t: 0)
        }
    }

    private func canvas(t: Double) -> some View {
        Canvas { g, size in
            RoninArt.draw(&g, size: size, pose: pose, t: t, speed: speed,
                          animated: animated, style: RoninStyle(background: background))
        }
        .aspectRatio(RoninArt.unitSize.width / RoninArt.unitSize.height, contentMode: .fit)
        .accessibilityLabel("Ronin, \(pose.rawValue)")
    }
}
