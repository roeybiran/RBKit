import SwiftUI

// MARK: - Pane

/// A single page of the settings window, listed in the sidebar and shown in the detail column.
///
/// The content should be a `Form`. It is rendered with the grouped form style, the way
/// System Settings and Xcode present their settings: each `Section` becomes a rounded inset
/// group with an optional header and footer.
///
/// ```swift
/// Pane("General", identifier: "general", systemImage: "gearshape") {
///   Form {
///     Section("Starting Points") {
///       Toggle("Launch at login", isOn: $launchAtLogin)
///     }
///   }
/// }
/// ```
public struct Pane: Identifiable {

  // MARK: Lifecycle

  @MainActor
  public init(
    _ label: String,
    identifier: ID,
    systemImage: String,
    @ViewBuilder content: @escaping @MainActor () -> some View,
  ) {
    self.label = label
    self.identifier = identifier
    self.systemImage = systemImage
    self.content = { AnyView(content()) }
  }

  // MARK: Public

  public struct ID: RawRepresentable, Hashable, Sendable, ExpressibleByStringLiteral {
    public init(rawValue: String) {
      self.rawValue = rawValue
    }

    public init(stringLiteral value: String) {
      rawValue = value
    }

    public let rawValue: String
  }

  public let label: String
  public let identifier: ID
  public let systemImage: String

  public var id: ID {
    identifier
  }

  // MARK: Internal

  /// Builds the pane's content. Called each time the pane is shown, so the content always
  /// starts from current values rather than ones captured when the pane was created.
  let content: @MainActor () -> AnyView

}
