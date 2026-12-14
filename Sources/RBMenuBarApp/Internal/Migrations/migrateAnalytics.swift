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
  let shouldDisableAnalyticsForExistingCustomer =
    !existingCustomerMigrationDidRun &&
    onboardingClient.getIsOnboarded() &&
    analyticsServiceClient.getIsEnabled()

  if shouldDisableAnalyticsForExistingCustomer {
    analyticsServiceClient.setIsEnabled(false)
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
