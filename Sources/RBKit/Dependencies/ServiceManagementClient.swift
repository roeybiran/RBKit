import Dependencies
import DependenciesMacros
import ServiceManagement

// MARK: - Status

public enum Status: Int {
  case notRegistered
  case enabled
  case requiresApproval
  case notFound
}

// MARK: - ServiceManagementClient

@DependencyClient
public struct ServiceManagementClient: Sendable {
  public var register: @Sendable () throws -> Void
  public var unregister: @Sendable () throws -> Void
  public var status: @Sendable () -> Status?
}

extension ServiceManagementClient {
  public static let liveValue = Self(
    register: { try SMAppService.mainApp.register() },
    unregister: { try SMAppService.mainApp.unregister() },
    status: { Status(rawValue: SMAppService.mainApp.status.rawValue) },
  )

}

extension DependencyValues {
  @DependencyEntry(liveValue: ServiceManagementClient.liveValue)
  public var serviceManagementClient = ServiceManagementClient()
}
