import AppKit

final class SnapGuideOverlayWindow: NSWindow {

  // MARK: Lifecycle

  init() {
    super.init(
      contentRect: .zero,
      styleMask: [.borderless],
      backing: .buffered,
      defer: false,
    )
    isOpaque = false
    backgroundColor = .clear
    hasShadow = false
    ignoresMouseEvents = true
    isReleasedWhenClosed = false
    level = .floating
    collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    contentView = guideView
  }

  // MARK: Internal

  func update(
    state: SnapState,
    relativeTo parentWindow: NSWindow,
    reduceMotion: Bool,
  ) {
    guard
      let screenFrame = state.screenFrame,
      state.guideLeadingX != nil || state.guideTopY != nil
    else {
      dismiss(reduceMotion: reduceMotion)
      return
    }

    dismissGeneration += 1
    if frame != screenFrame {
      setFrame(screenFrame, display: false)
    }

    let localLeadingX = state.guideLeadingX.map { $0 - screenFrame.minX }
    let localTopY = state.guideTopY.map { $0 - screenFrame.minY }

    if level != parentWindow.level {
      level = parentWindow.level
    }

    NSAnimationContext.runAnimationGroup { context in
      context.duration = 0
      animator().alphaValue = 1
    }
    alphaValue = 1

    if !isVisible {
      order(.above, relativeTo: parentWindow.windowNumber)
    }

    guideView.update(
      leadingX: localLeadingX,
      topY: localTopY,
      reduceMotion: reduceMotion,
    )
  }

  func dismiss(reduceMotion: Bool) {
    guard isVisible else { return }
    dismissGeneration += 1
    let generation = dismissGeneration

    if reduceMotion {
      guideView.clear(reduceMotion: true)
      orderOut(nil)
      return
    }

    guideView.clear(reduceMotion: false)
    NSAnimationContext.runAnimationGroup { context in
      context.duration = 0.12
      animator().alphaValue = 0
    } completionHandler: { [weak self] in
      MainActor.assumeIsolated {
        guard let self, self.dismissGeneration == generation else { return }
        self.orderOut(nil)
        self.alphaValue = 1
      }
    }
  }

  // MARK: Private

  private let guideView = SnapGuideView()
  private var dismissGeneration = 0
}
