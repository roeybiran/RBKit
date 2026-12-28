import AppKit
import ComposableArchitecture
import Dependencies
import RBKit
import SwiftUI
import WebKit

// MARK: - UpdatesSettingsView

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
          switch store.detailAccessory {
          case .popover(let title, let html, let url):
            Button("Release Notes") {
              store.send(.releaseNotesPopoverChanged(true))
            }
            .buttonStyle(.link)
            .font(.callout)
            .transition(.opacity)
            .popover(
              isPresented: $store.isReleaseNotesPresented.sending(\.releaseNotesPopoverChanged)
            ) {
              VStack(alignment: .leading, spacing: .RELEASE_NOTES_POPOVER_SPACING) {
                if let title {
                  Text(title)
                    .font(.headline)
                }

                if #available(macOS 26.0, *) {
                  NativeReleaseNotesWebView(html: html, baseURL: url)
                    .frame(height: .RELEASE_NOTES_POPOVER_HEIGHT)
                } else {
                  LegacyReleaseNotesWebView(html: html, baseURL: url)
                    .frame(height: .RELEASE_NOTES_POPOVER_HEIGHT)
                }

                if let url {
                  HStack {
                    Spacer()
                    Link("Open in Browser", destination: url)
                      .font(.callout)
                  }
                }
              }
              .padding(.RELEASE_NOTES_POPOVER_PADDING)
              .frame(width: .RELEASE_NOTES_POPOVER_WIDTH)
            }

          case .link(let title, let url):
            Link(title, destination: url)
              .font(.callout)
              .transition(.opacity)

          case nil:
            EmptyView()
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

// MARK: - NativeReleaseNotesWebView

@available(macOS 26.0, *)
private struct NativeReleaseNotesWebView: View {

  // MARK: Internal

  let html: String
  let baseURL: URL?

  var body: some View {
    WebView(page)
      .webViewContentBackground(.hidden)
      .task(id: html) {
        page.load(html: .RELEASE_NOTES_DEFAULT_STYLE + html, baseURL: baseURL ?? URL(string: "about:blank")!)
      }
  }

  // MARK: Private

  private struct ExternalLinkNavigationDecider: WebPage.NavigationDeciding {
    func decidePolicy(
      for action: WebPage.NavigationAction,
      preferences _: inout WebPage.NavigationPreferences,
    ) async -> WKNavigationActionPolicy {
      if action.navigationType == .linkActivated, let url = action.request.url {
        @Dependency(\.nsWorkspaceClient) var nsWorkspaceClient
        _ = nsWorkspaceClient.open(url: url)
        return .cancel
      }
      return .allow
    }
  }

  @State private var page: WebPage = {
    var configuration = WebPage.Configuration()
    configuration.defaultNavigationPreferences.allowsContentJavaScript = false
    return WebPage(configuration: configuration, navigationDecider: ExternalLinkNavigationDecider())
  }()
}

// MARK: - LegacyReleaseNotesWebView

private struct LegacyReleaseNotesWebView: NSViewRepresentable {

  final class Coordinator: NSObject, WKNavigationDelegate {
    var lastLoadedHTML: String?

    func webView(
      _: WKWebView,
      decidePolicyFor navigationAction: WKNavigationAction,
      decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void,
    ) {
      if navigationAction.navigationType == .linkActivated, let url = navigationAction.request.url {
        @Dependency(\.nsWorkspaceClient) var nsWorkspaceClient
        _ = nsWorkspaceClient.open(url: url)
        decisionHandler(.cancel)
        return
      }
      decisionHandler(.allow)
    }
  }

  let html: String
  let baseURL: URL?

  func makeCoordinator() -> Coordinator {
    Coordinator()
  }

  func makeNSView(context: Context) -> WKWebView {
    let configuration = WKWebViewConfiguration()
    configuration.defaultWebpagePreferences.allowsContentJavaScript = false
    let webView = WKWebView(frame: .zero, configuration: configuration)
    webView.navigationDelegate = context.coordinator
    webView.setValue(false, forKey: "drawsBackground")
    return webView
  }

  func updateNSView(_ webView: WKWebView, context: Context) {
    guard context.coordinator.lastLoadedHTML != html else { return }
    context.coordinator.lastLoadedHTML = html
    webView.loadHTMLString(.RELEASE_NOTES_DEFAULT_STYLE + html, baseURL: baseURL)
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
  let info = UpdateInfo(
    version: "2.1.0",
    releaseNotes: "<ul><li>Added macOS 27.3 support</li><li>Improved performance and reliability</li></ul>",
    releaseNotesURL: URL(string: "https://example.com/notes"),
  )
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
