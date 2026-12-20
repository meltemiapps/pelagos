// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

/// Sunrise, sunset and the Moon, worked out on the device.
public enum Sky {
    private static func rad(_ d: Double) -> Double { d * .pi / 180 }
    private static func days(_ date: Date) -> Double { date.timeIntervalSince1970 / 86_400 + 2_440_587.5 - 2_451_545 }

    /// Sunrise and sunset of the local day that contains the date. nil when the Sun stays up or down all day.
    public static func sun(on date: Date, latitude: Double, longitude: Double, calendar: Calendar = .current) -> (rise: Date, set: Date)? {
        let noon = calendar.startOfDay(for: date).addingTimeInterval(43_200)
        let offset = Double(calendar.timeZone.secondsFromGMT(for: noon)) / 86_400
        let n = (days(noon) + offset - 0.0008).rounded(), j = n - longitude / 360
        let m = rad((357.5291 + 0.98560028 * j).truncatingRemainder(dividingBy: 360))
        let c = 1.9148 * sin(m) + 0.02 * sin(2 * m) + 0.0003 * sin(3 * m)
        let l = rad((m * 180 / .pi + c + 180 + 102.9372).truncatingRemainder(dividingBy: 360))
        let transit = j + 0.0053 * sin(m) - 0.0069 * sin(2 * l)
        let dec = asin(sin(l) * sin(rad(23.4397)))
        let phi = rad(latitude), top = sin(rad(-0.833)) - sin(phi) * sin(dec)
        let h = top / (cos(phi) * cos(dec))
        guard abs(h) <= 1 else { return nil }
        let half = acos(h) / (2 * .pi)
        func moment(_ d: Double) -> Date { Date(timeIntervalSince1970: (d + 2_451_545 - 2_440_587.5) * 86_400) }
        return (moment(transit - half), moment(transit + half))
    }

    /// The Moon's elongation from the Sun in degrees: 0 new, 90 first quarter, 180 full, 270 last quarter.
    public static func moonAngle(_ date: Date) -> Double {
        let t = days(date) / 36_525
        let d = 297.8502 + 445_267.1115 * t, e = rad(d), m = rad(357.5291 + 35_999.0503 * t)
        let p = rad(134.9634 + 477_198.8676 * t), f = rad(93.2721 + 483_202.0175 * t)
        var a = d + 6.289 * sin(p)
        a -= 2.1 * sin(m)
        a += 1.274 * sin(2 * e - p)
        a += 0.658 * sin(2 * e)
        a += 0.214 * sin(2 * p)
        a -= 0.114 * sin(2 * f)
        let r = a.truncatingRemainder(dividingBy: 360)
        return r < 0 ? r + 360 : r
    }
    /// 0 to 1.
    public static func moonlight(_ date: Date) -> Double { (1 - cos(rad(moonAngle(date)))) / 2 }
    /// 0 new, 1 waxing crescent, 2 first quarter, 3 waxing gibbous, 4 full, 5 waning gibbous, 6 last quarter, 7 waning crescent.
    public static func moonPhase(_ date: Date) -> Int { Int((moonAngle(date) / 45).rounded()) % 8 }
    /// Near new and full Moon the tides are larger than usual.
    public static func springTide(_ date: Date) -> Bool { let a = moonAngle(date).truncatingRemainder(dividingBy: 180); return a < 25 || a > 155 }
}
