public struct EventType: Equatable, Sendable {

  // MARK: Lifecycle

  public init(kind: Kind, isRepeat: Bool = false, hotKey: HotKey) {
    self.kind = kind
    self.isRepeat = isRepeat
    self.hotKey = hotKey
  }

  // MARK: Public

  public enum Kind: Equatable, Sendable {
    case keyDown
    case keyUp
  }

  public let kind: Kind
  public let isRepeat: Bool
  public let hotKey: HotKey

  public static func keyDown(_ hotKey: HotKey, isRepeat: Bool = false) -> Self {
    Self(kind: .keyDown, isRepeat: isRepeat, hotKey: hotKey)
  }

  public static func keyUp(_ hotKey: HotKey) -> Self {
    Self(kind: .keyUp, isRepeat: false, hotKey: hotKey)
  }

}
