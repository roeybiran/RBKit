import Foundation

public enum StoreError: Error, Equatable {
  /// The license key doesn't exist.
  case invalidLicense
  /// The purchase was refunded, charged back, disputed, or its subscription ended.
  case revoked
  /// The license is already active on the maximum number of Macs.
  case machineLimit
  /// This Mac was deactivated by "Deactivate Other Macs" on another Mac.
  case deactivated
  /// The license server or Gumroad is temporarily unavailable.
  case unavailable
  case network(URLError)
  case unknown
}
