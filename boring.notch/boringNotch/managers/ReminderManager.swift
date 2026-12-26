//
//  ReminderManager.swift
//  boringNotch
//
//  Schedules break reminders and the idle billboard.
//

import AppKit
import Defaults

@MainActor
final class ReminderManager {
    static let shared = ReminderManager()

    private let coordinator = BoringViewCoordinator.shared
    private var lastWater = Date()
    private var lastStand = Date()
    private var isLocked = false
    private var timer: Timer?
    private var billboardTask: Task<Void, Never>?
    private var observers: [Any] = []
    private var hadithQueue: [BillboardMessage] = []
    private var messageQueue: [String] = []
    private var showHadithNext = false

    private init() {}

    func start() {
        guard timer == nil else { return }
        lastWater = Date()
        lastStand = Date()

        let center = DistributedNotificationCenter.default()
        observers.append(center.addObserver(forName: .init("com.apple.screenIsLocked"), object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.isLocked = true }
        })
        observers.append(center.addObserver(forName: .init("com.apple.screenIsUnlocked"), object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                self?.isLocked = false
                // Coming back from a locked Mac means you've been away from the desk
                self?.lastStand = Date()
            }
        })

        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        billboardTask = Task { [weak self] in await self?.runBillboard() }
    }

    private func tick() {
        let now = Date()
        // Measuring from "now" while disabled avoids an instant reminder when it's switched back on
        if !Defaults[.standReminder] { lastStand = now }
        if !Defaults[.waterReminder] { lastWater = now }
        guard !isLocked else { return }

        if Defaults[.prayerReminder], announcePrayerIfNeeded(now: now) { return }

        // present() refuses while the notch is busy, so a due reminder simply waits for the next tick
        if isDue(lastStand, minutes: Defaults[.standReminderMinutes]) {
            if coordinator.present(.reminder(.stand)) { lastStand = now }
        } else if isDue(lastWater, minutes: Defaults[.waterReminderMinutes]) {
            if coordinator.present(.reminder(.water)) { lastWater = now }
        }
    }

    private func isDue(_ last: Date, minutes: Int) -> Bool {
        Date().timeIntervalSince(last) >= Double(max(1, minutes)) * 60
    }

    // MARK: - Prayer

    static var prayerCalculator: PrayerCalculator {
        PrayerCalculator(
            city: PrayerCity.named(Defaults[.prayerCity]),
            method: PrayerMethod(rawValue: Defaults[.prayerMethod]) ?? .karachi,
            hanafiAsr: Defaults[.prayerHanafiAsr]
        )
    }

    static func notice(for prayer: Prayer, at time: Date) -> PrayerNotice {
        let city = prayerCalculator.city
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.timeZone = city.timeZone
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = city.timeZone
        let isJumuah = prayer == .dhuhr && calendar.component(.weekday, from: time) == 6
        return PrayerNotice(name: isJumuah ? "Jumu'ah" : prayer.rawValue, time: formatter.string(from: time), city: city.name)
    }

    static var nextPrayer: PrayerNotice? {
        prayerCalculator.next(after: Date()).map { notice(for: $0.prayer, at: $0.time) }
    }

    /// Allows some lateness, for when the notch is busy or the Mac was locked as the time came in.
    private func announcePrayerIfNeeded(now: Date) -> Bool {
        let calculator = Self.prayerCalculator
        guard let current = calculator.times(on: now).last(where: { $0.time <= now }),
              now.timeIntervalSince(current.time) < 20 * 60 else { return false }
        let id = "\(calculator.city.name)-\(current.prayer.rawValue)-\(Int(current.time.timeIntervalSince1970 / 86400))"
        guard Defaults[.lastPrayerAnnounced] != id,
              coordinator.present(.prayer(Self.notice(for: current.prayer, at: current.time))) else { return false }
        Defaults[.lastPrayerAnnounced] = id
        return true
    }

    // MARK: - Billboard

    /// Alternates hadith with the other messages, each in a random order without repeats.
    private func nextMessage() -> BillboardMessage {
        showHadithNext.toggle()
        if showHadithNext, Defaults[.hadithOnBillboard] {
            if hadithQueue.isEmpty { hadithQueue = Billboard.hadith.shuffled() }
            return hadithQueue.removeLast()
        }
        if messageQueue.isEmpty { messageQueue = Billboard.messages.shuffled() }
        return BillboardMessage(text: messageQueue.removeLast())
    }

    private func runBillboard() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(Billboard.rest))
            guard Defaults[.motivationalBillboard], !isLocked, coordinator.takeover == nil, !coordinator.isNotchOpen,
                  !MusicManager.shared.isPlaying, MusicManager.shared.isPlayerIdle else { continue }
            let message = nextMessage()
            coordinator.setBillboard(message)
            try? await Task.sleep(for: .seconds(message.crossing))
            coordinator.setBillboard(nil)
        }
    }
}
