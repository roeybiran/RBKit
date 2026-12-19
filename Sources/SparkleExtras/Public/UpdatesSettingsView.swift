import ComposableArchitecture
import SwiftUI

public struct UpdatesSettingsView: View {

  // MARK: Lifecycle

  public init() { }

  // MARK: Public

  public var body: some View {
    LabeledContent {
      actionControls
    } label: {
      VStack(alignment: .leading, spacing: 4) {
        Text("Software Updates")
        Text(store.statusText)
          .font(.callout)
          .foregroundStyle(store.isError ? .red : .secondary)
          .fixedSize(horizontal: false, vertical: true)
          .contentTransition(.numericText())
          .transition(.opacity.combined(with: .offset(y: 3)))
        if let detailLink = store.detailLink {
          Link(detailLink.title, destination: detailLink.url)
            .font(.callout)
            .transition(.opacity.combined(with: .offset(y: 3)))
        }
        progressView
      }
      .animation(.smooth(duration: 0.25), value: store.updateState)
    }
    .animation(.smooth(duration: 0.25), value: store.updateState)
    .task {
      await store.send(.task).finish()
    }
  }

  // MARK: Private

  @State private var store = Store(initialState: UpdatesSettingsFeature.State()) {
    UpdatesSettingsFeature()
  }

  @ViewBuilder
  private var actionControls: some View {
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
        .progressViewStyle(.linear)
        .controlSize(.small)

    case .determinate(let value):
      ProgressView(value: value)
        .progressViewStyle(.linear)
        .controlSize(.small)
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
