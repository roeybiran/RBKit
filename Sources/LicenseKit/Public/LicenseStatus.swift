public enum LicenseStatus: Equatable, Sendable {
  case checking
  case licensed(key: String)
  case unlicensed(key: String? = nil, error: StoreError? = nil)
}
