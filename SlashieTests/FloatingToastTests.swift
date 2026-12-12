import Foundation
import Testing

@testable import Slashie

private let hub = FloatingToast.Window(
  number: 7, layer: 0, bounds: CGRect(x: 100, y: 100, width: 1000, height: 600))

@Test func floatsWhenTheHubWindowIsOffScreen() {
  #expect(FloatingToast.floats(hub: nil, windows: [hub]))
  #expect(FloatingToast.floats(hub: 7, windows: []))
}

@Test func floatsWhenAWindowInFrontCoversTheToastCorner() {
  let cover = FloatingToast.Window(
    number: 3, layer: 0, bounds: CGRect(x: 1000, y: 650, width: 400, height: 300))

  #expect(FloatingToast.floats(hub: 7, windows: [cover, hub]))
}

@Test func staysInTheHubWhenWindowsInFrontLeaveTheToastCornerClear() {
  let beside = FloatingToast.Window(
    number: 3, layer: 0, bounds: CGRect(x: 0, y: 0, width: 500, height: 400))
  let behind = FloatingToast.Window(
    number: 4, layer: 0, bounds: CGRect(x: 0, y: 0, width: 1470, height: 900))

  #expect(!FloatingToast.floats(hub: 7, windows: [beside, hub, behind]))
}

@Test func ignoresTheDockAndMenuBarLayers() {
  let dock = FloatingToast.Window(
    number: 2, layer: 20, bounds: CGRect(x: 0, y: 0, width: 1470, height: 956))

  #expect(!FloatingToast.floats(hub: 7, windows: [dock, hub]))
}
