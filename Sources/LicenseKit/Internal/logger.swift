import os

let logger = Logger(subsystem: "com.roeybiran.RBKit", category: "LicenseKit")

func debugLog(_ message: String) {
  logger.debug("\(message)")
}
