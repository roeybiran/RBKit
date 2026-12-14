import LicenseKit
import PermissionsKit
import RBKit
import SparkleExtras
import SwiftUI

@MainActor
func makeSettingsPanes(
  statusItem: NSStatusItem,
  permissions: [Permission],
  leadingGeneralSettingsView: (some View)?,
  analyticsAppID: String,
  storeID: String,
  purchaseURL: URL,
  extraPanes: [Pane],
) -> [Pane] {
  [
    Pane("General", identifier: "general", systemImage: "gearshape") {
      GeneralSettingsView(
        statusItem: statusItem,
        permissions: permissions,
        analyticsAppID: analyticsAppID,
        leadingGeneralSettingsView: leadingGeneralSettingsView,
      )
    }
  ] + extraPanes + [
    Pane("License", identifier: "license", systemImage: "checkmark.seal.text.page") {
      LicenseDialogView(productID: storeID, purchaseURL: purchaseURL)
    }
  ]
}
