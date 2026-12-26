import Cocoa
import ServiceManagement

@MainActor
struct LoginItemDependencies {
  static var live = Self(
    register: SMAppService.mainApp.register, // throws kSMErrorAlreadyRegistered or kSMErrorLaunchDeniedByUser
    unregister: SMAppService.mainApp.unregister, // throws kSMErrorJobNotFound
    getStatus: { SMAppService.mainApp.status },
    openURL: NSWorkspace.shared.open,
  )

  static var failing = Self(
    register: { fatalError("LoginItemDependencies.failing.register is unimplemented") },
    unregister: { fatalError("LoginItemDependencies.failing.unregister is unimplemented") },
    getStatus: { fatalError("LoginItemDependencies.failing.getStatus is unimplemented") },
    openURL: { _ in fatalError("LoginItemDependencies.failing.openURL is unimplemented") },
  )

  var register: () throws -> Void
  var unregister: () throws -> Void
  var getStatus: () -> SMAppService.Status
  var openURL: (_ url: URL) -> Bool

}
