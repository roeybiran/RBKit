import Dependencies
import DependenciesMacros

extension DependencyValues {
  @DependencyEntry("CFMachPortClientKey", liveValue: CFMachPortClientLive())
  public var cfMachPortClient: any CFMachPortClientProtocol = CFMachPortClientMock()
}
