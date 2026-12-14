import AppKit

open class OverlayScrollView: NSScrollView {
  open override var scrollerStyle: NSScroller.Style {
    get { .overlay }
    set { super.scrollerStyle = .overlay }
  }
}
