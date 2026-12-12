import AppKit

/// A connected display, in the top-left, y-down points Accessibility uses.
struct Display: Hashable {
  /// From `CGDisplayCreateUUIDFromDisplayID`, as a `TargetDisplay` stores it.
  var id: UUID
  var name: String
  var frame: CGRect
  /// The frame without the menu bar and the Dock.
  var visibleFrame: CGRect
}

/// Where saved windows go, and reading and moving apps' front windows through Accessibility.
enum WindowLayout {
  /// An AppKit screen rectangle (origin at the primary screen's bottom-left, y up) in
  /// Accessibility's coordinates (origin at its top-left, y down).
  static func flipped(_ rect: CGRect, primaryHeight: CGFloat) -> CGRect {
    CGRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
  }

  /// The frame to give a window, or nil to leave it: the Placement steps in
  /// `docs/specs/layout-restore.md`. `displays` lists the main display first; `currentSize` is
  /// used only when there is no saved frame.
  static func placement(
    saved: WindowFrame?, currentSize: CGSize, target: TargetDisplay?, displays: [Display]
  ) -> CGRect? {
    guard let main = displays.first else { return nil }
    let connected = { (id: UUID?) in displays.first { $0.id == id } }
    let display = connected(target?.id) ?? connected(saved?.display.id) ?? main
    let visible = display.visibleFrame
    var frame: CGRect
    if let saved {
      // Full size over full size, offset from the full frame: a display of the saved one's size
      // gets the same frame. Step 6 then keeps it off the menu bar and the Dock.
      let scale =
        display.id == saved.display.id
        ? 1
        : min(
          1, display.frame.width / saved.displaySize.width,
          display.frame.height / saved.displaySize.height)
      frame = CGRect(
        x: display.frame.minX + saved.x * scale, y: display.frame.minY + saved.y * scale,
        width: saved.width * scale, height: saved.height * scale)
    } else if target != nil {
      let scale = min(1, visible.width / currentSize.width, visible.height / currentSize.height)
      let size = CGSize(width: currentSize.width * scale, height: currentSize.height * scale)
      frame = CGRect(
        origin: CGPoint(
          x: visible.midX - size.width / 2, y: visible.midY - size.height / 2), size: size)
    } else {
      return nil
    }
    frame.origin.x = max(visible.minX, min(frame.minX, visible.maxX - frame.width))
    frame.origin.y = max(visible.minY, min(frame.minY, visible.maxY - frame.height))
    frame.size.width = min(frame.width, visible.maxX - frame.minX)
    frame.size.height = min(frame.height, visible.maxY - frame.minY)
    return frame
  }
}
