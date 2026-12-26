//
//  AnimatedFace.swift
//
// Created by Harsh Vardhan  Goswami  on  04/08/24.
//

import SwiftUI

/// A pair of glaring eyes, one red and one blue, that blink every few seconds.
struct MinimalFaceFeatures: View {
    @State private var isBlinking = false
    var height: CGFloat = 20
    var width: CGFloat = 30

    var body: some View {
        GlaringEyes()
            .aspectRatio(GlaringEyes.artSize.width / GlaringEyes.artSize.height, contentMode: .fit)
            .scaleEffect(y: isBlinking ? 0.08 : 1)
            .frame(width: width, height: height)
            .task {
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(3))
                    withAnimation(.easeIn(duration: 0.08)) { isBlinking = true }
                    try? await Task.sleep(for: .milliseconds(110))
                    withAnimation(.easeOut(duration: 0.14)) { isBlinking = false }
                }
            }
            .accessibilityHidden(true)
    }
}

/// Drawn in `artSize` coordinates and scaled to fit, so it stays sharp at any size.
private struct GlaringEyes: View {
    static let artSize = CGSize(width: 134, height: 56)

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / Self.artSize.width, y: size.height / Self.artSize.height)
            drawRedEye(in: context)
            drawBlueEye(in: context)
        }
    }

    private func drawRedEye(in base: GraphicsContext) {
        var eye = Path()
        eye.move(to: CGPoint(x: 3, y: 1))
        eye.addLine(to: CGPoint(x: 57, y: 37))
        eye.addCurve(
            to: CGPoint(x: 3, y: 1),
            control1: CGPoint(x: 38, y: 61), control2: CGPoint(x: -7, y: 54))

        var context = base
        context.clip(to: eye)
        fill(context, with: .linearGradient(
            Gradient(colors: [rgb(0xF2141E), rgb(0xB31024), rgb(0x5A1440)]),
            startPoint: CGPoint(x: 24, y: 12), endPoint: CGPoint(x: 22, y: 52)))
        // Shadow towards the outer corner
        fill(context, with: .linearGradient(
            Gradient(colors: [.black.opacity(0.6), .clear]),
            startPoint: CGPoint(x: 0, y: 24), endPoint: CGPoint(x: 15, y: 20)))

        drawIris(
            in: context, center: CGPoint(x: 35, y: 22), radius: 14,
            rim: rgb(0x5E0612),
            shading: .linearGradient(
                Gradient(colors: [rgb(0xFF4F86), rgb(0xFF1A1F), rgb(0xFF3A1C)]),
                startPoint: CGPoint(x: 25, y: 14), endPoint: CGPoint(x: 42, y: 32)))

        // Glint
        let glint = CGPoint(x: 14, y: 36)
        context.fill(circle(glint, 7), with: .radialGradient(
            Gradient(colors: [rgb(0x9DB8FF).opacity(0.9), rgb(0x5A6CFF).opacity(0)]),
            center: glint, startRadius: 0, endRadius: 7))
        context.fill(circle(glint, 1.6), with: .color(.white))
    }

    private func drawBlueEye(in base: GraphicsContext) {
        var eye = Path()
        eye.move(to: CGPoint(x: 67, y: 38))
        eye.addLine(to: CGPoint(x: 130, y: 10))
        eye.addCurve(
            to: CGPoint(x: 97, y: 54),
            control1: CGPoint(x: 136, y: 28), control2: CGPoint(x: 122, y: 53))
        eye.addCurve(
            to: CGPoint(x: 67, y: 38),
            control1: CGPoint(x: 83, y: 55), control2: CGPoint(x: 72, y: 48))

        var context = base
        context.clip(to: eye)
        fill(context, with: .linearGradient(
            Gradient(colors: [rgb(0xB0709E), rgb(0x7F78D8), rgb(0x2A7DF0), rgb(0x1238A8)]),
            startPoint: CGPoint(x: 70, y: 40), endPoint: CGPoint(x: 132, y: 22)))
        let glow = CGPoint(x: 111, y: 38)
        context.fill(circle(glow, 20), with: .radialGradient(
            Gradient(colors: [rgb(0x00E1FF), rgb(0x00C4FF).opacity(0.85), rgb(0x00A0FF).opacity(0)]),
            center: glow, startRadius: 0, endRadius: 20))

        let iris = CGPoint(x: 94, y: 25)

        // Light streaks radiating from the iris
        var streaks = Path()
        for (index, degrees) in stride(from: 0.0, through: 88, by: 11).enumerated() {
            let angle = degrees * .pi / 180
            let inner = index.isMultiple(of: 2) ? 24.0 : 21.0
            let outer = inner + (index.isMultiple(of: 2) ? 5 : 7)
            streaks.move(to: CGPoint(x: iris.x + cos(angle) * inner, y: iris.y + sin(angle) * inner))
            streaks.addLine(to: CGPoint(x: iris.x + cos(angle) * outer, y: iris.y + sin(angle) * outer))
        }
        context.stroke(
            streaks, with: .color(rgb(0xC8F6FF).opacity(0.75)),
            style: StrokeStyle(lineWidth: 0.8, lineCap: .round))

        drawIris(
            in: context, center: iris, radius: 14.5,
            rim: rgb(0x2A0C9C),
            shading: .linearGradient(
                Gradient(colors: [rgb(0xE0147A), rgb(0x6A14F5), rgb(0xD414D0)]),
                startPoint: CGPoint(x: 81, y: 28), endPoint: CGPoint(x: 107, y: 20)))
    }

    private func drawIris(
        in context: GraphicsContext, center: CGPoint, radius: CGFloat,
        rim: Color, shading: GraphicsContext.Shading
    ) {
        context.fill(circle(center, radius), with: .color(rim))
        context.fill(circle(center, radius - 1.2), with: shading)
        // Pupil with a soft edge
        let pupil = radius * 0.62
        context.fill(circle(center, pupil), with: .radialGradient(
            Gradient(stops: [
                .init(color: .black, location: 0.75),
                .init(color: .black.opacity(0), location: 1),
            ]),
            center: center, startRadius: 0, endRadius: pupil))
    }

    private func fill(_ context: GraphicsContext, with shading: GraphicsContext.Shading) {
        context.fill(Path(CGRect(origin: .zero, size: Self.artSize)), with: shading)
    }

    private func circle(_ center: CGPoint, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(
            x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    private func rgb(_ hex: UInt32) -> Color {
        Color(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255)
    }
}

struct MinimalFaceFeatures_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            Color.black
            MinimalFaceFeatures()
        }
        .previewLayout(.fixed(width: 60, height: 60)) // Adjusted preview size for better visibility
    }
}
