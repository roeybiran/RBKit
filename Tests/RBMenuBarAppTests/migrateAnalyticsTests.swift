import Dependencies
import RBAnalytics
import Testing
@testable import RBMenuBarApp

@MainActor
struct migrateAnalyticsTests {

  @Test
  func `migrateAnalytics, with existing customer and analytics enabled, should disable analytics`() async {
    await confirmation("analytics disabled") { analyticsDisabled in
      await confirmation("migration marked") { migrationMarked in
        withDependencies {
          $0.onboardingClient.getIsOnboarded = { true }
          $0.analyticsServiceClient.getIsEnabled = { true }
          $0.analyticsServiceClient.setIsEnabled = { isEnabled in
            #expect(!isEnabled)
            analyticsDisabled()
          }
          $0.userDefaultsClient.bool = { key in
            #expect(key == .DEFAULTS_KEY_ANALYTICS_EXISTING_CUSTOMER_MIGRATION_DID_RUN)
            return false
          }
          $0.userDefaultsClient.setBool = { value, key in
            #expect(value)
            #expect(key == .DEFAULTS_KEY_ANALYTICS_EXISTING_CUSTOMER_MIGRATION_DID_RUN)
            migrationMarked()
          }
        } operation: {
          migrateAnalytics()
        }
      }
    }
  }

  @Test
  func `migrateAnalytics, with migration already run, should not disable analytics`() {
    let setAnalyticsDisabledCallCount = LockIsolated(0)

    withDependencies {
      $0.onboardingClient.getIsOnboarded = { true }
      $0.analyticsServiceClient.getIsEnabled = { true }
      $0.analyticsServiceClient.setIsEnabled = { _ in
        setAnalyticsDisabledCallCount.withValue { $0 += 1 }
      }
      $0.userDefaultsClient.bool = { key in
        #expect(key == .DEFAULTS_KEY_ANALYTICS_EXISTING_CUSTOMER_MIGRATION_DID_RUN)
        return true
      }
      $0.userDefaultsClient.setBool = { value, key in
        #expect(value)
        #expect(key == .DEFAULTS_KEY_ANALYTICS_EXISTING_CUSTOMER_MIGRATION_DID_RUN)
      }
    } operation: {
      migrateAnalytics()
    }

    #expect(setAnalyticsDisabledCallCount.value == 0)
  }
}
