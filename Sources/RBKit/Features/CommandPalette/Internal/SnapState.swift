import CoreGraphics

nonisolated struct SnapState: Equatable, Sendable {
  var screenFrame: CGRect?
  var isSnappedX = false
  var isSnappedY = false
  var isReleasingX = false
  var isReleasingY = false
  var previousRawMidX: CGFloat?
  var previousRawTopY: CGFloat?
  var guideLeadingX: CGFloat?
  var guideTopY: CGFloat?
}
