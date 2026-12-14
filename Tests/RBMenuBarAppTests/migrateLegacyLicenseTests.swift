import Dependencies
import LicenseKit
import Testing
@testable import RBMenuBarApp

@MainActor
struct migrateLegacyLicenseTests {

  @Test
  func `migrateLegacyLicense, with a legacy key, should activate and remove the legacy key`() async {
    let legacyKey = "1A2B3C4D-5E6F7A8B-9C0D1E2F-3A4B5C6D"
    let activated = LockIsolated<(String, String)?>(nil)
    let removedKey = LockIsolated<String?>(nil)

    await withDependencies {
      $0.userDefaultsClient.string = { key in
        #expect(key == .DEFAULTS_KEY_LEGACY_LICENSE)
        return legacyKey
      }
      $0.userDefaultsClient.removeObject = { removedKey.setValue($0) }
      $0.licenseManagerClient.updates = {
        AsyncStream {
          $0.yield(.unlicensed())
          $0.finish()
        }
      }
      $0.licenseManagerClient.activate = { productID, key in
        activated.setValue((productID, key))
      }
    } operation: {
      await migrateLegacyLicense(productID: "store")
    }

    #expect(activated.value?.0 == "store")
    #expect(activated.value?.1 == legacyKey)
    #expect(removedKey.value == .DEFAULTS_KEY_LEGACY_LICENSE)
  }

  @Test
  func `migrateLegacyLicense, at the Mac limit, should keep the legacy key`() async {
    let legacyKey = "1A2B3C4D-5E6F7A8B-9C0D1E2F-3A4B5C6D"
    let removedKey = LockIsolated<String?>(nil)

    await withDependencies {
      $0.userDefaultsClient.string = { _ in legacyKey }
      $0.userDefaultsClient.removeObject = { removedKey.setValue($0) }
      $0.licenseManagerClient.updates = {
        AsyncStream {
          $0.yield(.unlicensed())
          $0.finish()
        }
      }
      $0.licenseManagerClient.activate = { _, _ in throw StoreError.machineLimit }
    } operation: {
      await migrateLegacyLicense(productID: "store")
    }

    #expect(removedKey.value == nil)
  }

  @Test(arguments: [StoreError.invalidLicense, .revoked])
  func `migrateLegacyLicense, with invalid or revoked key, should remove the legacy key`(error: StoreError) async {
    let legacyKey = "1A2B3C4D-5E6F7A8B-9C0D1E2F-3A4B5C6D"
    let removedKey = LockIsolated<String?>(nil)

    await withDependencies {
      $0.userDefaultsClient.string = { _ in legacyKey }
      $0.userDefaultsClient.removeObject = { removedKey.setValue($0) }
      $0.licenseManagerClient.updates = {
        AsyncStream {
          $0.yield(.unlicensed())
          $0.finish()
        }
      }
      $0.licenseManagerClient.activate = { _, _ in throw error }
    } operation: {
      await migrateLegacyLicense(productID: "store")
    }

    #expect(removedKey.value == .DEFAULTS_KEY_LEGACY_LICENSE)
  }

  @Test
  func `migrateLegacyLicense, when already licensed, should skip activation`() async {
    await withDependencies {
      $0.userDefaultsClient.string = { _ in "1A2B3C4D-5E6F7A8B-9C0D1E2F-3A4B5C6D" }
      $0.licenseManagerClient.updates = {
        AsyncStream {
          $0.yield(.licensed(key: "EXISTING"))
          $0.finish()
        }
      }
    } operation: {
      await migrateLegacyLicense(productID: "store")
    }
  }
}
