import XCTest
@testable import MeowtownCore

final class MadeUpWeatherTests: XCTestCase {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Singapore") ?? .current
        return c
    }()

    func testSomeAfternoonsAreRainyAndOnlyAfternoons() {
        var rainy = 0
        for day in 0..<365 {
            guard let start = calendar.date(from: DateComponents(year: 2027, month: 1, day: 1 + day)) else { continue }
            if MadeUpWeather.isRainyDay(DayKey(start, calendar: calendar)) { rainy += 1 }
            for hour in 0..<24 {
                guard let at = calendar.date(byAdding: .hour, value: hour, to: start) else { continue }
                if MadeUpWeather.isRaining(at: at, calendar: calendar) {
                    XCTAssertTrue((13..<17).contains(hour), "Rain only in the afternoon")
                }
            }
        }
        // About one in six days, give or take.
        XCTAssertTrue((35...90).contains(rainy), "\(rainy) rainy days in a year")
    }

    func testTheSameDayIsTheSameEverywhere() throws {
        let day = try XCTUnwrap(DayKey("2027-03-14"))
        XCTAssertEqual(MadeUpWeather.isRainyDay(day), MadeUpWeather.isRainyDay(try XCTUnwrap(DayKey("2027-03-14"))))
    }
}
