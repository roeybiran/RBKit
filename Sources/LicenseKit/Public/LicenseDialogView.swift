import ComposableArchitecture
import SwiftUI

public struct LicenseDialogView: View {

  // MARK: Lifecycle

  init(store: StoreOf<LicenseDialogFeature>) {
    self.store = store
  }

  public init(productID: String, purchaseURL: URL) {
    store = StoreOf<LicenseDialogFeature>(
      initialState: LicenseDialogFeature.State()
    ) {
      LicenseDialogFeature(productID: productID, purchaseURL: purchaseURL)
    }
  }

  // MARK: Public

  public var body: some View {
    Form {
      Section {
        LabeledContent("Status") {
          Label {
            Text(store.statusText)
          } icon: {
            if store.isBusy {
              ProgressView()
                .controlSize(.small)
            } else {
              Image(systemName: store.symbolName)
                .foregroundStyle(store.color)
            }
          }
        }
        TextField(text: $store.licenseKey.sending(\.setLicenseKey)) {
          Text("License key")
        }
        .disabled(store.isFormDisabled)
        .popover(isPresented: $store.popoverShown.sending(\.messageDismissed)) {
          Text(store.notificationText).padding()
        }
        HStack {
          Button("Deactivate Other Macs…") {
            store.send(.deactivateOtherMacsButtonClicked)
          }
          .controlSize(.small)
          .disabled(store.isBusy)
          .help("Use this if you lost, sold or replaced a Mac.")
          Spacer()
          Button("Buy \(Bundle.main.appName)…") {
            store.send(.purchaseButtonClicked)
          }
          .disabled(store.isFormDisabled)
          Button("Submit") {
            store.send(.submitButtonClicked)
          }
          .keyboardShortcut(.defaultAction)
          .disabled(store.isFormDisabled)
        }
      }
    }
    .alert($store.scope(state: \.alert, action: \.alert))
    .task {
      await store.send(.task).finish()
    }
  }

  // MARK: Internal

  @Bindable var store: StoreOf<LicenseDialogFeature>

}

#Preview("Unlicensed") {
  withDependencies { d in
    d.licenseManagerClient.updates = {
      AsyncStream { $0.yield(.unlicensed()) }
    }
    d.licenseManagerClient.activate = { _, _ in
      try? await Task.sleep(for: .seconds(2))
      throw StoreError.invalidLicense
    }
  } operation: {
    LicenseDialogView(store: Store(initialState: LicenseDialogFeature.State()) {
      LicenseDialogFeature(productID: "lclhbTXJjTBoNj6pz0inIw==", purchaseURL: .applicationDirectory)
    })
  }
}

#Preview("Licensed") {
  withDependencies { d in
    d.licenseManagerClient.updates = {
      AsyncStream { $0.yield(.licensed(key: "1A2B3C4D-5E6F7A8B-9C0D1E2F-3A4B5C6D")) }
    }
  } operation: {
    LicenseDialogView(store: Store(initialState: LicenseDialogFeature.State(licenseKey: "FOO-BAR")) {
      LicenseDialogFeature(productID: "lclhbTXJjTBoNj6pz0inIw==", purchaseURL: .applicationDirectory)
    })
    .frame(width: 480)
  }
}
