import Dependencies
import Foundation
import LicenseKit
import RBKit

@MainActor
func migrateLegacyLicense(productID: String) async {
  @Dependency(\.userDefaultsClient) var userDefaultsClient
  @Dependency(\.licenseManagerClient) var licenseManagerClient

  guard let key = userDefaultsClient.string(forKey: .DEFAULTS_KEY_LEGACY_LICENSE), !key.isEmpty else {
    return
  }
  var iterator = licenseManagerClient.updates().makeAsyncIterator()
  if case .licensed = await iterator.next() {
    return
  }
  do {
    try await licenseManagerClient.activate(productID: productID, key: key)
    userDefaultsClient.removeObject(forKey: .DEFAULTS_KEY_LEGACY_LICENSE)
  } catch let error as StoreError where error == .invalidLicense || error == .revoked {
    userDefaultsClient.removeObject(forKey: .DEFAULTS_KEY_LEGACY_LICENSE)
  } catch { }
}

extension String {
  static let DEFAULTS_KEY_LEGACY_LICENSE = Self("license")
}
