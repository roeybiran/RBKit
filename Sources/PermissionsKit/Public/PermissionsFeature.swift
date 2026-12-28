import ComposableArchitecture
import CoreGraphics
import Foundation
import RBKit

// MARK: - PermissionsFeature

@Reducer
public struct PermissionsFeature {

  // MARK: Lifecycle

  public init() { }

  // MARK: Public

  @ObservableState
  public struct State: Equatable, Sendable {

    // MARK: Public

    public func allGranted() -> Bool {
      permissions.filter(\.required).allSatisfy { $0.status == .granted }
    }

    // MARK: Internal

    var permissions = IdentifiedArrayOf<PermissionRowState>()

    var sections: [Section] {
      let requiredPermissions = permissions.filter(\.required)
      let optionalPermissions = permissions.filter { !$0.required }

      var sections = [Section]()

      if !requiredPermissions.isEmpty {
        sections.append(Section(label: "Required", permissions: requiredPermissions))
      }

      if !optionalPermissions.isEmpty {
        sections.append(Section(label: "Recommended", permissions: optionalPermissions))
      }

      return sections
    }
  }

  public enum Action {
    case onAppear
    case infoButtonClicked(Permission.ID)
    case popoverToggled(Permission.ID, Bool)
    case authorizeButtonClicked(_ id: Permission.ID)
    case appearsActiveChange(_ active: Bool)
    case pollingEnded
  }

