//
//  PrayerReminderView.swift
//  boringNotch
//
//  A calm text reminder, under a crescent moon, that a prayer time has begun.
//

import SwiftUI

/// What the reminder shows. `time` is already formatted in the chosen city's time zone.
struct PrayerNotice: Equatable {
    let name: String
    let time: String
    let city: String
}

struct PrayerReminderView: View {
    static let duration: Double = 15

    let notice: PrayerNotice

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    private let gold = Color(red: 1.0, green: 0.84, blue: 0.50)

    var body: some View {
        HStack(spacing: 18) {
            TimelineView(.animation(paused: reduceMotion)) { context in
                sky(at: context.date.timeIntervalSinceReferenceDate)
            }
            .frame(width: 96, height: 104)

            VStack(alignment: .leading, spacing: 4) {
                Text("Time for \(notice.name)")
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(gold)
                Text("Began at \(notice.time) in \(notice.city)")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.65))
                Text("Pause your work and offer your prayer.")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .frame(maxHeight: .infinity)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared || reduceMotion ? 0 : 10)
        .onAppear {
            withAnimation(.easeOut(duration: 0.9).delay(0.3)) { appeared = true }
        }
        .accessibilityElement(children: .combine)
    }

    private func sky(at t: Double) -> some View {
        Canvas { ctx, size in
            let center = CGPoint(x: size.width * 0.46, y: size.height * 0.5 + sin(t * 0.9) * 2)
            let r: CGFloat = 32
            let disc = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
            let bite = Path(ellipseIn: CGRect(x: center.x - r * 0.42, y: center.y - r * 1.02, width: r * 1.66, height: r * 1.66))
            let crescent = disc.subtracting(bite)

            var glow = ctx
            glow.addFilter(.blur(radius: 10))
            glow.fill(crescent, with: .color(gold.opacity(0.55 + 0.2 * sin(t * 1.6))))
            ctx.fill(crescent, with: .linearGradient(
                Gradient(colors: [Color(red: 1, green: 0.94, blue: 0.74), gold]),
                startPoint: CGPoint(x: center.x - r, y: center.y - r), endPoint: CGPoint(x: center.x + r, y: center.y + r)
            ))

            let stars: [(x: CGFloat, y: CGFloat, size: CGFloat)] = [(0.62, 0.40, 6), (0.88, 0.22, 3.5), (0.90, 0.66, 3), (0.12, 0.12, 3)]
            for (i, star) in stars.enumerated() {
                let shine = 0.65 + 0.35 * sin(t * 2 + Double(i) * 1.7)
                ctx.fill(fourPointStar(CGPoint(x: star.x * size.width, y: star.y * size.height), radius: star.size * shine), with: .color(.white.opacity(shine)))
            }
        }
    }

    private func fourPointStar(_ c: CGPoint, radius: CGFloat) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y - radius))
        for (x, y) in [(1.0, 0.0), (0.0, 1.0), (-1.0, 0.0), (0.0, -1.0)] {
            p.addQuadCurve(to: CGPoint(x: c.x + x * radius, y: c.y + y * radius), control: c)
        }
        return p
    }
}
