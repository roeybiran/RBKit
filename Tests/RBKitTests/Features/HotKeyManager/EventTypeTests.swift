import RBKit
import Testing

struct EventTypeTests {
  @Test
  func `public initializer should create repeated key down events`() {
    let hotKey = HotKey(key: .a, modifiers: [.command])
    let event = EventType(kind: .keyDown, isRepeat: true, hotKey: hotKey)

    #expect(event.kind == .keyDown)
    #expect(event.isRepeat)
    #expect(event.hotKey == hotKey)
  }

  @Test
  func `public initializer should default to non-repeated events`() {
    let hotKey = HotKey(key: .a, modifiers: [.command])
    #expect(EventType(kind: .keyUp, hotKey: hotKey) == .keyUp(hotKey))
  }
}
