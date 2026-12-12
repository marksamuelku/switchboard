import SwiftUI

extension View {
  /// Keeps a typed double space in this field instead of the ". " macOS puts in its place.
  func noPeriodOnDoubleSpace() -> some View { modifier(NoPeriodOnDoubleSpace()) }
}

/// The text input system makes that substitution before the field sees the keys, so no field or
/// field editor setting stops it: only its defaults key does, read on every keystroke. This sets
/// the key in the argument domain, which lives in this process only, while the field has focus.
private struct NoPeriodOnDoubleSpace: ViewModifier {
  @FocusState private var isFocused: Bool

  func body(content: Content) -> some View {
    content
      .focused($isFocused)
      .onChange(of: isFocused) { setSubstitutionOff(isFocused) }
      .onDisappear { setSubstitutionOff(false) }
  }

  private func setSubstitutionOff(_ off: Bool) {
    var arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
    arguments["NSAutomaticPeriodSubstitutionEnabled"] = off ? false : nil
    UserDefaults.standard.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)
  }
}