  public var body: some Reducer<State, Action> {
    Reduce { state, action in
      switch action {
      case .onAppear:
        recheck(&state)

      case .infoButtonClicked(let id):
        state.permissions[id: id]?.isInfoPopoverShown.toggle()

      case .popoverToggled(let id, let flag):
        state.permissions[id: id]?.isInfoPopoverShown = flag

      case .authorizeButtonClicked(let id):
        guard let permission = state.permissions[id: id]?.permission else {
          break
        }
        state.permissions[id: id]?.permission.status = .inProgress

        let guideEffect = trackGuideEffect(for: permission)

        switch permission.kind {
        case .accessibility:
          if #available(macOS 27.3, *), let settingsURL = permission.settingsURL {
            _ = nsWorkspaceClient.open(url: settingsURL)
          } else {
            _ = axClient.isProcessTrusted(target: permission.target, usePrompt: true)
          }
          let target = permission.target
          return .merge(
            guideEffect,
            .poll(
              for: .seconds(1),
              until: { [axClient] in
                axClient.isProcessTrusted(target: target, usePrompt: false)
              },
              emit: .pollingEnded,
              id: cancelID,
              clock: continuousClock,
            ),
          )

        case .recording:
          let settingsURL = permission.settingsURL
          return .merge(
            guideEffect,
            .run { [cgWindowClient, nsWorkspaceClient] _ in
              let granted = cgWindowClient.requestScreenCaptureAccess()
              if #available(macOS 27.3, *), !granted, let settingsURL {
                _ = nsWorkspaceClient.open(url: settingsURL)
              }
            },
            .poll(
              for: .seconds(1),
              until: { [cgWindowClient] in
                cgWindowClient.preflightScreenCaptureAccess()
              },
              emit: .pollingEnded,
              id: cancelID,
              clock: continuousClock,
            ),
          )

        case .fullDiskAccess:
          guard let settingsURL = permission.settingsURL else {
            break
          }
          _ = nsWorkspaceClient.open(url: settingsURL)
          return .merge(
            guideEffect,
            .poll(
              for: .seconds(1),
              until: { [fileManagerClient] in
                Self.fullDiskAccessIsGranted(fileManagerClient)
              },
              emit: .pollingEnded,
              id: cancelID,
              clock: continuousClock,
            ),
          )
        }

      case .pollingEnded:
        recheck(&state)
        return .merge(
          .cancel(id: guideCancelID),
          .run { [permissionGuideClient, nsApplicationClient] _ in
            await MainActor.run {
              permissionGuideClient.hide()
              nsApplicationClient.activate(ignoringOtherApps: true)
            }
          },
        )

      case .appearsActiveChange(let isActive):
        if !isActive { break }
        recheck(&state)
        return .merge(
          .cancel(id: cancelID),
          .cancel(id: guideCancelID),
          .run { [permissionGuideClient] _ in
            await MainActor.run {
              permissionGuideClient.hide()
            }
          },
        )
      }
      return .none
    }
  }

  // MARK: Internal

  struct Section: Equatable, Identifiable {
    let label: String
    let permissions: IdentifiedArrayOf<PermissionRowState>

    var id: String {
      label
    }
  }

  let cancelID = "poll"
  let guideCancelID = "guide"

  @Dependency(\.cgWindowClient) var cgWindowClient
  @Dependency(\.axClient) var axClient
  @Dependency(\.fileManagerClient) var fileManagerClient
  @Dependency(\.nsWorkspaceClient) var nsWorkspaceClient
  @Dependency(\.nsApplicationClient) var nsApplicationClient
  @Dependency(\.screenClient) var screenClient
  @Dependency(\.bundleClient) var bundleClient
  @Dependency(\.permissionGuideClient) var permissionGuideClient
  @Dependency(\.continuousClock) var continuousClock

  // MARK: Private

  private static let systemTCCDirectory = URL(fileURLWithPath: "/Library/Application Support/com.apple.TCC")

  private static func fullDiskAccessIsGranted(_ fileManagerClient: FileManagerClient) -> Bool {
    (try? fileManagerClient.contentsOfDirectory(url: systemTCCDirectory, keys: nil, options: [])) != nil
  }

  private static func updateGuidePosition(
    panelSize: CGSize,
    nsWorkspaceClient: NSWorkspaceClient,
    cgWindowClient: CGWindowClient,
    screenClient: NSScreenClient,
    permissionGuideClient: PermissionGuideClient,
  ) async {
    guard
      let frontmost = nsWorkspaceClient.frontmostApplication(),
      frontmost.bundleIdentifier == .SYSTEM_SETTINGS_BUNDLE_IDENTIFIER
    else {
      await MainActor.run {
        permissionGuideClient.hide()
      }
      return
    }

    let settingsWindows = cgWindowClient.list(options: [.optionOnScreenOnly, .excludeDesktopElements]).filter {
      $0.ownerPID == frontmost.processIdentifier && $0.layer == 0 && $0.isOnscreen == true
    }
    guard let targetWindow = settingsWindows.max(by: {
      ($0.bounds.width * $0.bounds.height) < ($1.bounds.width * $1.bounds.height)
    }) else {
      return
    }

    let screens = screenClient.screens()
    guard let primaryScreen = screens.first(where: { $0.frame.origin == .zero }) ?? screens.first else {
      return
    }

    let appKitTargetRect = CGRect(
      x: targetWindow.bounds.origin.x,
      y: primaryScreen.frame.maxY - targetWindow.bounds.maxY,
      width: targetWindow.bounds.width,
      height: targetWindow.bounds.height,
    )

    let targetScreen = screens.first(where: { $0.frame.intersects(appKitTargetRect) }) ?? primaryScreen
    let visibleFrame = targetScreen.visibleFrame

    let leftOriginX = appKitTargetRect.minX - .GUIDE_ATTACHMENT_GAP - panelSize.width
    let rightOriginX = appKitTargetRect.maxX + .GUIDE_ATTACHMENT_GAP

    let originX: CGFloat =
      if leftOriginX >= visibleFrame.minX {
        leftOriginX
      } else if rightOriginX + panelSize.width <= visibleFrame.maxX {
        rightOriginX
      } else {
        max(visibleFrame.minX, min(leftOriginX, visibleFrame.maxX - panelSize.width))
      }

    let idealOriginY = appKitTargetRect.maxY - (appKitTargetRect.height * 0.35) - (panelSize.height * 0.5)
    let originY = max(visibleFrame.minY, min(idealOriginY, visibleFrame.maxY - panelSize.height))
    let origin = CGPoint(x: originX, y: originY)

    await MainActor.run {
      permissionGuideClient.show(at: origin)
    }
  }

  private func trackGuideEffect(for permission: Permission) -> Effect<Action> {
    .run { [
      permissionGuideClient,
      nsApplicationClient,
      nsWorkspaceClient,
      cgWindowClient,
      screenClient,
      bundleClient,
      continuousClock,
    ] _ in
      let appName = bundleClient.main().appName
      let panelSize = await MainActor.run {
        permissionGuideClient.configure(permission: permission, appName: appName) {
          permissionGuideClient.hide()
          nsApplicationClient.activate(ignoringOtherApps: true)
        }
      }

      await Self.updateGuidePosition(
        panelSize: panelSize,
        nsWorkspaceClient: nsWorkspaceClient,
        cgWindowClient: cgWindowClient,
        screenClient: screenClient,
        permissionGuideClient: permissionGuideClient,
      )

      for await _ in continuousClock.timer(interval: .milliseconds(100)) {
        await Self.updateGuidePosition(
          panelSize: panelSize,
          nsWorkspaceClient: nsWorkspaceClient,
          cgWindowClient: cgWindowClient,
          screenClient: screenClient,
          permissionGuideClient: permissionGuideClient,
        )
      }
    }
    .cancellable(id: guideCancelID, cancelInFlight: true)
  }

  private func recheck(_ state: inout State) {
    for i in 0 ..< state.permissions.count {
      switch state.permissions[i].kind {
      case .accessibility:
        let target = state.permissions[i].target
        let granted = axClient.isProcessTrusted(target: target, usePrompt: false)
        if granted {
          state.permissions[i].permission.status = .granted
        } else if #available(macOS 27.3, *), target != .any, axClient.isProcessTrusted(target: .any, usePrompt: false) {
          state.permissions[i].permission.status = .partiallyGranted
        } else {
          state.permissions[i].permission.status = .denied
        }

      case .recording:
        let granted = cgWindowClient.preflightScreenCaptureAccess()
        state.permissions[i].permission.status = granted ? .granted : .denied

      case .fullDiskAccess:
        let granted = Self.fullDiskAccessIsGranted(fileManagerClient)
        state.permissions[i].permission.status = granted ? .granted : .denied
      }
    }
  }
}

extension PermissionsFeature.State {
  public init(permissions: [Permission] = [Permission]()) {
    self.permissions = IdentifiedArrayOf(permissions.map(PermissionRowState.init), uniquingIDsWith: { $1 })
  }
}
