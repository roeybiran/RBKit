import Foundation
import RBKit

public enum TrialExpiredText {
  public static let title = "Trial Ended"
  public static let buyButtonTitle = "Buy…"
  public static let enterLicenseButtonTitle = "Enter License…"
  public static let quitButtonTitle = "Quit"

  public static func message(appName: String = Bundle.main.appName) -> String {
    """
    You've reached the usage limit for this session. \
    Relaunch to evaluate further, or remove this limit by purchasing. \
    If you already bought \(appName), enter your license in settings.
    """
  }
}
