import Dependencies
import DependenciesMacros
import ServiceManagement

// MARK: - ServiceManagementClient

@DependencyClient
public struct ServiceManagementClient: Sendable {
  public var register: @Sendable () throws -> Void
  public var unregister: @Sendable () throws -> Void
  public var status: @Sendable () -> SMAppService.Status = { .notRegistered }
}

extension ServiceManagementClient {
  public static let liveValue = Self(
    register: { try SMAppService.mainApp.register() },
    unregister: { try SMAppService.mainApp.unregister() },
    status: { SMAppService.mainApp.status },
  )
}

extension DependencyValues {
  @DependencyEntry(liveValue: ServiceManagementClient.liveValue)
  public var serviceManagementClient = ServiceManagementClient()
}
