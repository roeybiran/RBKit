import Dependencies
import DependenciesMacros

extension DependencyValues {
  @DependencyEntry("TextInputSourcesClientKey", liveValue: TextInputSourcesClientLive())
  public var textInputSourcesClient: any TextInputSourcesClientProtocol = TextInputSourcesClientMock()
}
