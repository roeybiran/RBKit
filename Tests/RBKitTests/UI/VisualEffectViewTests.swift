import AppKit
import Testing

@testable import RBKit

@MainActor
struct VisualEffectViewTests {
  @Test
  func `cornerRadius applies to layer for translucency and to NSGlassEffectView for glass`() throws {
    let view = VisualEffectView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
    view.contentView = NSView()
    view.visualEffect = .translucency
    view.cornerRadius = 12

    #expect(view.layer?.cornerRadius == 12)
    #expect(view.layer?.masksToBounds == true)

    view.visualEffect = .glass
    view.cornerRadius = 26

    if #available(macOS 26.0, *) {
      let glassView = try #require(view.subviews.first as? NSGlassEffectView)
      #expect(glassView.cornerRadius == 26)
      #expect(view.layer?.masksToBounds == false)
    } else {
      #expect(view.layer?.cornerRadius == 26)
      #expect(view.layer?.masksToBounds == true)
    }

    view.visualEffect = .translucency
    #expect(view.layer?.cornerRadius == 26)
    #expect(view.layer?.masksToBounds == true)
  }
}
