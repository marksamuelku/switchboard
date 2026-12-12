import SwiftUI

/// The "Opening …" toast at the bottom-right of the screen, for a workspace opened while the hub
/// window isn't visible. A non-activating panel, so the app the person is in keeps focus.
@MainActor final class FloatingToast {
  // Fixed, with the toast pinned to its bottom-right corner: failures arrive after it shows and
  // widen it, and a panel resized to fit would grow off the screen's right edge.
  private static let size = CGSize(width: 560, height: 160)

  private let panel = NSPanel(
    contentRect: CGRect(origin: .zero, size: size),
    styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)

  init(hub: Hub) {
    panel.contentView = NSHostingView(rootView: Content(hub: hub))
    panel.level = .floating
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = false
    panel.ignoresMouseEvents = true
    panel.hidesOnDeactivate = false
    panel.canHide = false
    // On the Space the person is on, over a full-screen app too.
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
  }

  func show() {
    guard let screen = NSScreen.main else { return }
    panel.setFrameOrigin(
      CGPoint(x: screen.visibleFrame.maxX - Self.size.width, y: screen.visibleFrame.minY))
    panel.orderFrontRegardless()
  }

  func hide() {
    panel.orderOut(nil)
  }

  private struct Content: View {
    let hub: Hub

    var body: some View {
      ZStack {
        if let toast = hub.toast, toast.floats {
          OpenToastView(toast: toast)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
      }
      .padding(24)
      .frame(
        width: FloatingToast.size.width, height: FloatingToast.size.height,
        alignment: .bottomTrailing
      )
      .animation(.easeOut(duration: 0.18), value: hub.toast?.id)
    }
  }
}
