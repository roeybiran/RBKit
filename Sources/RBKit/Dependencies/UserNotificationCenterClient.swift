import Dependencies
import DependenciesMacros
import UserNotifications

// MARK: - UserNotificationCenterClient

@DependencyClient
public struct UserNotificationCenterClient: Sendable {
  public var requestAuthorization:
    @MainActor @Sendable (_ options: UNAuthorizationOptions) async throws -> Bool
  public var add: @MainActor @Sendable (_ request: UNNotificationRequest) async throws -> Void
}

extension UserNotificationCenterClient {
  public static let liveValue = Self(
    requestAuthorization: {
      try await UNUserNotificationCenter.current().requestAuthorization(options: $0)
    },
    add: {
      try await UNUserNotificationCenter.current().add($0)
    },
  )

}

extension DependencyValues {
  @DependencyEntry(liveValue: UserNotificationCenterClient.liveValue)
  public var userNotificationsClient = UserNotificationCenterClient()
}
