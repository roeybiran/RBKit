import AppKit
import LicenseKit
import PermissionsKit
import RBAnalytics
import RBKit
import SparkleExtras
import SwiftUI

struct GeneralSettingsView<GeneralSettingsContent: View>: View {

  let statusItem: NSStatusItem
  let permissions: [Permission]
  let analyticsAppID: String
  let leadingGeneralSettingsView: GeneralSettingsContent?

  var body: some View {
    Form {
      if let leadingGeneralSettingsView {
        leadingGeneralSettingsView
      }
      Section {
        MenuBarExtraSettingView(statusItem: statusItem)
        LoginItemView()
      }
      if !permissions.isEmpty {
        Section("Permissions") {
          PermissionsView(permissions)
        }
      }
      Section("Updates") {
        UpdatesSettingsView()
      }
      Section {
        PreferredScreenSettingView()
        InputSourcePickerView()
      }
      Section {
        AnalyticsCheckbox(appID: analyticsAppID)
      }
    }
  }
}

#Preview {
  struct Hello: View {
    var body: some View {
      Text("Hello")
    }
  }

  return GeneralSettingsView<Hello>(
    statusItem: .init(),
    permissions: [],
    analyticsAppID: "telemetry-app",
    leadingGeneralSettingsView: Hello(),
  )
}
