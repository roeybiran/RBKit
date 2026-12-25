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
    isMovable = !isWindowSnappingEnabled
    isMovableByWindowBackground = !isWindowSnappingEnabled
    isReleasedWhenClosed = false
    isFloatingPanel = true

    notificationCenter.addObserver(
      self,
      selector: #selector(handleWindowDidMove),
      name: NSWindow.didMoveNotification,
      object: self,
    )
    notificationCenter.addObserver(
      self,
      selector: #selector(handleWindowDidResignKey),
      name: NSWindow.didResignKeyNotification,
      object: self,
    )
    notificationCenter.addObserver(
      self,
      selector: #selector(handleScreenParametersDidChange),
      name: NSApplication.didChangeScreenParametersNotification,
      object: nil,
    )
  }

  public convenience init(
    contentRect: NSRect,
    styleMask style: NSWindow.StyleMask,
    backing backingStoreType: NSWindow.BackingStoreType,
    defer flag: Bool,
    isWindowSnappingEnabled: Bool,
  ) {
    self.init(
      contentRect: contentRect,
      styleMask: style,
      backing: backingStoreType,
      defer: flag,
    )
    self.isWindowSnappingEnabled = isWindowSnappingEnabled
    applySnappingConfiguration()
  }

  // MARK: Open

  open override var canBecomeKey: Bool {
    true
  }

  open override var canBecomeMain: Bool {
    true
  }

  open override func close() {
    snapGuideOverlay?.dismiss(reduceMotion: true)
    super.close()
  }

  open override func mouseDown(with event: NSEvent) {
    guard isWindowSnappingEnabled, event.type == .leftMouseDown else {
      super.mouseDown(with: event)
      return
    }
    trackSnappingDrag()
  }

  open override func sendEvent(_ event: NSEvent) {
    let shouldDrag = shouldDragAfterActivationClick(event)
    super.sendEvent(event)
    if shouldDrag, isVisible, nsEventClient.pressedMouseButtons() & 1 != 0 {
      trackSnappingDrag()
    }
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

  @objc
  open func resetWindowPosition(_: Any?) {
    positionManager.clearSavedPosition()
    guard let visibleFrame = screen?.visibleFrame else {
      reposition()
      return
    }
    isRepositioning = true
    defer { isRepositioning = false }
    setFrameOrigin(snapEngine.defaultOrigin(for: frame.size, in: visibleFrame))
  }

  // MARK: Public

  public var isWindowSnappingEnabled = true {
    didSet {
      applySnappingConfiguration()
    }
  }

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
  @Dependency(\.nsEventClient) private var nsEventClient
  @Dependency(\.nsWorkspaceClient) private var nsWorkspaceClient
  @Dependency(\.screenClient) private var screenClient
  private let positionManager = CommandPalettePositionManager()
  private let snapEngine = WindowSnapEngine()
  private var snapGuideOverlay: SnapGuideOverlayWindow?
  private var isRepositioning = false
  private var isOrderingFront = false

  private func shouldDragAfterActivationClick(_ event: NSEvent) -> Bool {
    guard
      isWindowSnappingEnabled,
      event.type == .leftMouseDown,
      !isKeyWindow,
      let contentView,
      CGRect(origin: .zero, size: frame.size).insetBy(dx: 6, dy: 6).contains(event.locationInWindow)
    else { return false }
    let point = contentView.superview?.convert(event.locationInWindow, from: nil) ?? event.locationInWindow
    guard let hitView = contentView.hitTest(point) else { return false }
    return hitView.mouseDownCanMoveWindow && !hitView.acceptsFirstMouse(for: event)
  }

  private func trackSnappingDrag() {
    let dragStartMouse = NSEvent.mouseLocation
    let dragStartTopLeft = CGPoint(x: frame.minX, y: frame.maxY)
    let dragSlop: CGFloat = 3
    var isDragging = false
    var snapState = WindowSnapEngine.SnapState()
    let reduceMotion = nsWorkspaceClient.accessibilityDisplayShouldReduceMotion()
    let overlay = snapGuideOverlay ?? {
      let overlay = SnapGuideOverlayWindow()
      snapGuideOverlay = overlay
      return overlay
    }()

    trackEvents(
      matching: [.leftMouseDragged, .leftMouseUp, .flagsChanged],
      timeout: NSEvent.foreverDuration,
      mode: .eventTracking,
    ) { [weak self] trackingEvent, stop in
      guard let self, let trackingEvent else {
        stop.pointee = true
        return
      }

      guard isVisible, isWindowSnappingEnabled else {
        overlay.dismiss(reduceMotion: true)
        stop.pointee = true
        return
      }

      if trackingEvent.type == .leftMouseUp {
        overlay.dismiss(reduceMotion: reduceMotion)
        stop.pointee = true
        return
      }

      let currentMouse = NSEvent.mouseLocation
      if !isDragging {
        guard hypot(currentMouse.x - dragStartMouse.x, currentMouse.y - dragStartMouse.y) > dragSlop else {
          return
        }
        isDragging = true
      }

      let rawOrigin = CGPoint(
        x: dragStartTopLeft.x + (currentMouse.x - dragStartMouse.x),
        y: dragStartTopLeft.y + (currentMouse.y - dragStartMouse.y) - frame.height,
      )
      let rawFrame = CGRect(origin: rawOrigin, size: frame.size)
      let activeScreen = NSScreen.screens.first { $0.frame.contains(currentMouse) } ?? screen
      guard let visibleFrame = activeScreen?.visibleFrame else {
        setFrameOrigin(rawOrigin)
        return
      }

      let isBypassed = trackingEvent.modifierFlags.contains(.option)
      let result = snapEngine.evaluate(
        rawFrame: rawFrame,
        visibleFrame: visibleFrame,
        isBypassed: isBypassed,
        previousState: snapState,
      )
      snapState = result.state
      setFrameOrigin(result.origin)
      overlay.update(
        state: result.state,
        relativeTo: self,
        reduceMotion: reduceMotion,
      )

      if result.didSnapX || result.didSnapY {
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
      }
    }
  }

  private func applySnappingConfiguration() {
    isMovable = !isWindowSnappingEnabled
    isMovableByWindowBackground = !isWindowSnappingEnabled
    if !isWindowSnappingEnabled {
      snapGuideOverlay?.dismiss(reduceMotion: true)
    }
  }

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

  @objc
  private func handleWindowDidResignKey() {
    snapGuideOverlay?.dismiss(reduceMotion: true)
  }

  @objc
  private func handleScreenParametersDidChange() {
    guard isVisible, isWindowSnappingEnabled else { return }
    let screens = screenClient.screens()
    guard
      !screens.contains(where: { $0.visibleFrame.contains(frame) }),
      let targetScreen = screens.first(where: { $0.visibleFrame.intersects(frame) }) ?? screens.first,
      let point = positionManager.topLeftPoint(for: frame, on: targetScreen)
    else { return }
    isRepositioning = true
    defer { isRepositioning = false }
    setFrameTopLeftPoint(point)
  }
}
