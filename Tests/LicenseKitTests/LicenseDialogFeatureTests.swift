import ComposableArchitecture
import Foundation
import Testing

@testable import LicenseKit

@MainActor
struct LicenseDialogFeatureTests {

  // MARK: Internal

  nonisolated static let errors: [(Error, DialogError)] = [
    (
      StoreError.invalidLicense,
      DialogError.licenseManager(.invalidLicense),
    ),
    (
      StoreError.revoked,
      DialogError.licenseManager(.revoked),
    ),
    (
      StoreError.machineLimit,
      DialogError.licenseManager(.machineLimit),
    ),
    (
      StoreError.deactivated,
      DialogError.licenseManager(.deactivated),
    ),
    (
      StoreError.unavailable,
      DialogError.licenseManager(.unavailable),
    ),
    (
      StoreError.network(URLError(.unknown)),
      DialogError.licenseManager(.network(URLError(.unknown))),
    ),
    (
      StoreError.unknown,
      DialogError.licenseManager(.unknown),
    ),
    (
      URLError(.unknown),
      DialogError.licenseManager(.unknown),
    ),
  ]

  @Test
  func `task, with licensed status, should load the license`() async {
    let store = TestStore(initialState: LicenseDialogFeature.State()) {
      LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
    } withDependencies: {
      $0.licenseManagerClient.updates = {
        AsyncStream {
          $0.yield(.licensed(key: "foo-bar"))
          $0.finish()
        }
      }
    }

    await store.send(.task)
    await store.receive(.licenseStatusChanged(.licensed(key: "foo-bar"))) {
      $0.status = .licensed(key: "foo-bar")
      $0.licenseKey = "foo-bar"
    }
  }

  @Test
  func `task, with unlicensed status, should clear the license`() async {
    let store = TestStore(
      initialState: LicenseDialogFeature.State(
        licenseKey: "foo",
        status: .licensed(key: "foo"),
      )
    ) {
      LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
    } withDependencies: {
      $0.licenseManagerClient.updates = {
        AsyncStream {
          $0.yield(.unlicensed())
          $0.finish()
        }
      }
    }

    await store.send(.task)
    await store.receive(.licenseStatusChanged(.unlicensed())) {
      $0.status = .unlicensed()
      $0.licenseKey = ""
    }
  }

  @Test
  func `task, with unlicensed status containing key and error, should show both`() async {
    let store = TestStore(initialState: LicenseDialogFeature.State()) {
      LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
    } withDependencies: {
      $0.licenseManagerClient.updates = {
        AsyncStream {
          $0.yield(.unlicensed(key: "OLD-KEY", error: .machineLimit))
          $0.finish()
        }
      }
    }

    await store.send(.task)
    await store.receive(.licenseStatusChanged(.unlicensed(key: "OLD-KEY", error: .machineLimit))) {
      $0.status = .unlicensed(key: "OLD-KEY", error: .machineLimit)
      $0.licenseKey = "OLD-KEY"
      $0.notificationText = "\(DialogError.licenseManager(.machineLimit))"
    }
  }

  @Test
  func `task, when a background refresh is checking then activates, should disable while checking then show licensed`() async {
    let (stream, continuation) = AsyncStream.makeStream(of: LicenseStatus.self)
    let store = TestStore(initialState: LicenseDialogFeature.State()) {
      LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
    } withDependencies: {
      $0.licenseManagerClient.updates = { stream }
    }

    let task = await store.send(.task)
    continuation.yield(.checking)
    await store.receive(.licenseStatusChanged(.checking)) {
      $0.status = .checking
    }

    continuation.yield(.licensed(key: "OLD-KEY"))
    await store.receive(.licenseStatusChanged(.licensed(key: "OLD-KEY"))) {
      $0.status = .licensed(key: "OLD-KEY")
      $0.licenseKey = "OLD-KEY"
    }

    continuation.finish()
    await task.finish()
  }

