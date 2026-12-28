import AppKit

extension CGFloat {
  static let ROOT_VIEW_WIDTH = Self(480)
  static let PROGRESS_INDICATOR_SPACING = Self(8)
  static let TEXT_SPACING = Self(2)
  static let IMAGE_SIZE = Self(24)
  static let HORIZONTAL_SPACING = Self.STANDARD
  static let PADDING = Self(8)
  static let PERMISSION_ROW_HEIGHT = Self(80)
  static let GUIDE_ATTACHMENT_GAP = Self(12)
  static let GUIDE_WIDTH = Self(340)
  static let GUIDE_PADDING = Self(20)
  static let GUIDE_SPACING = Self(16)
  static let GUIDE_CORNER_RADIUS = Self(14)
  static let GUIDE_ICON_SIZE = Self(44)
  static let GUIDE_ICON_FONT_SIZE = Self(22)
  static let GUIDE_ICON_CORNER_RADIUS = Self(10)
  static let GUIDE_BANNER_PADDING = Self(10)
  static let GUIDE_BANNER_CORNER_RADIUS = Self(8)
  static let GUIDE_BANNER_SPACING = Self(8)
  static let GUIDE_STEP_SPACING = Self(6)
  static let GUIDE_BORDER_WIDTH = Self(1)
}

extension String {
  static let SYSTEM_SETTINGS_BUNDLE_IDENTIFIER = "com.apple.systempreferences"
}

extension NSColor {
  static let TINT_COLOR = NSColor.controlAccentColor
}
