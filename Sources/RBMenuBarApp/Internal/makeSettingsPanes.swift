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
  showsPreferredScreenSetting: Bool = false,
  showsInputSourceSetting: Bool = false,
  analyticsAppID: String? = nil,
  storeID: String? = nil,
  purchaseURL: URL,
  extraPanes: [Pane],
) -> [Pane] {
  var panes: [Pane] = [
    Pane("General", identifier: "general", systemImage: "gearshape") {
      GeneralSettingsView(
        statusItem: statusItem,
        permissions: permissions,
        showsPreferredScreenSetting: showsPreferredScreenSetting,
        showsInputSourceSetting: showsInputSourceSetting,
        analyticsAppID: analyticsAppID,
        leadingGeneralSettingsView: leadingGeneralSettingsView,
      )
    }
  ] + extraPanes

  if let storeID {
    panes.append(
      Pane("License", identifier: "license", systemImage: "checkmark.seal.text.page") {
        LicenseDialogView(productID: storeID, purchaseURL: purchaseURL)
      }
    )
  }

  return panes
}
