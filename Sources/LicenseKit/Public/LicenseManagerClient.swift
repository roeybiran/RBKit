import Dependencies
import DependenciesMacros
import Foundation
import RBKit

// MARK: - LicenseManagerClient

@DependencyClient
public struct LicenseManagerClient: Sendable {
  /// Sets the app's Gumroad product ID, license server URL (the app's website + `/license`),
  /// and trial usage limit, and re-checks the license in the background. Call once at launch.
  public var start: @MainActor @Sendable (_ productID: String, _ serverURL: URL, _ usageLimit: Int) async -> Void
  public var increaseUsageCount: @MainActor @Sendable () -> Void
  public var isExpired: @MainActor @Sendable () -> Bool = { false }
  /// Emits the current license status immediately and whenever it changes.
  public var updates: @MainActor @Sendable () -> AsyncStream<LicenseStatus> = {
    AsyncStream { $0.finish() }
  }

  public var activate: @MainActor @Sendable (_ productID: String, _ key: String) async throws -> Void
  /// Deactivates every other Mac using the license and activates this one. For lost, sold or replaced Macs.
  public var deactivateOtherMacs: @MainActor @Sendable (_ productID: String, _ key: String) async throws -> Void
}

// MARK: DependencyKey

extension LicenseManagerClient: DependencyKey {

  // MARK: Public

  public static let liveValue = Self(
    start: { productID, serverURL, usageLimit in
      await manager.start(productID: productID, serverURL: serverURL, usageLimit: usageLimit)
    },
    increaseUsageCount: { manager.increaseUsageCount() },
    isExpired: { manager.isExpired },
    updates: { manager.updates() },
    activate: { id, key in
      try await manager.activate(productID: id, key: key)
    },
    deactivateOtherMacs: { id, key in
      try await manager.deactivateOtherMacs(productID: id, key: key)
    },
  )

  public static let testValue = Self()

  public static var licensed: Self {
    stub(isLicensed: true)
  }

  public static var unlicensed: Self {
    stub(isLicensed: false)
  }

  // MARK: Private

  @MainActor private static let manager = LicenseManager()

  private static func stub(isLicensed: Bool) -> Self {
    let status: LicenseStatus = isLicensed ? .licensed(key: "DEBUG") : .unlicensed()
    let trial = LockIsolated((limit: 10, count: 0))
    return Self(
      start: { _, _, limit in trial.withValue { $0.limit = limit } },
      increaseUsageCount: { trial.withValue { $0.count += 1 } },
      isExpired: { !isLicensed && trial.value.count > trial.value.limit },
      updates: {
        AsyncStream {
          $0.yield(status)
          $0.finish()
        }
      },
      activate: { _, _ in },
      deactivateOtherMacs: { _, _ in },
    )
  }
}

extension DependencyValues {
  public var licenseManagerClient: LicenseManagerClient {
    get { self[LicenseManagerClient.self] }
    set { self[LicenseManagerClient.self] = newValue }
  }
}
