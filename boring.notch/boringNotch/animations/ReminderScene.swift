//
//  ReminderScene.swift
//  boringNotch
//
//  Little characters who walk into the notch with a break reminder.
//

import SwiftUI

enum BreakReminder: Equatable {
    case water
    case stand

    var title: LocalizedStringKey { self == .water ? "Water break!" : "Up you get!" }
    var message: LocalizedStringKey {
        self == .water ? "I brought you a glass. Take a few sips." : "You've sat for a while. Stand and stretch!"
    }
}

/// One frame of the reminder at `time` seconds, so it can be driven by a timeline or rendered as a still.
struct ReminderScene: View {
    static let duration: Double = 10
    private static let walkIn: Double = 2.4
    private static let walkOut: Double = 1.6

    let reminder: BreakReminder
    var time: Double

    var body: some View {
        GeometryReader { geo in
            let bubble = bubbleScale
            ZStack {
                Canvas { ctx, size in draw(in: &ctx, size: size) }
                VStack(alignment: .leading, spacing: 3) {
                    Text(reminder.title).font(.system(size: 17, weight: .heavy, design: .rounded))
                    Text(reminder.message).font(.system(size: 12, weight: .medium, design: .rounded))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(.black)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(width: 180, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 16).fill(reminder == .water ? Color(red: 0.70, green: 0.92, blue: 1) : Color(red: 1, green: 0.86, blue: 0.45)))
                .scaleEffect(bubble, anchor: reminder == .water ? .leading : .trailing)
                .opacity(bubble > 0.01 ? 1 : 0)
                .position(x: reminder == .water ? geo.size.width - 106 : 106, y: geo.size.height * 0.40)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(reminder.title) + Text(verbatim: " ") + Text(reminder.message))
    }

    private var bubbleScale: Double {
        let shown = time - Self.walkIn
        let leaving = time - (Self.duration - Self.walkOut)
        if leaving > 0 { return max(0, 1 - leaving * 5) }
        guard shown > 0 else { return 0 }
        return 1 - exp(-9 * shown) * cos(13 * shown)
    }

    // MARK: - Drawing

    private func draw(in ctx: inout GraphicsContext, size: CGSize) {
        let ground = size.height - 6
        let fromLeft = reminder == .water
        let stop: CGFloat = fromLeft ? 88 : size.width - 78
        let offstage: CGFloat = fromLeft ? -60 : size.width + 60

        let x: CGFloat
        var walking = 1.0
        var facing: CGFloat = fromLeft ? 1 : -1
        let leaveAt = Self.duration - Self.walkOut
        if time < Self.walkIn {
            let p = max(0, time / Self.walkIn)
            x = offstage + (stop - offstage) * p
            walking = min(1, (1 - p) * 6)
        } else if time > leaveAt {
            let p = min(1, (time - leaveAt) / Self.walkOut)
            x = stop + (offstage - stop) * p * p
            facing = -facing
            walking = min(1, p * 5)
        } else {
            x = stop
            walking = 0
        }

        ctx.fill(Path(ellipseIn: CGRect(x: x - 26, y: ground - 3, width: 52, height: 6)), with: .color(.white.opacity(0.14)))
        ctx.translateBy(x: x, y: ground)
        ctx.scaleBy(x: facing, y: 1)
        let step = time * 11
        // How far into the "talking to you" pose the character is
        let pose = max(0, min(1, (time - Self.walkIn) * 3)) * (time > leaveAt ? 0 : 1)
        if reminder == .water {
            drawWaterFriend(&ctx, step: step, walking: walking, pose: pose)
        } else {
            drawBigFriend(&ctx, step: step, walking: walking, pose: pose)
        }
    }

    private func limb(_ ctx: GraphicsContext, _ a: CGPoint, _ mid: CGPoint, _ b: CGPoint, _ color: Color, _ width: CGFloat) {
        var p = Path()
        p.move(to: a)
        p.addQuadCurve(to: b, control: mid)
        ctx.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }

    private func dot(_ ctx: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ color: Color) {
        ctx.fill(Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2)), with: .color(color))
    }

    private func smile(_ ctx: GraphicsContext, x: CGFloat, y: CGFloat, width: CGFloat, open: Double) {
        var p = Path()
        p.move(to: CGPoint(x: x - width, y: y))
        p.addQuadCurve(to: CGPoint(x: x + width, y: y), control: CGPoint(x: x, y: y + 5 + 5 * open))
        p.closeSubpath()
        ctx.fill(p, with: .color(Color(red: 0.45, green: 0.12, blue: 0.14)))
    }

    /// Slim friend with a top-knot who holds out a glass of water.
    private func drawWaterFriend(_ ctx: inout GraphicsContext, step: Double, walking: Double, pose: Double) {
        let skin = Color(red: 0.78, green: 0.53, blue: 0.38)
        let hair = Color(red: 0.24, green: 0.14, blue: 0.30)
        let top = Color(red: 0.16, green: 0.72, blue: 0.66)
        let trousers = Color(red: 0.36, green: 0.42, blue: 0.80)
        let swing = sin(step) * 13 * walking
        let bob = -abs(cos(step)) * 3 * walking - sin(time * 3) * 0.8 * pose
        let blink = time.truncatingRemainder(dividingBy: 2.7) < 0.12

        for s in [-swing, swing] {
            limb(ctx, CGPoint(x: 0, y: -40 + bob), CGPoint(x: s * 0.7 + 3, y: -20), CGPoint(x: s, y: -4), trousers, 9)
            dot(ctx, s + 3, -3, 7, 3.5, .white)
        }
        ctx.translateBy(x: 0, y: bob)
        limb(ctx, CGPoint(x: -6, y: -68), CGPoint(x: -15 - swing * 0.3, y: -56), CGPoint(x: -11 - swing * 0.6, y: -44), skin, 6)
        ctx.fill(Path(roundedRect: CGRect(x: -12, y: -75, width: 24, height: 38), cornerRadius: 10), with: .color(top))
        // Head
        dot(ctx, -5, -111, 7, 7, hair)
        dot(ctx, -2, -92, 16, 16, hair)
        dot(ctx, 2, -89, 13.5, 13.5, skin)
        dot(ctx, 4, -90, 1.8, blink ? 0.5 : 2.4, .black)
        dot(ctx, 11, -90, 1.8, blink ? 0.5 : 2.4, .black)
        dot(ctx, 1, -84, 2.6, 1.8, Color(red: 0.95, green: 0.45, blue: 0.42).opacity(0.6))
        smile(ctx, x: 8, y: -84, width: 3.5, open: pose * abs(sin(time * 5)))
        // Arm and glass, reaching out as the pose settles
        let hand = CGPoint(x: 21 + 11 * pose, y: -57 - 6 * pose)
        limb(ctx, CGPoint(x: 5, y: -67), CGPoint(x: 13, y: -51), hand, skin, 6)
        drawGlass(ctx, at: CGPoint(x: hand.x + 5, y: hand.y), slosh: sin(step * 0.9) * (walking * 2.5 + 0.7), sparkle: pose)
    }

    private func drawGlass(_ ctx: GraphicsContext, at c: CGPoint, slosh: Double, sparkle: Double) {
        func tumbler(topLeft: CGFloat, topRight: CGFloat) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: c.x - 8, y: c.y + topLeft))
            p.addLine(to: CGPoint(x: c.x + 8, y: c.y + topRight))
            p.addLine(to: CGPoint(x: c.x + 6, y: c.y + 10))
            p.addLine(to: CGPoint(x: c.x - 6, y: c.y + 10))
            p.closeSubpath()
            return p
        }
        ctx.fill(tumbler(topLeft: -14, topRight: -14), with: .color(.white.opacity(0.25)))
        ctx.fill(tumbler(topLeft: -7 + slosh, topRight: -7 - slosh), with: .color(Color(red: 0.25, green: 0.70, blue: 1)))
        ctx.stroke(tumbler(topLeft: -14, topRight: -14), with: .color(.white), lineWidth: 1.5)
        for i in 0..<3 {
            let glow = max(0, sin(time * 4 + Double(i) * 2.1)) * sparkle
            let p = [CGPoint(x: -13, y: -20), CGPoint(x: 1, y: -25), CGPoint(x: 14, y: -19)][i]
            dot(ctx, c.x + p.x, c.y + p.y, 2 * glow, 2 * glow, Color(red: 0.6, green: 0.9, blue: 1))
        }
    }

    /// Cheerful round-bellied friend who bounces and waves both arms up.
    private func drawBigFriend(_ ctx: inout GraphicsContext, step: Double, walking: Double, pose: Double) {
        let skin = Color(red: 0.96, green: 0.74, blue: 0.58)
        let shirt = Color(red: 0.95, green: 0.36, blue: 0.30)
        let shorts = Color(red: 0.24, green: 0.30, blue: 0.52)
        let hair = Color(red: 0.42, green: 0.24, blue: 0.12)
        let swing = sin(step) * 9 * walking
        let beat = abs(sin(time * 5))
        let jump = -beat * 9 * pose
        // The belly lags the bounce slightly, which gives it weight
        let jiggle = sin(time * 10 - 0.9) * 2.4 * pose + sin(step * 2) * 1.8 * walking

        for (hip, s) in [(-10.0, -swing), (10.0, swing)] {
            limb(ctx, CGPoint(x: hip, y: -26 + jump), CGPoint(x: hip + s * 0.5, y: -14 + jump), CGPoint(x: hip + s, y: -5 + jump), skin, 10)
            dot(ctx, hip + s + 3, -4 + jump, 9, 4, .white)
        }
        ctx.translateBy(x: 0, y: jump - abs(cos(step)) * 2 * walking)
        ctx.rotate(by: .degrees(sin(step) * 4 * walking))

        // Back arm, body, belly peeking out under the shirt, front arm
        let lift = pose * (0.75 + 0.25 * beat)
        let handY = -48 - 60 * lift
        limb(ctx, CGPoint(x: -22, y: -66), CGPoint(x: -40, y: -60 - 14 * lift), CGPoint(x: -36 - 4 * lift, y: handY), skin, 9)
        ctx.fill(Path(roundedRect: CGRect(x: -25, y: -34, width: 50, height: 18), cornerRadius: 9), with: .color(shorts))
        dot(ctx, 4, -44 + jiggle, 33 + jiggle * 0.5, 23, skin)
        dot(ctx, 3, -54 + jiggle * 0.6, 33, 23, shirt)
        ctx.fill(Path(roundedRect: CGRect(x: -23, y: -80, width: 44, height: 30), cornerRadius: 14), with: .color(shirt))
        dot(ctx, 14, -27.5 + jiggle, 1.6, 1.6, Color(red: 0.72, green: 0.44, blue: 0.32))
        limb(ctx, CGPoint(x: 19, y: -68), CGPoint(x: 41, y: -62 - 14 * lift), CGPoint(x: 37 + 4 * lift, y: handY), skin, 9)

        // Head with headband and moustache
        dot(ctx, 1, -94, 17, 17, hair)
        dot(ctx, 3, -91, 15.5, 15.5, skin)
        ctx.fill(Path(roundedRect: CGRect(x: -15, y: -104, width: 33, height: 6), cornerRadius: 3), with: .color(Color(red: 0.35, green: 0.85, blue: 0.55)))
        dot(ctx, 4, -93, 1.9, 2.5, .black)
        dot(ctx, 13, -93, 1.9, 2.5, .black)
        smile(ctx, x: 8, y: -83, width: 5, open: pose * beat)
        dot(ctx, 4, -85, 5, 2.5, hair)
        dot(ctx, 12, -85, 5, 2.5, hair)
    }
}

/// Plays a reminder from the moment it appears.
struct ReminderAnimation: View {
    let reminder: BreakReminder

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    var body: some View {
        if reduceMotion {
            ReminderScene(reminder: reminder, time: 5)
        } else {
            TimelineView(.animation) { context in
                ReminderScene(reminder: reminder, time: max(0, context.date.timeIntervalSince(start)))
            }
        }
    }
}

#Preview {
    ReminderAnimation(reminder: .water)
        .frame(width: 372, height: 140)
        .background(.black)
}
