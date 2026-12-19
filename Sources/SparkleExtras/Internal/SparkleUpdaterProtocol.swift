import Foundation
import Sparkle

// MARK: - SparkleUpdaterProtocol

@MainActor
protocol SparkleUpdaterProtocol: AnyObject {
  var canCheckForUpdates: Bool { get }
  var automaticallyChecksForUpdates: Bool { get }
  var automaticallyDownloadsUpdates: Bool { get }
  var sendsSystemProfile: Bool { get }
  var lastUpdateCheckDate: Date? { get }

  func start() throws
  func checkForUpdates()
}

// MARK: - SPUUpdater + SparkleUpdaterProtocol

extension SPUUpdater: SparkleUpdaterProtocol { }
