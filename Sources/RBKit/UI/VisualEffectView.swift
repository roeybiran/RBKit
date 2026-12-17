import AppKit

// MARK: - VisualEffectStyle

public enum VisualEffectStyle: Int, Codable, Hashable, Sendable {
  case none
  case translucency
  case glass
}

// MARK: - VisualEffectView

public final class VisualEffectView: NSView {

  // MARK: Lifecycle

  public override init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
  }

  public required init?(coder _: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  // MARK: Public

  public var contentView: NSView? {
    didSet {
      guard contentView !== oldValue else { return }
      updateContentView()
    }
  }

  public var visualEffect = VisualEffectStyle.none {
    didSet {
      guard visualEffect != oldValue else { return }
      updateContentView()
    }
  }

  // MARK: Private

  private var visualEffectView: NSView?

  private func updateContentView() {
    if #available(macOS 26.0, *), let glassView = visualEffectView as? NSGlassEffectView {
      glassView.contentView = nil
    }
    visualEffectView?.removeFromSuperview()

    guard let contentView else { return }

    let nextContainerView: NSView
    let resizesContentView: Bool
    switch visualEffect {
    case .glass:
      if #available(macOS 26.0, *) {
        let glassView = NSGlassEffectView()
        glassView.contentView = contentView
        glassView.style = .regular
        nextContainerView = glassView
        resizesContentView = false
      } else {
        nextContainerView = makeTranslucentVisualEffectView(containing: contentView)
        resizesContentView = true
      }

    case .translucency:
      nextContainerView = makeTranslucentVisualEffectView(containing: contentView)
      resizesContentView = true

    case .none:
      let plainView = NSView()
      plainView.addSubview(contentView)
      contentView.translatesAutoresizingMaskIntoConstraints = true
      contentView.autoresizingMask = [.width, .height]
      nextContainerView = plainView
      resizesContentView = true
    }

    addSubview(nextContainerView)
    nextContainerView.frame = bounds
    nextContainerView.autoresizingMask = [.width, .height]
    if resizesContentView {
      contentView.frame = nextContainerView.bounds
    }
    visualEffectView = nextContainerView
  }

  private func makeTranslucentVisualEffectView(containing contentView: NSView) -> NSVisualEffectView {
    let visualEffectView = NSVisualEffectView()
    visualEffectView.blendingMode = .behindWindow
    visualEffectView.material = .sidebar
    visualEffectView.state = .active
    visualEffectView.addSubview(contentView)
    contentView.translatesAutoresizingMaskIntoConstraints = true
    contentView.autoresizingMask = [.width, .height]
    return visualEffectView
  }
}
