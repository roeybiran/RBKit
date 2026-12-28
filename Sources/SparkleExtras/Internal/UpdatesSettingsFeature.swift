import ComposableArchitecture
import Foundation
import RBKit

@Reducer
struct UpdatesSettingsFeature {

  // MARK: Internal

  enum ProgressStyle: Equatable {
    case none
    case indeterminate
    case determinate(Double)
  }

  enum PrimaryAction: Equatable {
    case check
    case downloadAndInstall
    case cancel
    case installAndRelaunch
    case retry
  }

  enum DetailAccessory: Equatable {
    case popover(title: String?, html: String, url: URL?)
    case link(title: String, url: URL)
  }

  @ObservableState
  struct State: Equatable {
    var updateState = UpdateState.idle
    var lastUpdateCheckDate: Date?
    var currentVersion = "Unknown"
    var isReleaseNotesPresented = false
    @Presents var alert: AlertState<Action.Alert>?

    var statusText: String {
      switch updateState {
      case .idle, .error:
        if let lastUpdateCheckDate {
          return "Last checked \(lastUpdateCheckDate.formatted(date: .abbreviated, time: .shortened))"
        }
        return "Version \(currentVersion)"

      case .checking:
        return "Checking for updates…"

      case .upToDate:
        return "You're up to date — Version \(currentVersion)"

      case .available(let info):
        return "Version \(info.version) is available"

      case .downloading(let info, let receivedBytes, let expectedBytes, _):
        let target = info.map { "Version \($0.version)" } ?? "update"
        if let expectedBytes, expectedBytes > 0 {
          let fraction = min(Double(receivedBytes) / Double(expectedBytes), 1)
          return "Downloading \(target) — \(Int(fraction * 100))%"
        }
        return "Downloading \(target)…"

      case .extracting(let info, let progress):
        let target = info.map { "Version \($0.version)" } ?? "update"
        if let progress {
          return "Preparing \(target) — \(Int(progress * 100))%"
        }
        return "Preparing \(target)…"

      case .readyToInstall(let info):
        return "Version \(info.version) is ready to install"

      case .installing:
        return "Installing update…"

      case .informationOnly(let info):
        return "Version \(info.version) is available"
      }
    }

    var progressStyle: ProgressStyle {
      switch updateState {
      case .checking, .installing:
        .indeterminate

      case .downloading(_, let receivedBytes, let expectedBytes, _):
        if let expectedBytes, expectedBytes > 0 {
          .determinate(min(Double(receivedBytes) / Double(expectedBytes), 1))
        } else {
          .indeterminate
        }

      case .extracting(_, let progress):
        if let progress {
          .determinate(progress)
        } else {
          .indeterminate
        }

      case .idle, .upToDate, .available, .readyToInstall, .informationOnly, .error:
        .none
      }
    }

    var primaryAction: PrimaryAction? {
      switch updateState {
      case .idle, .upToDate, .informationOnly:
        .check
      case .checking:
        .cancel
      case .available:
        .downloadAndInstall
      case .downloading(_, _, _, let isCancellable):
        isCancellable ? .cancel : nil
      case .extracting, .installing:
        nil
      case .readyToInstall:
        .installAndRelaunch
      case .error:
        .retry
      }
    }

    var primaryButtonTitle: String {
      switch updateState {
      case .idle, .upToDate, .informationOnly, .error:
        "Check for Updates"
      case .checking:
        "Cancel"
      case .available:
        "Download & Install"
      case .downloading(_, _, _, let isCancellable):
        isCancellable ? "Cancel" : "Downloading…"
      case .extracting:
        "Preparing…"
      case .readyToInstall:
        "Install and Relaunch"
      case .installing:
        "Installing…"
      }
    }

    var isPrimaryButtonDisabled: Bool {
      primaryAction == nil
    }

    var isPrimaryButtonProminent: Bool {
      primaryAction == .downloadAndInstall || primaryAction == .installAndRelaunch
    }

    var detailAccessory: DetailAccessory? {
      if let info = updateState.updateInfo, let html = info.releaseNotes {
        return .popover(
          title: info.version.isEmpty ? nil : "Version \(info.version)",
          html: html,
          url: info.releaseNotesURL ?? info.infoURL,
        )
      }
      switch updateState {
      case .informationOnly(let info):
        return (info.infoURL ?? info.releaseNotesURL).map { .link(title: "Learn More", url: $0) }
      case .available(let info), .readyToInstall(let info):
        return (info.releaseNotesURL ?? info.infoURL).map { .link(title: "Release Notes", url: $0) }
      default:
        return nil
      }
    }

    static func formatVersion(bundleClient: BundleClient) -> String {
      let bundle = bundleClient.main()
      let shortVersion = bundleClient.object(inBundle: bundle, forInfoDictionaryKey: "CFBundleShortVersionString") as? String
      let buildVersion = bundleClient.object(inBundle: bundle, forInfoDictionaryKey: kCFBundleVersionKey as String) as? String
      switch (shortVersion, buildVersion) {
      case (let shortVersion?, let buildVersion?) where shortVersion != buildVersion:
        return "\(shortVersion) (\(buildVersion))"
      case (let shortVersion?, _):
        return shortVersion
      case (_, let buildVersion?):
        return buildVersion
      default:
        return "Unknown"
      }
    }

  }

  enum Action: Equatable {
    case task
    case updateStateChanged(UpdateState, lastUpdateCheckDate: Date?)
    case primaryButtonTapped
    case releaseNotesPopoverChanged(Bool)
    case alert(PresentationAction<Alert>)

    @CasePathable
    enum Alert: Equatable {
      case retry
    }
  }

  var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case .task:
        state.currentVersion = State.formatVersion(bundleClient: bundleClient)
        return .run { send in
          let updates = await sparkleClient.updates()
          for await updateState in updates {
            let lastChecked = await sparkleClient.lastUpdateCheckDate()
            await send(.updateStateChanged(updateState, lastUpdateCheckDate: lastChecked))
          }
        }

      case .updateStateChanged(let updateState, let lastUpdateCheckDate):
        state.updateState = updateState
        state.lastUpdateCheckDate = lastUpdateCheckDate
        switch state.detailAccessory {
        case .popover:
          break
        case .link, nil:
          state.isReleaseNotesPresented = false
        }
        if case .error(let message) = updateState {
          state.alert = AlertState {
            TextState("Update Error")
          } actions: {
            ButtonState(action: .retry) {
              TextState("Try Again")
            }
            ButtonState(role: .cancel) {
              TextState("OK")
            }
          } message: {
            TextState(message)
          }
        }
        return .none

      case .primaryButtonTapped:
        guard let primaryAction = state.primaryAction else { return .none }
        return .run { _ in
          await MainActor.run {
            switch primaryAction {
            case .check, .retry:
              sparkleClient.checkForUpdates()
            case .downloadAndInstall:
              sparkleClient.downloadAndInstall()
            case .cancel:
              sparkleClient.cancel()
            case .installAndRelaunch:
              sparkleClient.installAndRelaunch()
            }
          }
        }

      case .releaseNotesPopoverChanged(let isPresented):
        state.isReleaseNotesPresented = isPresented
        return .none

      case .alert(.presented(.retry)):
        return .run { _ in
          await MainActor.run {
            sparkleClient.checkForUpdates()
          }
        }

      case .alert:
        return .none
      }
    }
    .ifLet(\.$alert, action: \.alert)
  }

  // MARK: Private

  @Dependency(\.bundleClient) private var bundleClient
  @Dependency(\.sparkleClient) private var sparkleClient
}