  @Test
  func `task, when a background refresh deactivates a license, should show the key and error`() async {
    let (stream, continuation) = AsyncStream.makeStream(of: LicenseStatus.self)
    let store = TestStore(initialState: LicenseDialogFeature.State()) {
      LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
    } withDependencies: {
      $0.licenseManagerClient.updates = { stream }
    }

    let task = await store.send(.task)
    continuation.yield(.licensed(key: "OLD-KEY"))
    await store.receive(.licenseStatusChanged(.licensed(key: "OLD-KEY"))) {
      $0.status = .licensed(key: "OLD-KEY")
      $0.licenseKey = "OLD-KEY"
    }

    continuation.yield(.unlicensed(key: "OLD-KEY", error: .deactivated))
    await store.receive(.licenseStatusChanged(.unlicensed(key: "OLD-KEY", error: .deactivated))) {
      $0.status = .unlicensed(key: "OLD-KEY", error: .deactivated)
      $0.licenseKey = "OLD-KEY"
      $0.notificationText = "\(DialogError.licenseManager(.deactivated))"
    }

    continuation.finish()
    await task.finish()
  }

  @Test
  func `setLicenseKey(value:), should trim whitespace and uppercase the key`() async {
    let store = TestStore(initialState: LicenseDialogFeature.State()) {
      LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
    }

    await store.send(.setLicenseKey(value: " foo-bar ")) {
      $0.licenseKey = "FOO-BAR"
    }
  }

  @Test
  func `submitButtonClicked, with empty license, should show the empty-license message`() async {
    let store = TestStore(initialState: LicenseDialogFeature.State()) {
      LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
    }

    await store.send(.setLicenseKey(value: " "))
    await store.send(.submitButtonClicked) {
      $0.notificationText = "\(DialogError.licenseEmpty)"
    }
  }

  @Test
  func `submitButtonClicked, with valid license, should submit and activate`() async {
    await confirmation { c in
      let store = TestStore(
        initialState: LicenseDialogFeature.State(
          licenseKey: "FOO-BAR",
          notificationText: "error",
        )
      ) {
        LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
      } withDependencies: { d in
        d.licenseManagerClient.activate = { id, key in
          #expect(id == mockProductId)
          #expect(key == "FOO-BAR")
          c()
        }
      }

      await store.send(.submitButtonClicked) {
        $0.notificationText = ""
        $0.isSubmitting = true
      }

      await store.receive(.activationResponse(response: .success("FOO-BAR"))) {
        $0.isSubmitting = false
        $0.status = .licensed(key: "FOO-BAR")
      }
    }
  }

  @Test(arguments: errors)
  func `submitButtonClicked, with error, should show the mapped dialog error`(errorTuple: (Error, DialogError)) async {
    let store = TestStore(
      initialState: LicenseDialogFeature.State(
        licenseKey: "FOO-BAR",
        notificationText: "error",
      )
    ) {
      LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
    } withDependencies: { d in
      d.licenseManagerClient.activate = { _, _ in
        throw errorTuple.0
      }
    }

    await store.send(.submitButtonClicked) {
      $0.notificationText = ""
      $0.isSubmitting = true
    }

    await store.receive(\.activationResponse) {
      let storeError = errorTuple.0 as? StoreError ?? .unknown
      $0.status = .unlicensed(key: "FOO-BAR", error: storeError)
      $0.notificationText = "\(errorTuple.1)"
      $0.isSubmitting = false
    }
  }

