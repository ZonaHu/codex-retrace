import Foundation

// Resolve once at launch. Background readers, menus and exported text must agree.
enum Interface {
  static func usesEnglish(_ language: String?) -> Bool {
    Locale(identifier: language ?? "en").language.languageCode?.identifier != "zh"
  }
  static let english = usesEnglish(
    UserDefaults.standard.string(forKey: "RetraceLanguage") ?? Locale.preferredLanguages.first)
}

func tr(_ chinese: @autoclosure () -> String, _ english: @autoclosure () -> String) -> String {
  Interface.english ? english() : chinese()
}
