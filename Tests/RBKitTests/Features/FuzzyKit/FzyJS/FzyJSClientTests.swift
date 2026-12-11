import Dependencies
import DependenciesTestSupport
import Testing
@testable import RBKit

@MainActor
struct FzyJSClientTests {
  @Test(
    .dependencies {
      $0.fzyJS.score = { _, _ in 42 }
      $0.fzyJS.ranges = { _, candidate in
        [candidate.startIndex ..< candidate.index(after: candidate.startIndex)]
      }
    }
  )
  func `fzyJS dependency should be overridable`() {
    @Dependency(\.fzyJS) var fzyJS
    let resolvedScore = fzyJS.score("amor", "app/models/order")
    let resolvedRanges = fzyJS.ranges("amor", "app/models/order")

    #expect(resolvedScore == 42)
    #expect(resolvedRanges.count == 1)
  }

  @Test
  func `fzyJS service should compose primitive core api`() {
    let matcher = FzyJSService()
    let candidate = "app/models/order"
    let score = matcher.score("amor", candidate)

    #expect(score == FzyJS.score("amor", candidate))
    #expect(matcher.ranges("amor", candidate).map(\.lowerBound) == FzyJS.positions("amor", candidate))
  }

  @Test
  func `fzyJS service should return empty ranges for no match`() {
    let matcher = FzyJSService()
    let score = matcher.score("obtv", "oaktextview.mm")

    #expect(score == FzyJS.SCORE_MIN)
    #expect(matcher.ranges("obtv", "oaktextview.mm").isEmpty)
  }

  @Test
  func `fzyJS service should guard primitive score with empty ranges for equal length non match`() {
    let matcher = FzyJSService()
    let score = matcher.score("abc", "xyz")

    #expect(score == FzyJS.SCORE_MIN)
    #expect(matcher.ranges("abc", "xyz").isEmpty)
  }

  @Test
  func `fzyJS service cache should keep latest entries`() {
    let matcher = FzyJSService(cacheLimit: 3)

    _ = matcher.score("a", "a1")
    _ = matcher.score("a", "a2")
    _ = matcher.score("a", "a3")
    _ = matcher.score("a", "a4")

    let cacheKeys = matcher.cacheKeys

    #expect(cacheKeys.count == 3)
    #expect(cacheKeys.map(\.candidate) == ["a2", "a3", "a4"])
  }

  @Test
  func `fzyJS service cache should not refresh recency on hit`() {
    let matcher = FzyJSService(cacheLimit: 3)

    _ = matcher.score("a", "a1")
    _ = matcher.score("a", "a2")
    _ = matcher.score("a", "a3")
    _ = matcher.score("a", "a1")
    _ = matcher.score("a", "a4")

    let cacheKeys = matcher.cacheKeys

    #expect(cacheKeys.count == 3)
    #expect(cacheKeys.map(\.candidate) == ["a2", "a3", "a4"])
  }

  @Test
  func `fzyJS service matches out-of-order whitespace-separated tokens`() {
    let matcher = FzyJSService()

    let newFolder = matcher.score("folder new", "New Folder")
    let newFolderWithSelection = matcher.score("folder new", "New Folder with Selection (2 Items)")
    let newSmartFolder = matcher.score("folder new", "New Smart Folder")
    let unrelated = matcher.score("folder new", "Close Window")

    #expect(newFolder > FzyJS.SCORE_MIN)
    #expect(newFolderWithSelection > FzyJS.SCORE_MIN)
    #expect(newSmartFolder > FzyJS.SCORE_MIN)
    #expect(unrelated == FzyJS.SCORE_MIN)
    #expect(newFolder > newFolderWithSelection)
  }

  @Test
  func `fzyJS service requires all tokens to match for multi-word queries`() {
    let matcher = FzyJSService()

    #expect(matcher.score("folder zebra", "New Folder") == FzyJS.SCORE_MIN)
    #expect(matcher.ranges("folder zebra", "New Folder").isEmpty)
  }

  @Test
  func `fzyJS service collapses repeated whitespace and trims edges`() {
    let matcher = FzyJSService()

    #expect(matcher.score("  send   later  ", "Send Later") == FzyJS.SCORE_MAX)
    #expect(matcher.score("  folder   new  ", "New Folder") == matcher.score("folder new", "New Folder"))
  }

  @Test
  func `fzyJS service highlights all matched tokens for out-of-order queries`() {
    let matcher = FzyJSService()
    let candidate = "New Folder"
    let ranges = matcher.ranges("folder new", candidate)
    let highlighted = String(ranges.map { candidate[$0.lowerBound] })

    #expect(highlighted == "NewFolder")
  }
}
