import Foundation
import RBKit

extension Pane.ID {
  static let general: Self = "general"
  static let license: Self = "license"
}

extension String {
  static let HELP_PATH = Self("help")
  static let PURCHASE_PATH = Self("purchase")
  static let LICENSE_PATH = Self("license")

  static var appName: String {
    Bundle.main.appName
  }
}