  @Test
  func `deactivateOtherMacsButtonClicked, should ask for confirmation`() async {
    let store = TestStore(
      initialState: LicenseDialogFeature.State(
        licenseKey: "FOO-BAR",
        status: .licensed(key: "FOO-BAR"),
      )
    ) {
      LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
    }

    await store.send(.deactivateOtherMacsButtonClicked) {
      $0.alert = AlertState {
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
    }
  }

  @Test
  func `confirming deactivate other Macs, on success, should license this Mac`() async {
    await confirmation { c in
      let store = TestStore(
        initialState: LicenseDialogFeature.State(
          licenseKey: "FOO-BAR",
          alert: AlertState { TextState("") },
        )
      ) {
        LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
      } withDependencies: {
        $0.licenseManagerClient.deactivateOtherMacs = { id, key in
          #expect(id == mockProductId)
          #expect(key == "FOO-BAR")
          c()
        }
      }

      await store.send(.alert(.presented(.confirmDeactivateOtherMacs))) {
        $0.alert = nil
        $0.isSubmitting = true
      }
      await store.receive(.activationResponse(response: .success("FOO-BAR"))) {
        $0.isSubmitting = false
        $0.status = .licensed(key: "FOO-BAR")
      }
    }
  }

  @Test
  func `confirming deactivate other Macs, on failure, should keep the licensed state and show the error`() async {
    let store = TestStore(
      initialState: LicenseDialogFeature.State(
        licenseKey: "FOO-BAR",
        status: .licensed(key: "FOO-BAR"),
        alert: AlertState { TextState("") },
      )
    ) {
      LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
    } withDependencies: {
      $0.licenseManagerClient.deactivateOtherMacs = { _, _ in throw StoreError.unavailable }
    }

    await store.send(.alert(.presented(.confirmDeactivateOtherMacs))) {
      $0.alert = nil
      $0.isSubmitting = true
    }
    await store.receive(.deactivateOtherMacsFailed(error: .unavailable)) {
      $0.isSubmitting = false
      $0.notificationText = "\(DialogError.licenseManager(.unavailable))"
    }
  }

  @Test
  func `deactivateOtherMacsButtonClicked, without a license key, should ask for one instead`() async {
    let store = TestStore(initialState: LicenseDialogFeature.State()) {
      LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
    }

    await store.send(.deactivateOtherMacsButtonClicked) {
      $0.notificationText = "\(DialogError.licenseEmpty)"
    }
  }

  @Test
  func `purchaseButtonClicked, should open the purchase URL`() async {
    await confirmation { c in
      let store = TestStore(
        initialState: LicenseDialogFeature.State()
      ) {
        LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
      } withDependencies: {
        $0.nsWorkspaceClient.open = { @Sendable in
          #expect($0 == mockPurchaseURL)
          c()
          return true
        }
      }

      await store.send(.purchaseButtonClicked)
    }
  }

  @Test
  func `messageDismissed(_:), should clear the notification text`() async {
    let store = TestStore(
      initialState: LicenseDialogFeature.State(notificationText: "foo!")
    ) {
      LicenseDialogFeature(productID: mockProductId, purchaseURL: mockPurchaseURL)
    }

    await store.send(.messageDismissed(Bool.random())) {
      $0.notificationText = ""
    }
  }

  @Test
  func `popoverShown, with empty notification text, should be false`() {
    let sut = LicenseDialogFeature.State()
    #expect(sut.popoverShown == false)
  }

  @Test
  func `popoverShown, with notification text, should be true`() {
    let sut = LicenseDialogFeature.State(notificationText: "Test message")
    #expect(sut.popoverShown == true)
  }

  @Test
  func `isFormDisabled, with initial state, should be false`() {
    let sut = LicenseDialogFeature.State()
    #expect(sut.isFormDisabled == false)
  }

  @Test
  func `isFormDisabled, with licensed state, should be true`() {
    let sut = LicenseDialogFeature.State(status: .licensed(key: "FOO-BAR"))
    #expect(sut.isFormDisabled == true)
  }

  @Test
  func `isFormDisabled, with checking state, should be true`() {
    let sut = LicenseDialogFeature.State(status: .checking)
    #expect(sut.isFormDisabled == true)
  }

  @Test
  func `isFormDisabled, with submitting state, should be true`() {
    let sut = LicenseDialogFeature.State(isSubmitting: true)
    #expect(sut.isFormDisabled == true)
  }

  @Test
  func `statusText, with checking state, should be Checking`() {
    let sut = LicenseDialogFeature.State(status: .checking)
    #expect(sut.statusText == "Checking…")
  }

  @Test
  func `color with initial`() {
    let sut = LicenseDialogFeature.State()
    #expect(sut.color == .red)
  }

  @Test
  func `color with licensed`() {
    let sut = LicenseDialogFeature.State(status: .licensed(key: "FOO-BAR"))
    #expect(sut.color == .green)
  }

  @Test
  func `statusText, with initial state, should be Unlicensed`() {
    let sut = LicenseDialogFeature.State()
    #expect(sut.statusText == "Unlicensed")
  }

  @Test
  func `statusText, with licensed state, should be Licensed`() {
    let sut = LicenseDialogFeature.State(status: .licensed(key: "FOO-BAR"))
    #expect(sut.statusText == "Licensed")
  }

  @Test
  func `symbolName, with initial state, should use the xmark seal`() {
    let sut = LicenseDialogFeature.State()
    #expect(sut.symbolName == "xmark.seal.fill")
  }

  @Test
  func `symbolName, with licensed state, should use the checkmark seal`() {
    let sut = LicenseDialogFeature.State(status: .licensed(key: "FOO-BAR"))
    #expect(sut.symbolName == "checkmark.seal.fill")
  }

  // MARK: Private

  private let mockProductId = "MOCK_PRODUCT_ID"
  private let mockPurchaseURL = URL(string: "https://apple.com")!

}
