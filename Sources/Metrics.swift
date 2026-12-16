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
            if word.range(of: "^u+h*m+$", options: .regularExpression) != nil { ums += 1 }
            else if word.range(of: "^u+h+$", options: .regularExpression) != nil { uhs += 1 }
            else if countLikes && word == "like" { likes += 1 }
            if fluency {
                if word == last { repeats += 1 }
                last = word
            }
        }
    }
}

// A request can deliver several phrases before isFinal. Keep earlier phrases
// when the time window moves forward, but replace revisions in the same window.
struct Transcript {
    private var history: [Word] = []
    private var current: [Word] = []
    private var lastUpdate: Double?
    var preview: String { current.suffix(14).map(\.text).joined(separator: " ") }

    mutating func update(_ incoming: [Word], at time: Double) {
        guard let first = incoming.first else { return }
        defer { lastUpdate = time; current = incoming }
        guard let previous = current.first, let last = current.last else { return }
        let advanced = first.start > previous.start + 0.12
        let afterLast = first.start >= last.start + max(0.05, last.duration) - 0.03
        let gap = time - (lastUpdate ?? time)
        let sameOpening = previous.text.lowercased() == first.text.lowercased()
        if advanced && afterLast {
            history += current
        } else if advanced, let split = current.firstIndex(where: {
            abs($0.start - first.start) < 0.08 && $0.text.lowercased() == first.text.lowercased()
        }) {
            history += current.prefix(split)
        } else if gap >= 1.5 && !sameOpening && first.start <= previous.start + 0.05
                    && incoming.count < current.count && last.duration == 0 {
            // Some partial results have no usable timing until finalization.
            history += current
        }
        if let start = history.first, first.start <= start.start + 0.05,
           first.text.lowercased() == start.text.lowercased(), incoming.count > history.count {
            history.removeAll() // cumulative result following a rolling window
        }
    }

    func metrics(base: Metrics, likes: Bool, fluency: Bool) -> Metrics {
        var result = base
        for word in history + current {
            result.append(word, countLikes: likes, fluency: fluency)
        }
        return result
    }
}
