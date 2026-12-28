public enum AXTrustTarget: Hashable, Sendable {
  case allApplications
  case applications([String])
  case any
}
