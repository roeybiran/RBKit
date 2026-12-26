import Dependencies
import DependenciesMacros

extension DependencyValues {
  @DependencyEntry("AXClientKey", liveValue: AXClientLive())
  public var axClient: any AXClientProtocol = AXClientMock()
}
