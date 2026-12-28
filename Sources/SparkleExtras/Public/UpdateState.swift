import Foundation
import Sparkle

// MARK: - UpdateInfo

public struct UpdateInfo: Sendable, Equatable {

  // MARK: Lifecycle

  public init(
    version: String,
    releaseNotes: String? = nil,
    releaseNotesURL: URL? = nil,
    infoURL: URL? = nil,
    isCritical: Bool = false,
    isInformationOnly: Bool = false,
    publishedDate: Date? = nil,
  ) {
    self.version = version
    self.releaseNotes = releaseNotes
    self.releaseNotesURL = releaseNotesURL
    self.infoURL = infoURL
    self.isCritical = isCritical
    self.isInformationOnly = isInformationOnly
    self.publishedDate = publishedDate
  }

  init(_ item: SUAppcastItem) {
    let notes = item.itemDescription.flatMap { $0.isEmpty ? nil : $0 }
    self.init(
      version: item.displayVersionString,
      releaseNotes: notes,
      releaseNotesURL: item.releaseNotesURL,
      infoURL: item.infoURL,
      isCritical: item.isCriticalUpdate,
      isInformationOnly: item.isInformationOnlyUpdate,
      publishedDate: item.date,
    )
  }

  // MARK: Public

  public let version: String
  public var releaseNotes: String?
  public let releaseNotesURL: URL?
  public let infoURL: URL?
  public let isCritical: Bool
  public let isInformationOnly: Bool
  public let publishedDate: Date?

}

// MARK: - UpdateState

public enum UpdateState: Sendable, Equatable {
  case idle
  case checking
  case upToDate
  case available(UpdateInfo)
  case downloading(info: UpdateInfo?, receivedBytes: UInt64, expectedBytes: UInt64?, isCancellable: Bool)
  case extracting(info: UpdateInfo?, progress: Double?)
  case readyToInstall(UpdateInfo)
  case installing(UpdateInfo?)
  case informationOnly(UpdateInfo)
  case error(String)

  // MARK: Public

  public var isBusy: Bool {
    switch self {
    case .checking, .downloading, .extracting, .installing:
      true
    case .idle, .upToDate, .available, .readyToInstall, .informationOnly, .error:
      false
    }
  }

  public var readyUpdate: UpdateInfo? {
    if case .readyToInstall(let info) = self {
      return info
    }
    return nil
  }

  public var isUpdateAvailable: Bool {
    switch self {
    case .available, .readyToInstall, .informationOnly:
      true
    default:
      false
    }
  }

  public var updateInfo: UpdateInfo? {
    get {
      switch self {
      case .available(let info), .readyToInstall(let info), .informationOnly(let info):
        info
      case .downloading(let info, _, _, _), .extracting(let info, _), .installing(let info):
        info
      case .idle, .checking, .upToDate, .error:
        nil
      }
    }
    set {
      switch self {
      case .available:
        if let newValue { self = .available(newValue) }

      case .downloading(_, let receivedBytes, let expectedBytes, let isCancellable):
        self = .downloading(
          info: newValue,
          receivedBytes: receivedBytes,
          expectedBytes: expectedBytes,
          isCancellable: isCancellable,
        )

      case .extracting(_, let progress):
        self = .extracting(info: newValue, progress: progress)

      case .readyToInstall:
        if let newValue { self = .readyToInstall(newValue) }

      case .installing:
        self = .installing(newValue)

      case .informationOnly:
        if let newValue { self = .informationOnly(newValue) }

      case .idle, .checking, .upToDate, .error:
        break
      }
    }
  }
}
