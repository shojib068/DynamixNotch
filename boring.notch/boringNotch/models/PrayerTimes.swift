//
//  PrayerTimes.swift
//  boringNotch
//
//  Works out daily prayer times on-device from the sun's position. No network or location access needed.
//

import Foundation

enum Prayer: String, CaseIterable {
    case fajr = "Fajr"
    case dhuhr = "Dhuhr"
    case asr = "Asr"
    case maghrib = "Maghrib"
    case isha = "Isha"
}

struct PrayerCity: Identifiable, Hashable {
    let name: String
    let latitude: Double
    let longitude: Double
    let timeZoneID: String

    var id: String { name }
    var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .current }

    static let all: [PrayerCity] = [
        .init(name: "Dhaka", latitude: 23.8103, longitude: 90.4125, timeZoneID: "Asia/Dhaka"),
        .init(name: "Chattogram", latitude: 22.3569, longitude: 91.7832, timeZoneID: "Asia/Dhaka"),
        .init(name: "Sylhet", latitude: 24.8949, longitude: 91.8687, timeZoneID: "Asia/Dhaka"),
        .init(name: "Rajshahi", latitude: 24.3745, longitude: 88.6042, timeZoneID: "Asia/Dhaka"),
        .init(name: "Khulna", latitude: 22.8456, longitude: 89.5403, timeZoneID: "Asia/Dhaka"),
        .init(name: "Barishal", latitude: 22.7010, longitude: 90.3535, timeZoneID: "Asia/Dhaka"),
        .init(name: "Rangpur", latitude: 25.7439, longitude: 89.2752, timeZoneID: "Asia/Dhaka"),
        .init(name: "Mymensingh", latitude: 24.7471, longitude: 90.4203, timeZoneID: "Asia/Dhaka"),
        .init(name: "Makkah", latitude: 21.4225, longitude: 39.8262, timeZoneID: "Asia/Riyadh"),
        .init(name: "Madinah", latitude: 24.4672, longitude: 39.6112, timeZoneID: "Asia/Riyadh"),
        .init(name: "Dubai", latitude: 25.2048, longitude: 55.2708, timeZoneID: "Asia/Dubai"),
        .init(name: "Karachi", latitude: 24.8607, longitude: 67.0011, timeZoneID: "Asia/Karachi"),
        .init(name: "Delhi", latitude: 28.6139, longitude: 77.2090, timeZoneID: "Asia/Kolkata"),
        .init(name: "Kuala Lumpur", latitude: 3.1390, longitude: 101.6869, timeZoneID: "Asia/Kuala_Lumpur"),
        .init(name: "Istanbul", latitude: 41.0082, longitude: 28.9784, timeZoneID: "Europe/Istanbul"),
        .init(name: "Cairo", latitude: 30.0444, longitude: 31.2357, timeZoneID: "Africa/Cairo"),
        .init(name: "London", latitude: 51.5074, longitude: -0.1278, timeZoneID: "Europe/London"),
        .init(name: "New York", latitude: 40.7128, longitude: -74.0060, timeZoneID: "America/New_York"),
        .init(name: "Toronto", latitude: 43.6532, longitude: -79.3832, timeZoneID: "America/Toronto"),
    ]

    static var suggested: PrayerCity {
        all.first { $0.timeZoneID == TimeZone.current.identifier } ?? all[0]
    }

    static func named(_ name: String) -> PrayerCity {
        all.first { $0.name == name } ?? suggested
    }
}

enum PrayerMethod: String, CaseIterable, Identifiable {
    case karachi = "Karachi (South Asia)"
    case muslimWorldLeague = "Muslim World League"
    case ummAlQura = "Umm al-Qura (Makkah)"
    case northAmerica = "ISNA (North America)"

    var id: String { rawValue }
    var fajrAngle: Double {
        switch self {
        case .karachi, .muslimWorldLeague: return 18
        case .ummAlQura: return 18.5
        case .northAmerica: return 15
        }
    }
    /// nil means Isha is a fixed 90 minutes after Maghrib.
    var ishaAngle: Double? {
        switch self {
        case .karachi: return 18
        case .muslimWorldLeague: return 17
        case .ummAlQura: return nil
        case .northAmerica: return 15
        }
    }
}

