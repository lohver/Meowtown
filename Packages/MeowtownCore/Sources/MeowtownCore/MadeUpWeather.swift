import Foundation

/// Rain in the rooms is made up, never the real weather: no location is used (Alvin: made-up rain is fine).
/// About one afternoon in six is rainy, from 1pm to 5pm, worked out from the date, so it's the same on every screen
/// and for every friend on the same day.
public enum MadeUpWeather {
    public static let rainStart = 13
    public static let rainEnd = 17

    public static func isRainyDay(_ day: DayKey) -> Bool {
        var x = UInt64(bitPattern: Int64(day.description.hashValueStable)) &+ 0x9E37_79B9_7F4A_7C15
        x = (x ^ (x >> 30)) &* 0xBF58_476D_1CE4_E5B9
        x = (x ^ (x >> 27)) &* 0x94D0_49BB_1331_11EB
        x ^= x >> 31
        return x % 6 == 0
    }

    public static func isRaining(at date: Date, calendar: Calendar = .current) -> Bool {
        let hour = calendar.component(.hour, from: date)
        guard hour >= rainStart && hour < rainEnd else { return false }
        return isRainyDay(DayKey(date, calendar: calendar))
    }
}

extension String {
    /// A hash that stays the same between launches (Swift's own hashValue changes every run).
    var hashValueStable: Int {
        var h: UInt64 = 1_469_598_103_934_665_603
        for byte in utf8 { h = (h ^ UInt64(byte)) &* 1_099_511_628_211 }
        return Int(truncatingIfNeeded: h)
    }
}
