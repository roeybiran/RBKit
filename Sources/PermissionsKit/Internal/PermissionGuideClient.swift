import CoreGraphics
import Dependencies
import DependenciesMacros

// MARK: - PermissionGuideClient

@DependencyClient
struct PermissionGuideClient: Sendable {
  var configure: @Sendable @MainActor (
    _ permission: Permission,
    _ appName: String,
    _ onGoBack: @escaping @Sendable @MainActor () -> Void,
  ) -> CGSize = { _, _, _ in .zero }
  var show: @Sendable @MainActor (_ at: CGPoint) -> Void
  var hide: @Sendable @MainActor () -> Void
}

extension PermissionGuideClient {
  static let liveValue = Self(
    configure: PermissionGuideController.configure(permission:appName:onGoBack:),
    show: PermissionGuideController.show(at:),
    hide: PermissionGuideController.hide,
  )
}

extension DependencyValues {
  @DependencyEntry(liveValue: PermissionGuideClient.liveValue)
  var permissionGuideClient = PermissionGuideClient()
}
