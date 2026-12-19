import Dependencies
import Foundation
import Testing

@testable import RBKit

// MARK: - PreferredScreenClientTests

@MainActor
@Suite(.serialized)
struct PreferredScreenClientTests {

  @Test
  func `liveValue should resolve preferred screen`() {
    nonisolated(unsafe) var getPreferredScreenCalled = false
    let testScreen = Screen.mock(x: 0, y: 0, w: 1920, h: 1080)

    let screen = withDependencies { d in
      d.notificationCenter = NotificationCenter()
      d.screenClient.main = {
        getPreferredScreenCalled = true
        return testScreen
      }
      d.screenClient.screens = { [testScreen] }
      d.nsEventClient.mouseLocation = { CGPoint(x: 960, y: 540) }
    } operation: {
      PreferredScreenClient.liveValue.start()
      return PreferredScreenClient.liveValue.preferredScreen()
    }

    #expect(screen == testScreen)
    #expect(getPreferredScreenCalled)
  }
}
