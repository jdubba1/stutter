import Foundation
import Uhm

public struct Counts: Sendable {
    public var um = 0, uh = 0, uncertain = 0
    public init() {}
}

public final class Detector {
    let model: Uhm
    public init(directory: String) {
        model = Uhm(directory: directory)
    }
    public var ready: Bool { model.isDownloaded() }

    // Keep two seconds of left context and defer the newest half second
    // until the next window. Assign each detection by its midpoint.
    public func run(_ input: AsyncStream<[Float]>, rate: Int,
                    publish: @escaping (Counts) -> Void) async throws {
        var samples = [Float]()
        var pending = 0
        var counts = Counts()
        func analyze(final: Bool) async throws {
            let cutoff = final ? samples.count : samples.count - rate / 2
            guard cutoff > pending else { return }
            let result = try await model.analyze(samples: samples, sampleRate: rate,
                                                  options: .init(bias: .recall, includeTypes: true))
            for item in result.fillers {
                let mid = Int((item.start + item.end) * Double(rate) / 2)
                guard mid >= pending, mid < cutoff else { continue }
                switch item.type {
                case .um: counts.um += 1
                case .uh: counts.uh += 1
                case .hmm, .and: break
                default: counts.uncertain += 1
                }
            }
            publish(counts)
            let drop = max(0, cutoff - 2 * rate)
            samples.removeFirst(drop)
            pending = cutoff - drop
        }
        for await chunk in input {
            try Task.checkCancellation()
            samples += chunk
            if samples.count - pending >= 3 * rate { try await analyze(final: false) }
        }
        try Task.checkCancellation()
        try await analyze(final: true)
    }
}
