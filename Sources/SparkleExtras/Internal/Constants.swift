import AppKit
import Foundation

extension String {
  static let defaultMenuItemTitle = Self("Check for Updates…")
  static let updatesAvailableMenuItemTitle = Self("Updates Available…")
  static let RELEASE_NOTES_DEFAULT_STYLE = Self("""
    <style>
      :root { color-scheme: light dark; }
      html, body {
        margin: 0;
        padding: 0;
        background: transparent;
        font-family: -apple-system, sans-serif;
        font-size: 13px;
        line-height: 1.45;
        color: -apple-system-label;
      }
      h1, h2, h3, h4 { margin: 0.6em 0 0.3em; }
      h1:first-child, h2:first-child, h3:first-child, p:first-child, ul:first-child { margin-top: 0; }
      ul, ol { padding-left: 1.4em; margin: 0.4em 0; }
      li { margin: 0.25em 0; }
      a { color: -apple-system-control-accent; }
    </style>
    """)
}

extension CGFloat {
  static let RELEASE_NOTES_POPOVER_WIDTH = Self(380)
  static let RELEASE_NOTES_POPOVER_HEIGHT = Self(260)
  static let RELEASE_NOTES_POPOVER_PADDING = Self(16)
  static let RELEASE_NOTES_POPOVER_SPACING = Self(12)
}

@MainActor
extension NSImage {
  static let updatesAvailable = NSImage(systemSymbolName: "square.and.arrow.down", accessibilityDescription: nil)
}
