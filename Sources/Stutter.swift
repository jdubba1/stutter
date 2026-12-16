import SwiftUI

@main
struct Stutter: App {
    @StateObject private var coach = Coach()
    @AppStorage("counter") private var counter = true

    var body: some Scene {
        MenuBarExtra {
            Panel(coach: coach)
        } label: {
            if coach.active && counter {
                Label("\(coach.fillers)", systemImage: coach.demo ? "play.circle" : "waveform.circle.fill")
            } else {
                Image(systemName: coach.active ? "waveform.circle.fill" : "waveform")
            }
        }
        .menuBarExtraStyle(.window)
    }
}

struct Panel: View {
    @ObservedObject var coach: Coach
    @AppStorage("likes") var likes = true
    @AppStorage("fluency") var fluency = true
    @AppStorage("pace") var pace = false
    @AppStorage("preview") var preview = false
    @AppStorage("counter") var counter = true
    var m: Metrics { coach.metrics }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Stutter", systemImage: "waveform").font(.headline)
                Spacer()
                Button { coach.settings.toggle() } label: {
                    Image(systemName: coach.settings ? "xmark.circle" : "slider.horizontal.3")
                }.help("Preferences")
                Button { coach.close(); NSApp.terminate(nil) } label: {
                    Image(systemName: "power")
                }.help("Quit Stutter").keyboardShortcut("q")
            }.buttonStyle(.plain)
            if coach.settings {
                VStack(alignment: .leading, spacing: 12) {
                    Toggle("Count occurrences of “like”", isOn: $likes)
                    Toggle("Repeats and pauses", isOn: $fluency)
                    Toggle("Speaking pace", isOn: $pace)
                }.disabled(coach.active)
                if coach.active { Text("Stop the session to change metrics.").foregroundStyle(.secondary) }
                Divider()
                Toggle("Preview recognized words", isOn: $preview)
                Toggle("Show um + uh count in menu bar", isOn: $counter)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Circle().fill(coach.active ? Color.mint : .secondary).frame(width: 8)
                        Text(coach.status)
                        Spacer()
                        TimelineView(.periodic(from: .now, by: 1)) { tick in
                            let live = coach.active && !coach.demo && !coach.finishing
                            let seconds = live ? max(0, Int(tick.date.timeIntervalSince(coach.started))) : coach.elapsed
                            Text(String(format: "%02d:%02d", seconds/60, seconds%60)).monospacedDigit()
                        }
                    }.font(.callout)
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(coach.fillers)").font(.system(size: 44, weight: .medium, design: .rounded))
                        Text("estimated fillers").foregroundStyle(.secondary)
                    }
                    if let summary = coach.acousticSummary {
                        Text(summary).monospacedDigit()
                        Text("Audio detector · \(m.words) transcript words").font(.caption)
                    } else {
                        Text("\(m.ums) um   ·   \(m.uhs) uh   ·   \(m.words) words").monospacedDigit()
                    }
                }.padding(14).background(.mint.opacity(0.13), in: RoundedRectangle(cornerRadius: 14))
                if preview && !coach.preview.isEmpty {
                    Text(coach.preview).font(.callout).foregroundStyle(.secondary)
                        .lineLimit(3).fixedSize(horizontal: false, vertical: true)
                }
                if likes { row("“Like” (all uses)", "\(m.likes)") }
                if fluency {
                    row("Repeated words", "\(m.repeats)")
                    row("Pauses ≥ 2 seconds", "\(m.gaps)")
                }
                if pace { row("Words per minute", m.pace.map(String.init) ?? "—") }
                if let error = coach.error {
                    Text(error).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                }
            }
            Divider()
            HStack {
                Button(coach.active ? (coach.demo ? "Exit sample" : "Stop session") : "Start session") {
                    if coach.active { coach.stop() }
                    else { coach.begin(likes: likes, fluency: fluency) }
                }.buttonStyle(.borderedProminent).disabled(coach.finishing)
                Spacer()
                if !coach.active {
                    Button("Try sample") { coach.begin(likes: likes, fluency: fluency, demo: true); coach.settings = false }
                }
            }
            #if canImport(Acoustic)
            Link("Powered by Desert Ant Labs", destination: URL(string: "https://desertant.com")!).font(.caption)
            #endif
            Text("On device  ·  No audio or transcripts saved")
                .font(.caption).foregroundStyle(.secondary)
        }.padding(18).frame(width: 320).toggleStyle(.switch).controlSize(.small)
    }

    func row(_ label: String, _ value: String) -> some View {
        HStack { Text(label); Spacer(); Text(value).monospacedDigit().bold() }
    }
}
