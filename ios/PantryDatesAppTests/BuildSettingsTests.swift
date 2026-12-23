// Copyright Justin Bishop, 2026

import Foundation
import Testing

// Checks the settings that the .xcconfig files give the built Pantry Dates Dev app, which hosts
// these tests.
struct BuildSettingsTests {
  private let info = Bundle.main.infoDictionary ?? [:]

  @Test func buildsTheDevVariant() throws {
    #expect(Bundle.main.bundleIdentifier == "com.artisanalsoftware.pantrydates.dev")
    #expect(info["CFBundleDisplayName"] as? String == "Pantry Dates Dev")
    #expect(info["PantryDatesVariant"] as? String == "dev")
    #expect(info["ITSAppUsesNonExemptEncryption"] as? Bool == false)
    let commit = try #require(info["GitCommit"] as? String)
    #expect(commit.wholeMatch(of: /[0-9a-f]{40}/) != nil)
    let icons = info["CFBundleIcons"] as? [String: Any]
    let primaryIcon = icons?["CFBundlePrimaryIcon"] as? [String: Any]
    #expect(primaryIcon?["CFBundleIconName"] as? String == "DevAppIcon")
  }

  // Read from the file, since Bundle leaves out the other device's orientations.
  @Test func runsOnIPhoneAndIPad() throws {
    let file = try #require(Bundle.main.url(forResource: "Info", withExtension: "plist"))
    let info = try #require(try NSDictionary(contentsOf: file, error: ()) as? [String: Any])
    #expect(info["MinimumOSVersion"] as? String == "27.0")
    #expect(info["UIDeviceFamily"] as? [Int] == [1, 2])
    let scenes = info["UIApplicationSceneManifest"] as? [String: Any]
    #expect(scenes?["UIApplicationSupportsMultipleScenes"] as? Bool == true)
    let sideways = ["UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"]
    #expect(
      info["UISupportedInterfaceOrientations~iphone"] as? [String]
        == ["UIInterfaceOrientationPortrait"] + sideways
    )
    #expect(
      info["UISupportedInterfaceOrientations~ipad"] as? [String]
        == ["UIInterfaceOrientationPortrait", "UIInterfaceOrientationPortraitUpsideDown"] + sideways
    )
  }
}
