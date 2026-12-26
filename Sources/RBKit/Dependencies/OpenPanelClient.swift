import AppKit
import Dependencies
import DependenciesMacros
import Foundation

// MARK: - OpenPanelClient

@DependencyClient
public struct OpenPanelClient: Sendable {
  public var run: @MainActor @Sendable () -> (NSApplication.ModalResponse, [URL]) = { (.OK, []) }
}

extension OpenPanelClient {
  public static let liveValue = Self {
    let panel = NSOpenPanel()
    panel.allowsMultipleSelection = true
    panel.allowedContentTypes = [.applicationBundle]
    panel.allowsOtherFileTypes = false
    panel.directoryURL = try? FileManager.default.url(
      for: .applicationDirectory,
      in: .systemDomainMask,
      appropriateFor: nil,
      create: false,
    )

    let result = panel.runModal()
    return (result, panel.urls)
  }

}

extension DependencyValues {
  @DependencyEntry(liveValue: OpenPanelClient.liveValue)
  public var openPanelClient = OpenPanelClient()
}
