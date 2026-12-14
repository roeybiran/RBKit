import Dependencies
import RBMenuBarApp
import Testing

struct TrialExpiredModalClientTests {
  @MainActor
  @Test
  func `dependency override forwards present`() {
    let presented = LockIsolated(0)

    withDependencies {
      $0.trialExpiredModal.present = { presented.withValue { $0 += 1 } }
    } operation: {
      @Dependency(\.trialExpiredModal) var trialExpiredModal
      trialExpiredModal.present()
    }

    #expect(presented.value == 1)
  }
}
