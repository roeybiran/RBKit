import Dependencies
import DependenciesMacros
import Foundation

// MARK: - DistributedNotificationCenterClient

@DependencyClient
public struct DistributedNotificationCenterClient: Sendable {
  public var notifications: @Sendable (_ named: Notification.Name) -> NotificationCenter.Notifications = { named in
    NotificationCenter().notifications(named: named, object: nil)
  }
}

extension DistributedNotificationCenterClient {
  public static let liveValue = Self(
    notifications: { named in
      DistributedNotificationCenter.default().notifications(named: named, object: nil)
    }
  )

}

extension DependencyValues {
  @DependencyEntry(liveValue: DistributedNotificationCenterClient.liveValue)
  public var distributedNotificationCenterClient = DistributedNotificationCenterClient(
    notifications: { named in
      NotificationCenter().notifications(named: named, object: nil)
    }
  )
}
