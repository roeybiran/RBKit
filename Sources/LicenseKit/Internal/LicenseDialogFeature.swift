import ComposableArchitecture
import Foundation
import RBKit
import SwiftUI

// MARK: - LicenseFeature

@Reducer
struct LicenseDialogFeature {

  // MARK: Internal

  @ObservableState
  struct State: Equatable {
    var licenseKey = ""
    var status = LicenseStatus.unlicensed()
    var isSubmitting = false
    var notificationText = ""
    @Presents var alert: AlertState<Action.Alert>?

    var popoverShown: Bool {
      !notificationText.isEmpty
    }

    var isChecking: Bool {
      status == .checking
    }

    var isBusy: Bool {
      isChecking || isSubmitting
    }

    var isLicensed: Bool {
      if case .licensed = status { true } else { false }
    }

    var isFormDisabled: Bool {
      isBusy || isLicensed
    }

    var color: Color {
      isLicensed ? .green : .red
    }

    var statusText: String {
      switch status {
      case .checking: "Checking…"
      case .licensed: "Licensed"
      case .unlicensed: "Unlicensed"
      }
    }

    var symbolName: String {
      isLicensed ? "checkmark.seal.fill" : "xmark.seal.fill"
    }
  }

  enum Action: Equatable {
    case task
    case licenseStatusChanged(LicenseStatus)
    case setLicenseKey(value: String)
    case submitButtonClicked
    case activationResponse(response: Result<String, StoreError>)
    case deactivateOtherMacsButtonClicked
    case deactivateOtherMacsFailed(error: StoreError)
    case alert(PresentationAction<Alert>)
    case messageDismissed(Bool)
    case purchaseButtonClicked

    @CasePathable
    enum Alert: Equatable {
      case confirmDeactivateOtherMacs
    }

  }

  let productID: String
  let purchaseURL: URL

  var body: some Reducer<State, Action> {
    Reduce { state, action in
      switch action {
      case .task:
        return .run { send in
          let updates = await licenseManagerClient.updates()
          for await status in updates {
            await send(.licenseStatusChanged(status))
          }
        }

      case .licenseStatusChanged(let status):
        state.status = status
        switch status {
        case .checking:
          break

        case .licensed(let key):
          state.licenseKey = key
          state.notificationText = ""

        case .unlicensed(let key, let error):
          state.licenseKey = key ?? ""
          state.notificationText = error.map { "\(DialogError.licenseManager($0))" } ?? ""
        }

      case .setLicenseKey(let value):
        state.licenseKey = value.uppercased().trimmingCharacters(in: .whitespacesAndNewlines)

      case .submitButtonClicked:
        if state.licenseKey.isEmpty {
          state.notificationText = "\(DialogError.licenseEmpty)"
          state.isSubmitting = false
        } else {
          state.notificationText = ""
          state.isSubmitting = true

          return .run { [key = state.licenseKey] send in
            do {
              try await licenseManagerClient.activate(productID: productID, key: key)
              await send(.activationResponse(response: .success(key)))
            } catch let error as StoreError {
              await send(.activationResponse(response: .failure(error)))
            } catch {
              await send(.activationResponse(response: .failure(.unknown)))
            }
          }
        }

      case .activationResponse(let result):
        state.isSubmitting = false
        switch result {
        case .success(let key):
          state.status = .licensed(key: key)
          state.notificationText = ""

        case .failure(let error):
          state.status = .unlicensed(key: state.licenseKey, error: error)
          state.notificationText = "\(DialogError.licenseManager(error))"
          debugLog("\(error)")
        }

      case .deactivateOtherMacsButtonClicked:
        guard !state.licenseKey.isEmpty else {
          state.notificationText = "\(DialogError.licenseEmpty)"
          return .none
        }
        state.alert = AlertState {
          TextState("Deactivate Other Macs?")
        } actions: {
          ButtonState(role: .destructive, action: .confirmDeactivateOtherMacs) {
            TextState("Deactivate Other Macs")
          }
          ButtonState(role: .cancel) {
            TextState("Cancel")
          }
        } message: {
          TextState(
            "Use this if you lost, sold or replaced a Mac. This Mac is licensed, and every other Mac using this license stops being licensed the next time the app starts on it. You can activate any Mac again later by entering the license key."
          )
        }

      case .alert(.presented(.confirmDeactivateOtherMacs)):
        state.notificationText = ""
        state.isSubmitting = true
        return .run { [key = state.licenseKey] send in
          do {
            try await licenseManagerClient.deactivateOtherMacs(productID: productID, key: key)
            await send(.activationResponse(response: .success(key)))
          } catch let error as StoreError {
            await send(.deactivateOtherMacsFailed(error: error))
          } catch {
            await send(.deactivateOtherMacsFailed(error: .unknown))
          }
        }

      case .alert:
        break

      case .deactivateOtherMacsFailed(let error):
        // Leave the licensed state alone: a failed deactivation doesn't invalidate this Mac's license.
        state.isSubmitting = false
        state.notificationText = "\(DialogError.licenseManager(error))"
        debugLog("\(error)")

      case .messageDismissed:
        state.notificationText = ""

      case .purchaseButtonClicked:
        _ = nsWorkspaceClient.open(url: purchaseURL)
      }

      return .none
    }
    .ifLet(\.$alert, action: \.alert)
  }

  // MARK: Private

  @Dependency(\.licenseManagerClient) private var licenseManagerClient
  @Dependency(\.nsWorkspaceClient) private var nsWorkspaceClient
}
