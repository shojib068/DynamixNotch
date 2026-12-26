//
//  HelloAnimation.swift
//  boringNotch
//
//  A handwritten "hello" that writes itself inside the notch.
//

import SwiftUI

/// Single-stroke cursive "hello", drawn as one continuous centreline so it can be trimmed like a pen stroke.
struct HelloShape: Shape {
    static let designSize = CGSize(width: 256, height: 112)

    func path(in rect: CGRect) -> Path {
        var p = Path()
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

        p.move(to: pt(6, 94))
        // h
        p.addCurve(to: pt(52, 24), control1: pt(28, 84), control2: pt(50, 50))
        p.addCurve(to: pt(35, 27), control1: pt(53, 4), control2: pt(38, 5))
        p.addCurve(to: pt(26, 100), control1: pt(32, 50), control2: pt(29, 78))
        p.addCurve(to: pt(53, 57), control1: pt(29, 78), control2: pt(39, 57))
        p.addCurve(to: pt(61, 82), control1: pt(66, 57), control2: pt(63, 70))
        p.addCurve(to: pt(75, 99), control1: pt(59, 94), control2: pt(64, 101))
        // e
        p.addCurve(to: pt(110, 68), control1: pt(92, 96), control2: pt(110, 82))
        p.addCurve(to: pt(88, 74), control1: pt(110, 53), control2: pt(92, 54))
        p.addCurve(to: pt(107, 99), control1: pt(85, 90), control2: pt(92, 101))
        // l
        p.addCurve(to: pt(147, 24), control1: pt(128, 96), control2: pt(146, 52))
        p.addCurve(to: pt(130, 27), control1: pt(148, 4), control2: pt(133, 5))
        p.addCurve(to: pt(139, 99), control1: pt(125, 62), control2: pt(121, 100))
        // l
        p.addCurve(to: pt(179, 24), control1: pt(160, 97), control2: pt(178, 52))
        p.addCurve(to: pt(162, 27), control1: pt(180, 4), control2: pt(165, 5))
        p.addCurve(to: pt(170, 99), control1: pt(157, 62), control2: pt(153, 100))
        // o, finishing with a small flourish
        p.addCurve(to: pt(210, 57), control1: pt(188, 98), control2: pt(188, 57))
        p.addCurve(to: pt(209, 99), control1: pt(234, 57), control2: pt(232, 99))
        p.addCurve(to: pt(212, 66), control1: pt(190, 99), control2: pt(191, 68))
        p.addCurve(to: pt(250, 56), control1: pt(227, 65), control2: pt(240, 66))

        let scale = min(rect.width / Self.designSize.width, rect.height / Self.designSize.height)
        return p.applying(
            CGAffineTransform(
                translationX: rect.midX - Self.designSize.width * scale / 2,
                y: rect.midY - Self.designSize.height * scale / 2
            ).scaledBy(x: scale, y: scale)
        )
    }
}

/// The lettering at a given point in the writing, from 0 (blank) to 1 (finished).
struct HelloLettering: View, Animatable {
    var progress: Double
    var lineWidth: CGFloat = 6

    // Evaluate the body on every frame, so the opacity below switches on at once instead of fading with the writing.
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    private let ink = LinearGradient(
        colors: [
            Color(red: 1.00, green: 0.72, blue: 0.36),
            Color(red: 1.00, green: 0.47, blue: 0.48),
            Color(red: 0.72, green: 0.52, blue: 1.00),
            Color(red: 0.36, green: 0.80, blue: 0.95),
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    var body: some View {
        let stroke = StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
        let written = HelloShape().trim(from: 0, to: progress)

        ZStack {
            written.stroke(ink, style: stroke).blur(radius: 9).opacity(0.55)
            written.stroke(ink, style: stroke)
        }
        // A round cap on an empty trim can still leave a dot, so hide it until writing starts.
        .opacity(progress > 0.001 ? 1 : 0)
    }
}

struct HelloAnimation: View {
    static let writingDuration: Double = 2.6
    /// Total time on screen: a short beat for the notch to open, the writing, then a hold.
    static let totalDuration: Double = 0.35 + writingDuration + 1.0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: Double = 0

    var body: some View {
        HelloLettering(progress: progress)
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: "Hello"))
            .onAppear {
                if reduceMotion {
                    progress = 1
                } else {
                    withAnimation(.easeInOut(duration: Self.writingDuration).delay(0.35)) {
                        progress = 1
                    }
                }
            }
    }
}

#Preview {
    HelloAnimation()
        .frame(width: 280, height: 100)
        .padding()
        .background(.black)
}
