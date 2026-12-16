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

func phrase(_ text: String, _ start: Double) -> [Word] {
    text.split(separator: " ").enumerated().map {
        Word(text: String($0.element), start: start + Double($0.offset), duration: 0.5)
    }
}
var stream = Transcript()
func check(_ text: String, _ start: Double, _ expected: Int, _ fillers: Int) {
    stream.update(phrase(text, start), at: start)
    let m = stream.metrics(base: Metrics(), likes: true, fluency: true)
    assert(m.words == expected && m.fillers == fillers, text)
}
check("um we", 0, 2, 1)
check("um we should", 0, 3, 1)
check("um we could", 0, 3, 1)
check("uh", 5, 4, 2)
check("uh like like", 5, 6, 2)
check("like like that", 6, 7, 2)
check("", 9, 7, 2)
check("um we could uh like like that", 0, 7, 2)
print("Transcript checks passed")
var untimed = Transcript()
for (time, text) in [(0.0, "I like this"), (2.0, "uh"), (2.2, "uh okay")] {
    untimed.update(text.split(separator: " ").map {
        Word(text: String($0), start: 0, duration: 0)
    }, at: time)
}
let combined = untimed.metrics(base: Metrics(), likes: true, fluency: true)
assert(combined.words == 5 && combined.likes == 1 && combined.uhs == 1)
assert(untimed.preview == "uh okay")
print("Untimed phrase checks passed")

assert(measure("Uhm, uhhmm umbrella uh-huh").ums == 2)
