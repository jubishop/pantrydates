// Copyright Justin Bishop, 2026

import Foundation
import GRDB
import Testing

@testable import PantryDatesKit

struct CalendarDayTests {
  private static let losAngeles = TimeZone(identifier: "America/Los_Angeles") ?? .gmt

  // 5:30 on the evening of December 9 in Los Angeles is already the 10th in UTC.
  @Test func isTheDayWhereThePhoneIs() {
    let evening = Date(timeIntervalSince1970: 1_796_866_200)
    #expect(CalendarDay(evening, in: Self.losAngeles) == december(9))
    #expect(CalendarDay(evening, in: .gmt) == december(10))
  }

  @Test(
    arguments: ["America/Los_Angeles", "Asia/Kolkata", "Pacific/Kiritimati", "America/Sao_Paulo"]
  )
  func comesBackFromItsNoon(_ zone: String) throws {
    let zone = try #require(TimeZone(identifier: zone))
    for days in 0..<800 {
      let day = december(1).adding(days: days)
      #expect(CalendarDay(day.noon(in: zone), in: zone) == day)
    }
  }

  @Test func countsDaysAcrossMonthsAndClockChanges() {
    let day = CalendarDay(year: 2027, month: 3, day: 1)
    #expect(day.days(after: december(1)) == 90)
    #expect(december(1).days(after: day) == -90)
    #expect(december(1).adding(days: 90) == day)
    #expect(december(31) < day)
  }

  @Test func theDatabaseHoldsItAsText() throws {
    let day = CalendarDay(year: 2027, month: 1, day: 5)
    #expect(day.databaseValue == "2027-01-05".databaseValue)
    #expect(CalendarDay.fromDatabaseValue("2027-01-05".databaseValue) == day)
    #expect(
      CalendarDay.fromDatabaseValue("2028-02-29".databaseValue)
        == CalendarDay(year: 2028, month: 2, day: 29)
    )
  }

  @Test(arguments: ["", "2027-1-5", "2027-02-29", "2027-13-01", "2027-01-05 10:00:00.000"])
  func theDatabaseReadsNothingElseAsADay(_ text: String) {
    #expect(CalendarDay.fromDatabaseValue(text.databaseValue) == nil)
  }
}

struct ExpirationTests {
  @Test(
    arguments: [
      (-300, .expired, "Expired Feb 12"), (-7, .expired, "Expired Dec 2"),
      (-6, .expired, "Expired 6 days ago"), (-1, .expired, "Expired yesterday"),
      (0, .today, "Expires today"), (1, .soon, "Expires tomorrow"),
      (2, .soon, "Expires in 2 days"), (6, .soon, "Expires in 6 days"),
      (7, .later, "Expires Dec 16"), (400, .later, "Expires Jan 13, 2028"),
    ] as [(Int, Expiration.Urgency, String)]
  )
  func saysHowCloseItIs(days: Int, urgency: Expiration.Urgency, text: String) {
    let expiration = Expiration(december(9).adding(days: days))
    #expect(expiration.urgency(on: december(9)) == urgency)
    #expect(expiration.text(on: december(9)) == text)
  }

  @Test func saysWhenThereIsNoDate() {
    #expect(Expiration(nil).urgency(on: december(9)) == .undated)
    #expect(Expiration(nil).text(on: december(9)) == "No expiration date")
  }
}
