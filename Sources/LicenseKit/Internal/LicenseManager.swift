import ComposableArchitecture
import CryptoKit
import Dependencies
import Foundation
import IOKit
import RBKit

@MainActor
final class LicenseManager {

  // MARK: Lifecycle

  init(publicKey: String = .LICENSE_PUBLIC_KEY) {
    self.publicKey = Data(base64Encoded: publicKey).flatMap {
      try? Curve25519.Signing.PublicKey(rawRepresentation: $0)
    }
  }

  // MARK: Internal

  private(set) var machineID: String?

  var status = LicenseStatus.unlicensed() {
    didSet {
      guard status != oldValue else { return }
      for continuation in statusContinuations.values {
        continuation.yield(status)
      }
    }
  }

  var isExpired: Bool {
    !isLicensed && usageCount > usageLimit
  }

  var isLicensed: Bool {
    validToken != nil
  }

  func start(productID: String, serverURL: URL, usageLimit: Int = 10) async {
    self.productID = productID
    self.serverURL = serverURL
    self.usageLimit = usageLimit
    machineID = makeMachineID(productID: productID)
    status = validToken.map { .licensed(key: $0.payload.key) } ?? .unlicensed()

    guard let token = storedToken else { return }

    let candidateKey = token.payload.key
    status = .checking

    do throws(StoreError) {
      let refreshed = try await requestToken(.check, productID: productID, key: candidateKey)
      persist(refreshed)
    } catch {
      switch error {
      case .invalidLicense, .revoked, .deactivated:
        $storedToken.withLock { $0 = nil }
        status = .unlicensed(key: candidateKey, error: error)

      case .machineLimit, .unavailable, .network, .unknown:
        debugLog("License refresh failed: \(error)")
        status = validToken.map { .licensed(key: $0.payload.key) } ?? .unlicensed(key: candidateKey, error: error)
      }
    }
  }

  func updates() -> AsyncStream<LicenseStatus> {
    AsyncStream { continuation in
      nextContinuationID += 1
      let id = nextContinuationID
      statusContinuations[id] = continuation
      continuation.onTermination = { [weak self] _ in
        Task { @MainActor in
          self?.statusContinuations.removeValue(forKey: id)
        }
      }
      continuation.yield(status)
    }
  }

  func increaseUsageCount() {
    usageCount += 1
  }

  func activate(productID: String, key: String) async throws(StoreError) {
    self.productID = productID
    status = .checking
    do throws(StoreError) {
      let token = try await requestToken(.activate, productID: productID, key: key)
      persist(token)
    } catch {
      status = .unlicensed(key: key, error: error)
      throw error
    }
  }

  func deactivateOtherMacs(productID: String, key: String) async throws(StoreError) {
    self.productID = productID
    let token = try await requestToken(.reset, productID: productID, key: key)
    persist(token)
  }

  // MARK: Private

  private enum Route: String {
    case activate
    case check
    case reset
  }

  private struct LicenseRequest: Encodable {
    enum CodingKeys: String, CodingKey {
      case productID = "product_id"
      case licenseKey = "license_key"
      case machineID = "machine_id"
    }

    let productID: String
    let licenseKey: String
    let machineID: String
  }

  private var serverURL: URL?
  private let publicKey: Curve25519.Signing.PublicKey?
  private let decoder = JSONDecoder()
  private let encoder = JSONEncoder()
  private var productID: String?
  private var usageLimit = 10
  private var usageCount = 0
  private var nextContinuationID = 0
  private var statusContinuations = [Int: AsyncStream<LicenseStatus>.Continuation]()

  @Shared(.licenseToken) private var storedToken
  @Dependency(\.ioKitClient) private var ioKitClient
  @Dependency(\.urlSession) private var urlSession

  private var validToken: LicenseToken? {
    guard
      let publicKey,
      let productID,
      let machineID,
      let token = storedToken,
      token.isSigned(by: publicKey),
      token.payload.productID == productID,
      token.payload.machineID == machineID
    else { return nil }
    return token
  }

  private func makeMachineID(productID: String) -> String? {
    let service = ioKitClient.serviceGetMatchingService(
      mainPort: kIOMainPortDefault,
      matching: ioKitClient.serviceMatching(name: "IOPlatformExpertDevice"),
    )
    guard service != 0 else { return nil }
    defer { _ = ioKitClient.objectRelease(object: service) }
    guard
      let uuid = ioKitClient.registryEntryCreateCFProperty(
        entry: service,
        key: kIOPlatformUUIDKey as CFString,
        allocator: kCFAllocatorDefault,
        options: 0,
      )?.takeRetainedValue() as? String
    else { return nil }
    return SHA256.hash(data: Data("\(productID):\(uuid)".utf8))
      .map { String(format: "%02x", $0) }
      .joined()
  }

  private func persist(_ token: LicenseToken) {
    $storedToken.withLock { $0 = token }
    status = validToken.map { .licensed(key: $0.payload.key) } ?? .unlicensed()
  }

  private func requestToken(_ route: Route, productID: String, key: String) async throws(StoreError) -> LicenseToken {
    guard let machineID, let serverURL else { throw .unknown }

    var request = URLRequest(url: serverURL.appending(path: route.rawValue))
    request.httpMethod = "POST"
    request.timeoutInterval = 15
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try? encoder.encode(LicenseRequest(
      productID: productID,
      licenseKey: key,
      machineID: machineID,
    ))

    let data: Data
    let response: URLResponse
    do {
      (data, response) = try await urlSession.data(for: request)
    } catch let error as URLError {
      throw .network(error)
    } catch {
      throw .unknown
    }

    guard let response = response as? HTTPURLResponse else {
      throw .network(URLError(.badServerResponse))
    }

    switch response.statusCode {
    case 200: break
    case 404: throw .invalidLicense
    case 403: throw .revoked
    case 409: throw .machineLimit
    case 410: throw .deactivated
    case 500...599: throw .unavailable
    default: throw .unknown
    }

    guard
      let body = try? decoder.decode([String: String].self, from: data),
      let rawToken = body["token"],
      let publicKey,
      let token = LicenseToken(rawValue: rawToken),
      token.isSigned(by: publicKey),
      token.payload.productID == productID,
      token.payload.machineID == machineID
    else {
      throw .unknown
    }
    return token
  }

}
