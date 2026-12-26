import CoreGraphics

nonisolated struct SnapResult: Equatable, Sendable {
  var origin: CGPoint
  var state: SnapState
  var didSnapX: Bool
  var didSnapY: Bool
}
