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
  let showsPreferredScreenSetting: Bool
  let showsInputSourceSetting: Bool
  let analyticsAppID: String?
  let leadingGeneralSettingsView: GeneralSettingsContent?

  var body: some View {
    Form {
      if let leadingGeneralSettingsView {
        leadingGeneralSettingsView
      }
      Section("App") {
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
      if showsPreferredScreenSetting || showsInputSourceSetting {
        Section("Advanced") {
          if showsPreferredScreenSetting {
            PreferredScreenSettingView()
          }
          if showsInputSourceSetting {
            InputSourcePickerView()
          }
        }
      }
      if let analyticsAppID {
        Section("Privacy") {
          AnalyticsCheckbox(appID: analyticsAppID)
        }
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
    statusItem: NSStatusItem(),
    permissions: [],
    showsPreferredScreenSetting: true,
    showsInputSourceSetting: true,
    analyticsAppID: "telemetry-app",
    leadingGeneralSettingsView: Hello(),
  )
}
