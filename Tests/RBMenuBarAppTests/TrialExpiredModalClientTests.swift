import Dependencies
import RBMenuBarApp
import Testing

struct TrialExpiredModalClientTests {
  @MainActor
  @Test
  func `dependency override forwards present`() {
    let presented = LockIsolated(0)

    withDependencies {
      $0.trialExpiredModalClient.present = { presented.withValue { $0 += 1 } }
    } operation: {
      @Dependency(\.trialExpiredModalClient) var trialExpiredModalClient
      trialExpiredModalClient.present()
    }

    #expect(presented.value == 1)
  }
}
