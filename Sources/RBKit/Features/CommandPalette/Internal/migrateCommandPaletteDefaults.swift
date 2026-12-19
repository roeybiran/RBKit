import Dependencies
import Foundation

package func migrateCommandPaletteDefaults() {
  @Dependency(\.userDefaultsClient) var userDefaultsClient

  let legacyDefaultsKeyPreferredScreen = "preferredScreen"
  if let oldPreferredScreenValue = userDefaultsClient.string(forKey: legacyDefaultsKeyPreferredScreen) {
    let intValue =
      switch oldPreferredScreenValue {
      case "withKeyboardFocus":
        0
      case "withMouseCursor":
        1
      case "withMenuBar":
        2
      default:
        0
      }

    userDefaultsClient.setInt(value: intValue, forKey: .DEFAULTS_KEY_PREFERRED_SCREEN)
    userDefaultsClient.removeObject(forKey: legacyDefaultsKeyPreferredScreen)
  }

  let legacyDefaultsKeyWindowOriginCoordinates = "windowOriginCoordinates"
  if userDefaultsClient.object(forKey: legacyDefaultsKeyWindowOriginCoordinates) != nil {
    if
      let oldCoordinates = userDefaultsClient.dictionary(forKey: legacyDefaultsKeyWindowOriginCoordinates),
      let xValue = oldCoordinates["x"] as? Double,
      let yValue = oldCoordinates["y"] as? Double
    {
      userDefaultsClient.setDouble(value: xValue, forKey: .DEFAULTS_KEY_WINDOW_ORIGIN_X_FRACTION)
      userDefaultsClient.setDouble(value: yValue, forKey: .DEFAULTS_KEY_WINDOW_ORIGIN_Y_FRACTION)
    }
    userDefaultsClient.removeObject(forKey: legacyDefaultsKeyWindowOriginCoordinates)
  }
}
