import Dependencies
import DependenciesMacros

extension DependencyValues {
  @DependencyEntry("CGEventClientKey", liveValue: CGEventClientLive())
  public var cgEventClient: any CGEventClientProtocol = CGEventClientMock()
}
