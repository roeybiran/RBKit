import AppKit
import Foundation
import Testing
@testable import RBMenuBarApp

struct CreditsAttributedStringTests {
  @Test
  func `makeCreditsAttributedString, when acknowledgements is empty, should return nil`() {
    #expect(makeCreditsAttributedString(from: []) == nil)
  }

  @Test
  func `makeCreditsAttributedString, with acknowledgements, should format heading and clickable links`() throws {
    let sparkleURL = try #require(URL(string: "https://github.com/sparkle-project/Sparkle"))
    let tcaURL = try #require(URL(string: "https://github.com/pointfreeco/swift-composable-architecture"))
    let credits = try #require(
      makeCreditsAttributedString(
        from: [
          Acknowledgement(name: "Sparkle", url: sparkleURL),
          Acknowledgement(name: "The Composable Architecture", url: tcaURL),
        ]
      )
    )

    let text = credits.string
    #expect(text == "Acknowledgments\nSparkle\nThe Composable Architecture")

    let nsText = text as NSString
    let sparkleRange = nsText.range(of: "Sparkle")
    let tcaRange = nsText.range(of: "The Composable Architecture")
    let headingRange = nsText.range(of: "Acknowledgments")

    #expect(credits.attribute(.link, at: headingRange.location, effectiveRange: nil) == nil)
    #expect(credits.attribute(.link, at: sparkleRange.location, effectiveRange: nil) as? URL == sparkleURL)
    #expect(credits.attribute(.link, at: tcaRange.location, effectiveRange: nil) as? URL == tcaURL)
  }
}
