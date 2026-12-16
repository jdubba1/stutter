import SwiftUI
#if canImport(Acoustic)
import Acoustic
#endif
import Speech
import AVFoundation

@MainActor final class Coach: ObservableObject {
    @Published var acousticSummary: String?
    @Published var acousticCount: Int?
    var fillers: Int { acousticCount ?? metrics.fillers }
    #if canImport(Acoustic)
    private let detector = Detector(directory: Bundle.main.bundleURL.deletingLastPathComponent()
        .appendingPathComponent("models").path)
    private var feed: AsyncStream<[Float]>.Continuation?
    private var analysis: Task<Void, Never>?
    private var audioID = UUID()

    private func startDetector(rate: Int) {
        guard feed == nil, analysis == nil else { return }
        guard detector.ready else {
            error = "Audio model unavailable. Using transcript counts."
            return
        }
        let id = UUID()
        audioID = id
        let (chunks, sink) = AsyncStream<[Float]>.makeStream(bufferingPolicy: .bufferingNewest(512))
        feed = sink
        acousticCount = 0
        acousticSummary = "Analyzing audio…"
        analysis = Task.detached { [detector, weak self] in
            do {
                try await detector.run(chunks, rate: rate) { [weak self] counts in
                    DispatchQueue.main.async { [weak self] in
                        guard let self, self.audioID == id else { return }
                        self.acousticCount = counts.um + counts.uh
                        self.acousticSummary = "≈ \(counts.um) um · \(counts.uh) uh · \(counts.uncertain) unsure"
                    }
                }
            } catch {
                DispatchQueue.main.async { [weak self] in
                    guard let self, self.audioID == id else { return }
                    self.error = "Audio detection failed. Using transcript counts."
                    self.acousticSummary = nil
                    self.acousticCount = nil
                }
            }
        }
    }
    #endif
    @Published var preview = ""
    private var transcript = Transcript()
    @Published var settings = false
    @Published var metrics = Metrics()
    @Published var status = "Ready"
    @Published var active = false
    @Published var demo = false
    @Published var error: String?
    @Published var started = Date()
    @Published var elapsed = 0
    @Published var finishing = false
    private let engine = AVAudioEngine()
    private var tap = false
    private var task: SFSpeechRecognitionTask?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var recognizer: SFSpeechRecognizer?
    private var generation = UUID()
    private var committed = Metrics()
    private var offset = 0.0
    private var likes = false, fluency = false

    func begin(likes: Bool, fluency: Bool, demo: Bool = false) {
        guard !active else { return }
        self.likes = likes
        self.fluency = fluency
        #if canImport(Acoustic)
        audioID = UUID()
        #endif
        acousticSummary = nil
        acousticCount = nil
        self.demo = demo
        metrics = Metrics()
        committed = metrics
        elapsed = 0
        error = nil
        active = true
        started = Date()
        let id = UUID()
        generation = id
        if demo {
            status = "Sample · mic off"
            let sample = "Um I I like the first idea uh let's try it".components(separatedBy: " ")
            for (i, text) in sample.enumerated() {
                metrics.append(Word(text: text, start: Double(i)*0.4 + (i >= 7 ? 2.3 : 0), duration: 0.3),
                               countLikes: likes, fluency: fluency)
            }
            elapsed = 7
            return
        }
        status = "Requesting access"
        AVCaptureDevice.requestAccess(for: .audio) { granted in
            DispatchQueue.main.async {
                guard self.generation == id else { return }
                guard granted else { self.close("Allow microphone access in System Settings → Privacy & Security."); return }
                SFSpeechRecognizer.requestAuthorization { permission in
                    DispatchQueue.main.async {
                        guard self.generation == id else { return }
                        guard permission == .authorized else {
                            self.close("Allow Speech Recognition in System Settings → Privacy & Security.")
                            return
                        }
                        self.started = Date()
                        self.listen()
                    }
                }
            }
        }
    }

    private func listen() {
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US")),
              recognizer.supportsOnDeviceRecognition, recognizer.isAvailable else {
            close("Offline US English speech recognition unavailable. Check English dictation settings.")
            return
        }
        self.recognizer = recognizer
        let id = UUID()
        generation = id
        transcript = Transcript()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else { close("No microphone connected."); return }
        let stream = SFSpeechAudioBufferRecognitionRequest()
        stream.requiresOnDeviceRecognition = true
        stream.shouldReportPartialResults = true
        stream.contextualStrings = ["um", "uh", "umm", "uhh", "uhm"]
        request = stream
        #if canImport(Acoustic)
        startDetector(rate: Int(format.sampleRate))
        let sink = feed
        #endif
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            stream.append(buffer)
            #if canImport(Acoustic)
            if let sink, let channel = buffer.floatChannelData?[0] {
                sink.yield(Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength))))
            }
            #endif
        }
        tap = true
        do { try engine.start() } catch { close(error.localizedDescription); return }
        status = "Listening"
        offset = Date().timeIntervalSince(started)
        task = recognizer.recognitionTask(with: stream) { result, failure in
            DispatchQueue.main.async {
                guard self.generation == id else { return }
                if let result {
                    let words = result.bestTranscription.segments.map {
                        Word(text: $0.substring, start: self.offset + $0.timestamp, duration: $0.duration)
                    }
                    self.transcript.update(words, at: ProcessInfo.processInfo.systemUptime)
                    self.preview = self.transcript.preview
                    self.metrics = self.transcript.metrics(base: self.committed, likes: self.likes, fluency: self.fluency)
                }
                if self.finishing && (result?.isFinal == true || failure != nil) { self.close(); return }
                if let failure {
                    let message = failure.localizedDescription
                    let disabled = message.localizedCaseInsensitiveContains("dictation")
                    self.close(disabled ? "Turn on Dictation in System Settings → Keyboard → Dictation. Siri can stay off." : message)
                    return
                }
                if result?.isFinal == true {
                    self.committed = self.metrics
                    self.releaseAudio()
                    self.listen()
                }
            }
        }
    }

    private func releaseAudio() {
        if tap {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
            tap = false
            request?.endAudio()
        }
    }

    func stop() {
        guard active, !finishing else { return }
        guard tap else { close(); return }
        elapsed = Int(Date().timeIntervalSince(started))
        #if canImport(Acoustic)
        feed?.finish()
        #endif
        finishing = true
        status = "Finishing"
        releaseAudio()
        let id = generation
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            if self.generation == id { self.close() }
        }
    }

    func close(_ message: String? = nil) {
        generation = UUID()
        if !finishing && !demo && tap { elapsed = Int(Date().timeIntervalSince(started)) }
        releaseAudio()
        task?.cancel()
        task = nil
        request = nil
        recognizer = nil
        #if canImport(Acoustic)
        feed?.finish()
        feed = nil
        if let pending = analysis {
            analysis = nil
            finishing = true
            status = "Finishing"
            let id = generation
            Task { @MainActor in
                await pending.value
                if self.generation == id { self.close(message) }
            }
            return
        }
        #endif
        if demo { metrics = Metrics(); elapsed = 0 }
        status = demo ? "Ready" : "Stopped"
        demo = false
        active = false
        finishing = false
        transcript = Transcript()
        preview = ""
        if let message { error = message }
    }
}
