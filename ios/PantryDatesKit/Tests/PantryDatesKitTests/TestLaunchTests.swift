// Copyright Justin Bishop, 2026

import Foundation
import GRDB
import Testing

@testable import PantryDatesKit

struct TestLaunchTests {
  private let environment = [
    "PANTRYDATES_FRESH_DATA": "1", "PANTRYDATES_ANIMATIONS": "0", "PANTRYDATES_SAMPLE_ICONS": "1",
    "PANTRYDATES_FAKE_FEEDBACK": "1",
  ]

  @Test func devReadsTheEnvironment() async {
    let launch = TestLaunch(environment: environment, variant: .dev)
    #expect(launch.freshData)
    #expect(!launch.animates)
    #expect(launch.iconSuggester is SampleIconSuggester)
    #expect(await launch.iconSuggester.suggestSymbol(for: "Rice") == "milk")
    #expect(launch.feedback(nil) is FakeFeedbackSender)
  }

  @Test func devRunsAsUsualWithoutIt() {
    let launch = TestLaunch(environment: [:], variant: .dev)
    #expect(!launch.freshData)
    #expect(launch.animates)
    #expect(launch.iconSuggester is OnDeviceIconSuggester)
    #expect(launch.feedback(nil) == nil)
  }

  @Test func releaseIgnoresIt() {
    let launch = TestLaunch(environment: environment, variant: .release)
    #expect(launch == TestLaunch(environment: [:], variant: .release))
    #expect(!launch.freshData)
  }

  @Test func freshDataEmptiesTheDatabase() throws {
    try withTemporaryDirectory { directory in
      let kept = TestLaunch(environment: [:], variant: .dev)
      let fresh = TestLaunch(environment: environment, variant: .dev)
      var milk = FoodItem(name: "Milk")
      let id = try kept.openDatabase(in: directory).saveItem(&milk)
      let count = { (database: AppDatabase) in
        try database.writer.read { try FoodItem.filter(key: id).fetchCount($0) }
      }
      #expect(try count(kept.openDatabase(in: directory)) == 1)
      #expect(try count(fresh.openDatabase(in: directory)) == 0)
    }
  }
}
