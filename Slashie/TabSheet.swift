import SwiftUI

struct TabSheet: View {
  let add: (TabItem) -> Void

  @State private var title = ""
  @State private var urlText = ""
  @State private var urlIsInvalid = false
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text("Add Tab").font(.headlineMd)
      Form {
        TextField("Title", text: $title, prompt: Text("Optional; the site’s address if empty"))
        VStack(alignment: .leading, spacing: 4) {
          TextField("URL", text: $urlText, prompt: Text("example.com/board"))
            .noPeriodOnDoubleSpace()
            .onChange(of: urlText) { urlIsInvalid = false }
          if urlIsInvalid {
            Label(
              "Enter a web address, like example.com/board.", systemImage: "exclamationmark.circle"
            )
            .font(.bodySm)
            .foregroundStyle(Color(.error))
          }
        }
      }
      HStack {
        Spacer()
        Button("Cancel", role: .cancel) { dismiss() }
          .keyboardShortcut(.cancelAction)
        Button("Add Tab", action: submit)
          .buttonStyle(PrimaryButtonStyle())
          .keyboardShortcut(.defaultAction)
      }
    }
    .padding(24)
    .frame(width: 440)
    .background(Color(.neutralBg))
  }

  private func submit() {
    guard let url = TabItem.validatedURL(urlText) else {
      urlIsInvalid = true
      return
    }
    add(TabItem(title: TabItem.validatedTitle(title, for: url), url: url))
    dismiss()
  }
}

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
