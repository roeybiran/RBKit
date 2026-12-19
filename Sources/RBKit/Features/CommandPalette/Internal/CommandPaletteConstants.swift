import Sharing

extension String {
  static let USER_DEFAULTS_KEY_PREFIX = "RBCommandPaletteWindow_"
  static let DEFAULTS_KEY_PREFERRED_SCREEN = "\(USER_DEFAULTS_KEY_PREFIX)preferredScreen"
  static let DEFAULTS_KEY_WINDOW_ORIGIN_X_FRACTION = "\(USER_DEFAULTS_KEY_PREFIX)windowOriginXFraction"
  static let DEFAULTS_KEY_WINDOW_ORIGIN_Y_FRACTION = "\(USER_DEFAULTS_KEY_PREFIX)windowOriginYFraction"
}

extension SharedKey where Self == AppStorageKey<PreferredScreen>.Default {
  static var commandPalettePreferredScreen: Self {
    Self[.appStorage(.DEFAULTS_KEY_PREFERRED_SCREEN), default: .withKeyboardFocus]
  }
}

extension SharedKey where Self == AppStorageKey<Double?>.Default {
  static var commandPaletteOriginXFraction: Self {
    Self[.appStorage(.DEFAULTS_KEY_WINDOW_ORIGIN_X_FRACTION), default: nil]
  }

  static var commandPaletteOriginYFraction: Self {
    Self[.appStorage(.DEFAULTS_KEY_WINDOW_ORIGIN_Y_FRACTION), default: nil]
  }
}
