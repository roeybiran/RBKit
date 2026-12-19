import AppKit

// MARK: - NSMenuItem.CheckForUpdates

extension NSMenuItem {
  public final class CheckForUpdates: NSMenuItem {

    public init(action: Selector? = nil, target: AnyObject? = nil) {
      super.init(
        title: .defaultMenuItemTitle,
        action: action,
        keyEquivalent: "",
      )
      self.target = target
    }

    @available(*, unavailable)
    required init(coder _: NSCoder) {
      fatalError("init(coder:) has not been implemented")
    }
  }
}

extension UpdateState {
  public var menuItemTitle: String {
    switch self {
    case .readyToInstall(let info):
      info.version.isEmpty ? "Install Update & Relaunch…" : "Install Update (\(info.version))…"
    case .available(let info), .informationOnly(let info):
      info.version.isEmpty ? .updatesAvailableMenuItemTitle : "Update Available (\(info.version))…"
    default:
      .defaultMenuItemTitle
    }
  }
}