struct PrayerCalculator {
    let city: PrayerCity
    let method: PrayerMethod
    /// Hanafi Asr starts when a shadow is twice an object's height, rather than once.
    let hanafiAsr: Bool

    /// Prayer times for the city's calendar day containing `date`, in order.
    func times(on date: Date) -> [(prayer: Prayer, time: Date)] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = city.timeZone
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        guard let midnightUTC = utc.date(from: day) else { return [] }

        // Hours below are local solar-ish hours: UTC plus longitude / 15
        let base = midnightUTC.timeIntervalSince1970 / 86400 + 2440587.5 - city.longitude / 360

        let noon = 12 - sun(base + 0.5).equation
        let sunrise = crossing(base, angle: 0.833, guess: 6, before: true) ?? 6
        let sunset = crossing(base, angle: 0.833, guess: 18, before: false) ?? 18
        let night = 24 - (sunset - sunrise)

        // Far from the equator twilight can last all night, so cap it at a share of the night
        let fajrLimit = sunrise - method.fajrAngle / 60 * night
        let fajr = max(crossing(base, angle: method.fajrAngle, guess: 5, before: true) ?? fajrLimit, fajrLimit)
        let isha: Double
        if let angle = method.ishaAngle {
            let limit = sunset + angle / 60 * night
            isha = min(crossing(base, angle: angle, guess: 18, before: false) ?? limit, limit)
        } else {
            isha = sunset + 1.5
        }

        let declination = sun(base + 13.0 / 24).declination
        let shadow = (hanafiAsr ? 2.0 : 1.0) + tan(abs(city.latitude - declination) * .pi / 180)
        let asr = crossing(base, angle: -atan(1 / shadow) * 180 / .pi, guess: 13, before: false) ?? (noon + sunset) / 2

        let hours: [(Prayer, Double)] = [(.fajr, fajr), (.dhuhr, noon), (.asr, asr), (.maghrib, sunset), (.isha, isha)]
        return hours.map { prayer, hour in
            let seconds = (hour - city.longitude / 15) * 3600
            return (prayer, Date(timeIntervalSince1970: ((midnightUTC.timeIntervalSince1970 + seconds) / 60).rounded() * 60))
        }
    }

    func next(after date: Date) -> (prayer: Prayer, time: Date)? {
        (times(on: date) + times(on: date.addingTimeInterval(86400))).first { $0.time > date }
    }

    /// Low-precision solar position, good to well under a minute of time.
    private func sun(_ julianDay: Double) -> (declination: Double, equation: Double) {
        let rad = Double.pi / 180
        let d = julianDay - 2451545
        func wrap(_ x: Double, _ n: Double) -> Double { x - n * floor(x / n) }
        let g = wrap(357.529 + 0.98560028 * d, 360) * rad
        let q = wrap(280.459 + 0.98564736 * d, 360)
        let l = wrap(q + 1.915 * sin(g) + 0.020 * sin(2 * g), 360) * rad
        let e = (23.439 - 0.00000036 * d) * rad
        let rightAscension = wrap(atan2(cos(e) * sin(l), cos(l)) / rad / 15, 24)
        var equation = q / 15 - rightAscension
        if equation > 12 { equation -= 24 } else if equation < -12 { equation += 24 }
        return (asin(sin(e) * sin(l)) / rad, equation)
    }

    /// When the sun is `angle` degrees below the horizon, or nil if it never gets there that day.
    private func crossing(_ base: Double, angle: Double, guess: Double, before: Bool) -> Double? {
        let rad = Double.pi / 180
        let position = sun(base + guess / 24)
        let x = (-sin(angle * rad) - sin(position.declination * rad) * sin(city.latitude * rad))
            / (cos(position.declination * rad) * cos(city.latitude * rad))
        guard abs(x) <= 1 else { return nil }
        let offset = acos(x) / rad / 15
        return 12 - position.equation + (before ? -offset : offset)
    }
}
