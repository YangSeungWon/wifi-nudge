import Foundation

/// 현지화 문자열. 키는 영어 원문(또는 문장 조각은 id). 번역은 Resources/<lang>.lproj/Localizable.strings
func L(_ key: String, _ args: CVarArg...) -> String {
    let fmt = NSLocalizedString(key, comment: "")
    return args.isEmpty ? fmt : String(format: fmt, arguments: args)
}
