import AppKit
import Dependencies

open class CommandPalettePanel: NSPanel {

  // MARK: Lifecycle

  public override init(
    contentRect: NSRect,
    styleMask style: NSWindow.StyleMask,
    backing backingStoreType: NSWindow.BackingStoreType,
    defer flag: Bool,
  ) {
    super.init(
      contentRect: contentRect,
      styleMask: style.union([.titled, .closable, .resizable, .fullSizeContentView, .nonactivatingPanel]),
      backing: backingStoreType,
      defer: flag,
    )

    hidesOnDeactivate = false
    collectionBehavior = [.canJoinAllSpaces]
    level = .floating

    standardWindowButton(.miniaturizeButton)?.isHidden = true
    standardWindowButton(.zoomButton)?.isHidden = true
    standardWindowButton(.closeButton)?.isHidden = true
    titlebarAppearsTransparent = true

    animationBehavior = .utilityWindow
    titleVisibility = .hidden
    isMovableByWindowBackground = true
    isReleasedWhenClosed = false
    isFloatingPanel = true

    notificationCenter.addObserver(
      self,
      selector: #selector(handleWindowDidMove),
      name: NSWindow.didMoveNotification,
      object: self,
    )
  }

  // MARK: Open

  open override var canBecomeKey: Bool {
    true
  }

  open override var canBecomeMain: Bool {
    true
  }

  open override func orderFront(_ sender: Any?) {
    repositionIfNeeded()
    isOrderingFront = true
    defer { isOrderingFront = false }
    super.orderFront(sender)
  }

  open override func orderFrontRegardless() {
    repositionIfNeeded()
    isOrderingFront = true
    defer { isOrderingFront = false }
    super.orderFrontRegardless()
  }

  open override func makeKeyAndOrderFront(_ sender: Any?) {
    repositionIfNeeded()
    isOrderingFront = true
    defer { isOrderingFront = false }
    super.makeKeyAndOrderFront(sender)
  }

  // MARK: Public

  public func reposition() {
    guard let point = positionManager.topLeftPoint(for: frame) else {
      return
    }
    isRepositioning = true
    defer { isRepositioning = false }
    setFrameTopLeftPoint(point)
  }

  // MARK: Private

  @Dependency(\.notificationCenter) private var notificationCenter
  private let positionManager = CommandPalettePositionManager()
  private var isRepositioning = false
  private var isOrderingFront = false

  private func repositionIfNeeded() {
    guard !isVisible, !isRepositioning, !isOrderingFront else {
      return
    }
    reposition()
  }

  @objc
  private func handleWindowDidMove() {
    guard isVisible, !isRepositioning, let screen else {
      return
    }
    positionManager.savePosition(frame: frame, screen: Screen(nsScreen: screen))
  }
}
