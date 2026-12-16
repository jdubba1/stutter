import Foundation

func measure(_ text: String, enabled: Bool = true) -> Metrics {
    var metrics = Metrics()
    for (i, token) in text.split(separator: " ").enumerated() {
        metrics.append(Word(text: String(token), start: Double(i), duration: 1),
                       countLikes: enabled, fluency: enabled)
    }
    return metrics
}
let m = measure("UM, umm uh Uhh. I I like unlikely umbrella huh")
assert(m.ums == 2 && m.uhs == 2 && m.fillers == 4)
assert(m.likes == 1 && m.repeats == 1 && m.words == 10 && m.pace == 60)
var short = measure("like like um", enabled: false)
assert(short.likes == 0 && short.repeats == 0 && short.pace == nil)
short.append(Word(text: "and", start: 5, duration: 1), countLikes: false, fluency: true)
assert(short.gaps == 1 && short.pace == 40)
assert(measure("").pace == nil)
print("Metrics checks passed")
