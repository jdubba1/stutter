import Foundation

struct Word {
    let text: String
    let start: Double
    let duration: Double
}

struct Metrics {
    var ums = 0, uhs = 0, likes = 0, repeats = 0, gaps = 0, words = 0
    var fillers: Int { ums + uhs }
    var pace: Int? {
        guard let first, let end, end - first >= 5 else { return nil }
        return Int((Double(words) * 60 / (end - first)).rounded())
    }
    private var first: Double?, end: Double?, last: String?

    mutating func append(_ segment: Word, countLikes: Bool, fluency: Bool) {
        let tokens = segment.text.lowercased().split { !$0.isLetter && !$0.isNumber && $0 != "'" }
        guard !tokens.isEmpty else { return }
        if fluency, let end, segment.start - end >= 2 { gaps += 1 }
        first = first ?? segment.start
        end = segment.start + segment.duration
        for token in tokens {
            words += 1
            let word = String(token)
            if word.range(of: "^u+m+$", options: .regularExpression) != nil { ums += 1 }
            else if word.range(of: "^u+h+$", options: .regularExpression) != nil { uhs += 1 }
            else if countLikes && word == "like" { likes += 1 }
            if fluency {
                if word == last { repeats += 1 }
                last = word
            }
        }
    }
}
