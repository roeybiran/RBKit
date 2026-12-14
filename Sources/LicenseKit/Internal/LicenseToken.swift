import CryptoKit
import Foundation

// MARK: - LicenseToken

/// A license token issued by license-worker: `base64url(payload JSON).base64url(Ed25519 signature)`.
struct LicenseToken: Equatable, RawRepresentable, Sendable {

  // MARK: Lifecycle

  /// Parses a token without checking its signature. Use `isSigned(by:)` before trusting it.
  init?(rawValue: String) {
    let parts = rawValue.split(separator: ".", omittingEmptySubsequences: false)
    guard
      parts.count == 2,
      let payloadData = Data(base64URLEncoded: parts[0]),
      let signature = Data(base64URLEncoded: parts[1]),
      let payload = try? JSONDecoder().decode(Payload.self, from: payloadData)
    else { return nil }

    self.rawValue = rawValue
    self.payload = payload
    self.payloadData = payloadData
    self.signature = signature
  }

  // MARK: Internal

  struct Payload: Codable, Equatable, Sendable {
    let productID: String
    let key: String
    let machineID: String
  }

  let rawValue: String
  let payload: Payload

  func isSigned(by publicKey: Curve25519.Signing.PublicKey) -> Bool {
    publicKey.isValidSignature(signature, for: payloadData)
  }

  // MARK: Private

  private let payloadData: Data
  private let signature: Data

}

extension Data {
  init?(base64URLEncoded string: some StringProtocol) {
    var base64 = String(string)
      .replacingOccurrences(of: "-", with: "+")
      .replacingOccurrences(of: "_", with: "/")
    base64 += String(repeating: "=", count: (4 - base64.count % 4) % 4)
    self.init(base64Encoded: base64)
  }
}
