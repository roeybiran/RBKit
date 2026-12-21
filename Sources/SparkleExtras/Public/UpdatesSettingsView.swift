import ComposableArchitecture
import SwiftUI

public struct UpdatesSettingsView: View {

  // MARK: Lifecycle

  public init() { }

  // MARK: Public

  public var body: some View {
    @Bindable var store = store
    LabeledContent {
      actionControls
    } label: {
      VStack(alignment: .leading, spacing: 4) {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
          Text("Software Updates")
          if let detailLink = store.detailLink {
            Link(detailLink.title, destination: detailLink.url)
              .font(.callout)
              .transition(.opacity)
          }
        }
        Text(store.statusText)
          .font(.callout)
          .monospacedDigit()
          .foregroundStyle(.secondary)
          .lineLimit(1)
          .truncationMode(.tail)
          .help(store.statusText)
          .contentTransition(.numericText())
      }
    }
    .animation(.smooth(duration: 0.25), value: store.updateState)
    .alert($store.scope(state: \.alert, action: \.alert))
    .task {
      await store.send(.task).finish()
    }
  }

  // MARK: Private

  @State private var store = Store(initialState: UpdatesSettingsFeature.State()) {
    UpdatesSettingsFeature()
  }

  private var actionControls: some View {
    HStack(spacing: 8) {
      progressView
      primaryButton
    }
  }

  @ViewBuilder
  private var primaryButton: some View {
    if store.isPrimaryButtonProminent {
      Button(store.primaryButtonTitle) {
        store.send(.primaryButtonTapped)
      }
      .buttonStyle(.borderedProminent)
      .disabled(store.isPrimaryButtonDisabled)
    } else {
      Button(store.primaryButtonTitle) {
        store.send(.primaryButtonTapped)
      }
      .disabled(store.isPrimaryButtonDisabled)
    }
  }

  @ViewBuilder
  private var progressView: some View {
    switch store.progressStyle {
    case .none:
      EmptyView()

    case .indeterminate:
      ProgressView()
        .progressViewStyle(.circular)
        .controlSize(.small)
        .transition(.opacity)

    case .determinate(let value):
      ProgressView(value: value)
        .progressViewStyle(.circular)
        .controlSize(.small)
        .transition(.opacity)
    }
  }

}

#Preview("Idle") {
  withDependencies {
    $0.sparkleClient.updates = { AsyncStream { $0.yield(.idle)
      $0.finish()
    } }
    $0.sparkleClient.lastUpdateCheckDate = { Date() }
  } operation: {
    Form {
      Section("Updates") {
        UpdatesSettingsView()
      }
    }
    .formStyle(.grouped)
  }
}

#Preview("Available") {
  let info = UpdateInfo(version: "2.1.0", releaseNotesURL: URL(string: "https://example.com/notes"))
  return withDependencies {
    $0.sparkleClient.updates = { AsyncStream { $0.yield(.available(info))
      $0.finish()
    } }
    $0.sparkleClient.lastUpdateCheckDate = { nil }
  } operation: {
    Form {
      Section("Updates") {
        UpdatesSettingsView()
      }
    }
    .formStyle(.grouped)
  }
}

#Preview("Downloading") {
  let state = UpdateState.downloading(
    info: UpdateInfo(version: "2.1.0"),
    receivedBytes: 6_500_000,
    expectedBytes: 10_000_000,
    isCancellable: true,
  )
  return withDependencies {
    $0.sparkleClient.updates = { AsyncStream { $0.yield(state)
      $0.finish()
    } }
    $0.sparkleClient.lastUpdateCheckDate = { nil }
  } operation: {
    Form {
      Section("Updates") {
        UpdatesSettingsView()
      }
    }
    .formStyle(.grouped)
  }
}

#Preview("Ready to Install") {
  let info = UpdateInfo(version: "2.1.0")
  return withDependencies {
    $0.sparkleClient.updates = { AsyncStream { $0.yield(.readyToInstall(info))
      $0.finish()
    } }
    $0.sparkleClient.lastUpdateCheckDate = { nil }
  } operation: {
    Form {
      Section("Updates") {
        UpdatesSettingsView()
      }
    }
    .formStyle(.grouped)
  }
}
