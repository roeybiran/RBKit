import Dependencies
import DependenciesMacros

extension DependencyValues {
  @DependencyEntry("CFRunLoopClientKey", liveValue: CFRunLoopClientLive.Main())
  public var cfRunLoopClient: any CFRunLoopClientProtocol = CFRunLoopClientMock()
}
