import Dependencies
import Foundation
import OnboardingKit
import RBAnalytics
import RBKit

@MainActor
func migrateAnalytics() {
  @Dependency(\.analyticsServiceClient) var analyticsServiceClient
  @Dependency(\.onboardingClient) var onboardingClient
  @Dependency(\.userDefaultsClient) var userDefaultsClient

  let existingCustomerMigrationDidRun = userDefaultsClient.bool(
    forKey: .DEFAULTS_KEY_ANALYTICS_EXISTING_CUSTOMER_MIGRATION_DID_RUN
  )
  guard !existingCustomerMigrationDidRun else { return }

  let shouldDisableAnalyticsForExistingCustomer =
    onboardingClient.getIsOnboarded() &&
    analyticsServiceClient.getIsEnabled()

  if shouldDisableAnalyticsForExistingCustomer {
    analyticsServiceClient.setIsEnabled(isEnabled: false)
  }
  userDefaultsClient.setBool(
    value: true,
    forKey: .DEFAULTS_KEY_ANALYTICS_EXISTING_CUSTOMER_MIGRATION_DID_RUN,
  )
}

extension String {
  static let DEFAULTS_KEY_ANALYTICS_EXISTING_CUSTOMER_MIGRATION_DID_RUN =
    Self("analyticsExistingCustomerMigrationDidRun")
}
