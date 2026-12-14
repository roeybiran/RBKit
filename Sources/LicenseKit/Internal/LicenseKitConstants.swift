import ComposableArchitecture
import Foundation

extension Notification.Name {
  static let TRIAL_EXPIRED = Self("trialExpired")
}

extension String {
  /// Base64 of the raw 32-byte Ed25519 public key printed by license-worker's `npm run generate-keys`.
  /// Safe to publish: it can only verify tokens, not create them.
  static let LICENSE_PUBLIC_KEY = Self("jtf65gqKpebcMn8NJzbGmCgIq9Q23EWUHycE5LSmE9E=")
}

extension SharedKey where Self == AppStorageKey<LicenseToken?> {
  static var licenseToken: Self {
    .appStorage("licenseToken")
  }
}
