//
//  BillboardView.swift
//  boringNotch
//
//  A motivational message that glides through the idle notch from left to right.
//

import AppKit
import SwiftUI

struct BillboardMessage: Equatable {
    let text: String
    /// Set for hadith, which are given as a short meaning rather than a word-for-word translation.
    var hadithReference: String?

    var line: String {
        guard let hadithReference else { return text }
        return "Hadith: \(text) (\(hadithReference))"
    }

    /// Wide enough for the whole line to be on screen as it drifts through the middle.
    var width: CGFloat {
        let base = NSFont.systemFont(ofSize: 13, weight: .bold)
        let font = base.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 13) } ?? base
        let textWidth = (line as NSString).size(withAttributes: [.font: font]).width
        return min(620, max(340, textWidth * 1.19 + 24))
    }

    /// Time to cross the notch. Longer lines get longer to be read.
    var crossing: Double { hadithReference == nil ? 9 : 14 }
}

enum Billboard {
    static let height: CGFloat = 26
    /// The quiet gap between messages.
    static let rest: Double = 20

    static let hadith: [BillboardMessage] = [
        .init(text: "Allah loves steady deeds most, even small ones.", hadithReference: "Bukhari 6464"),
        .init(text: "Health and free time are gifts many people waste.", hadithReference: "Bukhari 6412"),
        .init(text: "Go after what benefits you, ask Allah's help, don't give up.", hadithReference: "Muslim 2664"),
        .init(text: "No food is better than what your own work earns.", hadithReference: "Bukhari 2072"),
        .init(text: "Nobody receives a better gift than patience.", hadithReference: "Bukhari 1469"),
        .init(text: "Allah is gentle and loves gentleness in everything.", hadithReference: "Bukhari 6927"),
        .init(text: "Seek knowledge, and Allah eases your way to Paradise.", hadithReference: "Muslim 2699"),
        .init(text: "Real strength is self-control when angry.", hadithReference: "Bukhari 6114"),
        .init(text: "Every good deed counts as charity.", hadithReference: "Bukhari 6021"),
        .init(text: "Make things easy for people, and bring good news.", hadithReference: "Bukhari 69"),
    ]

    static let messages = [
        "Start small. Momentum does the rest.",
        "One task. Full focus. Go.",
        "Future you is already grateful.",
        "Progress today beats perfect someday.",
        "You've solved harder things than this.",
        "Ten good minutes can turn a day around.",
        "Finish the next small piece.",
        "Quiet work, loud results.",
        "Keep going. It's taking shape.",
        "Messy first draft? Still a win.",
        "Your effort is adding up.",
        "Breathe in. Lock in. Build.",
        "Stuck is just the middle part.",
        "Make it work, then make it shine.",
        "Show up again. That's the trick.",
        "Close one tab. Open one idea.",
    ]
}

struct BillboardView: View {
    let message: BillboardMessage

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let p = reduceMotion ? 0.5 : min(1, max(0, context.date.timeIntervalSince(start) / message.crossing))
            Text(verbatim: message.line)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Color(red: 1.00, green: 0.78, blue: 0.40),
                            Color(red: 1.00, green: 0.55, blue: 0.55),
                            Color(red: 0.62, green: 0.75, blue: 1.00),
                        ],
                        startPoint: .leading, endPoint: .trailing
                    )
                )
                .fixedSize()
                .offset(x: Self.offset(at: p, width: message.width))
        }
        .frame(width: message.width, height: Billboard.height)
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0), .init(color: .black, location: 0.08),
                    .init(color: .black, location: 0.92), .init(color: .clear, location: 1),
                ],
                startPoint: .leading, endPoint: .trailing
            )
        )
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: message.line))
    }

    /// Fast in from the left, a slow drift through the middle so it can be read, then fast out to the right.
    static func offset(at progress: Double, width: CGFloat) -> CGFloat {
        let u = 2 * progress - 1
        return CGFloat(0.06 * u + 0.94 * pow(u, 5)) * width
    }
}
