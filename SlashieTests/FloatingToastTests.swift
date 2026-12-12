import Foundation
import Testing

@testable import Slashie

private let screen = CGRect(x: 0, y: 33, width: 1470, height: 869)
private let hub = FloatingToast.Window(
  number: 7, layer: 0, bounds: CGRect(x: 100, y: 100, width: 1000, height: 600))

@Test func floatsWhenTheHubWindowIsOffScreen() {
  #expect(FloatingToast.floats(hub: nil, windows: [hub], screens: [screen], panel: nil))
  #expect(FloatingToast.floats(hub: 7, windows: [], screens: [screen], panel: nil))
}

@Test func floatsWhenAWindowInFrontCoversTheToastCorner() {
  let cover = FloatingToast.Window(
    number: 3, layer: 0, bounds: CGRect(x: 1000, y: 650, width: 400, height: 300))

  #expect(FloatingToast.floats(hub: 7, windows: [cover, hub], screens: [screen], panel: nil))
}

@Test func staysInTheHubWhenWindowsInFrontLeaveTheToastCornerClear() {
  let beside = FloatingToast.Window(
    number: 3, layer: 0, bounds: CGRect(x: 0, y: 0, width: 500, height: 400))
  let behind = FloatingToast.Window(
    number: 4, layer: 0, bounds: CGRect(x: 0, y: 0, width: 1470, height: 900))

  #expect(
    !FloatingToast.floats(hub: 7, windows: [beside, hub, behind], screens: [screen], panel: nil))
}

@Test func ignoresTheDockAndMenuBarLayers() {
  let dock = FloatingToast.Window(
    number: 2, layer: 20, bounds: CGRect(x: 0, y: 0, width: 1470, height: 956))

  #expect(!FloatingToast.floats(hub: 7, windows: [dock, hub], screens: [screen], panel: nil))
}

@Test func floatsWhenTheToastCornerIsOffTheVisibleScreen() {
  let low = FloatingToast.Window(
    number: 7, layer: 0, bounds: CGRect(x: 100, y: 420, width: 1000, height: 572))

  #expect(FloatingToast.floats(hub: 7, windows: [low], screens: [screen], panel: nil))
}

@Test func ignoresItsOwnPanelOverTheToastCorner() {
  let panel = FloatingToast.Window(
    number: 9, layer: 3, bounds: CGRect(x: 700, y: 600, width: 560, height: 160))

  #expect(!FloatingToast.floats(hub: 7, windows: [panel, hub], screens: [screen], panel: 9))
}

@Test func floatsWhenAWindowCoversTheLeftPartOfAWideToast() {
  let overName = FloatingToast.Window(
    number: 3, layer: 0, bounds: CGRect(x: 600, y: 640, width: 150, height: 100))

  #expect(FloatingToast.floats(hub: 7, windows: [overName, hub], screens: [screen], panel: nil))
}
