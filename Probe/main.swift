import Foundation
import Uhm

let model = Uhm(directory: URL(fileURLWithPath: "build/models").path)
try await model.download()
let clip = URL(fileURLWithPath: "build/ant/Tests/UhmTests/Resources/filler-uh.wav")
let result = try await model.analyze(audioURL: clip, options: .init(bias: .recall, includeTypes: true))
print(result.fillers)
precondition(!result.fillers.isEmpty)

import Acoustic
import AVFoundation

let detector = Detector(directory: URL(fileURLWithPath: "build/models").path)
precondition(detector.ready)
let file = try AVAudioFile(forReading: clip)
let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))!
try file.read(into: buffer)
let audio = Array(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)))
let rate = Int(file.processingFormat.sampleRate)
func check(_ samples: [Float], expected: Int) async throws {
    let (input, feed) = AsyncStream<[Float]>.makeStream()
    for index in stride(from: 0, to: samples.count, by: 1024) {
        feed.yield(Array(samples[index..<min(index + 1024, samples.count)]))
    }
    feed.finish()
    var counts = Counts()
    try await detector.run(input, rate: rate) { counts = $0 }
    print("Expected", expected, "found", counts)
    precondition(counts.um + counts.uh == expected)
}
try await check(Array(repeating: 0, count: 5 * rate), expected: 0)
try await check(audio + audio + audio, expected: 3)
try await check(Array(repeating: 0, count: Int(1.35 * Double(rate))) + audio, expected: 1)
