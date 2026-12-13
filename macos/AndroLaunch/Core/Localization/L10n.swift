import Foundation

enum L10n {
    static let key = "AndroLaunchInterfaceLanguage"
    static let defaultLanguage = "zh-Hans"
    static var language: String { UserDefaults.standard.string(forKey: key) ?? defaultLanguage }
    private static let chinese = Bundle.main.url(forResource: "zh-Hans", withExtension: "lproj")
        .flatMap(Bundle.init(url:))

    static func text(_ key: String) -> String {
        guard language == defaultLanguage else { return key }
        return chinese?.localizedString(forKey: key, value: key, table: nil) ?? key
    }

    static func format(_ key: String, _ args: CVarArg...) -> String {
        String(format: text(key), arguments: args)
    }
}
