enum DialogError: Error, Equatable, CustomStringConvertible {
  case licenseEmpty
  case licenseManager(StoreError)

  // MARK: Internal

  var description: String {
    switch self {
    case .licenseEmpty:
      "Please enter a license key."

    case .licenseManager(let error):
      switch error {
      case .invalidLicense, .revoked:
        "Invalid license key. Please try again."
      case .machineLimit:
        "This license is already active on the maximum number of Macs. Deactivate the others first."
      case .deactivated:
        "This Mac was deactivated from another Mac. Enter the license key to activate it again."
      case .unavailable, .network:
        "A network error has occurred. Please try again."
      case .unknown:
        "Something went wrong. Please try again."
      }
    }
  }
}
