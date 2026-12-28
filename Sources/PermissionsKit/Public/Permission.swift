import Foundation
import RBKit
import SwiftUI

public struct Permission: Hashable, Identifiable, Sendable {

  // MARK: Lifecycle

  public init(
    kind: Kind,
    required: Bool = true,
    reason: String,
    status: Status? = nil,
    target: AXTrustTarget = .allApplications,
  ) {
    self.kind = kind
    self.reason = reason
    self.required = required
    self.status = status
    self.target = target
  }

  // MARK: Public

  public enum Kind: Int, Sendable {
    case accessibility
    case recording
    case fullDiskAccess
  }

  public enum Status: Sendable {
    case inProgress
    case granted
    case partiallyGranted
    case denied
  }

  public var id: Kind {
    kind
  }

  public var settingsAnchor: String {
    switch kind {
    case .accessibility:
      "Privacy_Accessibility"
    case .recording:
      "Privacy_ScreenCapture"
    case .fullDiskAccess:
      "Privacy_AllFiles"
    }
  }

  public var settingsURL: URL? {
    URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?\(settingsAnchor)")
  }

  public static func accessibility(
    reason: String,
    required: Bool = true,
    target: AXTrustTarget = .allApplications,
  ) -> Self {
    self.init(kind: .accessibility, required: required, reason: reason, target: target)
  }

  public static func recording(reason: String, required: Bool = true) -> Self {
    self.init(kind: .recording, required: required, reason: reason)
  }

  public static func fullDiskAccess(reason: String, required: Bool = true) -> Self {
    self.init(kind: .fullDiskAccess, required: required, reason: reason)
  }

  // MARK: Internal

  let kind: Kind
  let reason: String
  let required: Bool
  let target: AXTrustTarget
  var status: Status?

  var title: String {
    switch kind {
    case .accessibility:
      if #available(macOS 27.3, *) {
        "System & App Protection Override"
      } else {
        "Accessibility"
      }

    case .recording:
      "Screen & System Audio Recording"

    case .fullDiskAccess:
      "Full Disk Access"
    }
  }

  var symbolName: String {
    switch kind {
    case .accessibility:
      "accessibility"
    case .recording:
      "record.circle"
    case .fullDiskAccess:
      "externaldrive"
    }
  }

  var accentColor: Color {
    switch kind {
    case .accessibility:
      .blue
    case .recording:
      .red
    case .fullDiskAccess:
      .gray
    }
  }

  func guideSteps(appName: String) -> [String] {
    switch kind {
    case .accessibility:
      if #available(macOS 27.3, *) {
        if target == .allApplications {
          [
            "Click the “+” below the app list and select \(appName).",
            "Click the “Override System Protections” button.",
            "Click all five red “OK” buttons.",
            "Click the “Allow System & App Protection Override” button.",
          ]
        } else {
          [
            "Click the “+” below the app list and select \(appName).",
            "Choose the apps \(appName) is allowed to control.",
            "Confirm the permission prompt.",
          ]
        }
      } else {
        [
          "Enable \(appName) in the Accessibility list.",
          "Confirm with Touch ID or your password.",
        ]
      }

    case .fullDiskAccess:
      if #available(macOS 27.3, *) {
        [
          "Click on “Full Disk Access”.",
          "Click the “+” below the app list.",
          "Choose \(appName) from your Applications folder.",
          "Click the “Bypass System Protections” button.",
          "Click all three red “OK” buttons.",
          "Click the “Turn On Full Disk Access” button.",
          "Click “Quit Later”.",
        ]
      } else {
        [
          "Enable \(appName) in the Full Disk Access list.",
          "Confirm with Touch ID or your password.",
          "Click “Quit Later” if prompted.",
        ]
      }

    case .recording:
      if #available(macOS 27.3, *) {
        [
          "Click the “+” below the app list and select \(appName), or enable its toggle.",
          "Confirm with Touch ID or your password.",
          "Click “Quit Later” if prompted.",
        ]
      } else {
        [
          "Enable \(appName) in the Screen & System Audio Recording list.",
          "Click “Quit Later” if prompted.",
        ]
      }
    }
  }

}
