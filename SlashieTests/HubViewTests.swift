import SwiftUI
import Testing

@testable import Slashie

@MainActor @Test func `the open toast is no wider than the floating panel's toast`() {
  let toast = Hub.OpenToast(
    workspace: "Quarterly planning for the platform migration team, phase two", apps: [UUID()],
    tabs: [UUID()], failed: [])

  let size = NSHostingController(rootView: OpenToastView(toast: toast))
    .sizeThatFits(in: CGSize(width: 1000, height: 600))

  #expect(size.width <= 512)
  #expect(size.height < 60)
}
