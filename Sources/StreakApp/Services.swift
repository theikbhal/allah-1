import SwiftUI
import AVFoundation
import WebKit
import AppKit

// MARK: Text to speech
final class Speaker {
    static let shared = Speaker()
    private let synth = AVSpeechSynthesizer()
    func speak(_ text: String) {
        synth.stopSpeaking(at: .immediate)
        let u = AVSpeechUtterance(string: text)
        u.rate = AVSpeechUtteranceDefaultSpeechRate
        synth.speak(u)
    }
    func stop() { synth.stopSpeaking(at: .immediate) }
}

// MARK: Voice notes
final class VoiceRecorder: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var recording = false
    @Published var playing: String? = nil
    @Published var error: String? = nil
    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var currentFile = ""

    func startRecording(dir: URL) {
        AVCaptureDevice.requestAccess(for: .audio) { granted in
            DispatchQueue.main.async {
                guard granted else {
                    self.error = "Microphone access denied. Enable it in System Settings > Privacy and Security > Microphone."
                    return
                }
                let name = UUID().uuidString + ".m4a"
                let url = dir.appendingPathComponent(name)
                let settings: [String: Any] = [
                    AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                    AVSampleRateKey: 44100,
                    AVNumberOfChannelsKey: 1,
                    AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
                ]
                do {
                    self.recorder = try AVAudioRecorder(url: url, settings: settings)
                    self.recorder?.record()
                    self.currentFile = name
                    self.recording = true
                    self.error = nil
                } catch {
                    self.error = "Could not start recording."
                }
            }
        }
    }

    func stopRecording() -> String? {
        recorder?.stop()
        recording = false
        let f = currentFile
        currentFile = ""
        return f.isEmpty ? nil : f
    }

    func play(_ url: URL, id: String) {
        player?.stop()
        do {
            player = try AVAudioPlayer(contentsOf: url)
            player?.delegate = self
            player?.play()
            playing = id
        } catch {
            self.error = "Could not play this recording."
        }
    }

    func stopPlay() {
        player?.stop()
        playing = nil
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { self.playing = nil }
    }
}

// MARK: Embedded video / web
func isYouTube(_ u: URL) -> Bool {
    let h = u.host ?? ""
    return h.contains("youtube.com") || h.contains("youtu.be")
}

func embedURL(_ s: String) -> URL? {
    guard let u = URL(string: s.trimmed), u.scheme != nil else { return nil }
    var id: String? = nil
    let h = u.host ?? ""
    if h.contains("youtu.be") {
        id = u.lastPathComponent
    } else if h.contains("youtube.com") {
        if u.path.hasPrefix("/shorts/") || u.path.hasPrefix("/embed/") || u.path.hasPrefix("/live/") {
            id = u.lastPathComponent
        } else if let v = URLComponents(url: u, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "v" })?.value {
            id = v
        }
    }
    if let id = id, !id.isEmpty { return URL(string: "https://www.youtube.com/embed/\(id)") }
    return u
}

struct WebView: NSViewRepresentable {
    let url: URL

    func makeNSView(context: Context) -> WKWebView {
        let w = WKWebView()
        if isYouTube(url) && url.path.contains("/embed/") {
            let html = "<html><body style='margin:0;background:#000'><iframe src='\(url.absoluteString)' frameborder='0' allow='accelerometer; autoplay; encrypted-media; picture-in-picture' allowfullscreen style='position:absolute;top:0;left:0;width:100%;height:100%'></iframe></body></html>"
            w.loadHTMLString(html, baseURL: URL(string: "https://www.youtube.com"))
        } else {
            w.load(URLRequest(url: url))
        }
        return w
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}
}

// MARK: Export
func saveFile(name: String, content: String) {
    let p = NSSavePanel()
    p.nameFieldStringValue = name
    if p.runModal() == .OK, let u = p.url {
        try? content.write(to: u, atomically: true, encoding: .utf8)
    }
}

private func csv(_ s: String) -> String {
    "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\""
}

private func sq(_ s: String) -> String {
    "'" + s.replacingOccurrences(of: "'", with: "''") + "'"
}

extension Store {
    func csvStreaks() -> String {
        var out = "name,priority,created,current_streak,longest_streak,total_checkins,notes,voice_notes\n"
        let iso = ISO8601DateFormatter()
        for st in s.streaks {
            out += [csv(st.name), prioName(st.priority), iso.string(from: st.created),
                    "\(current(st))", "\(longest(st))", "\(st.checkins.count)",
                    "\(st.notes.count)", "\(st.voices.count)"].joined(separator: ",") + "\n"
        }
        return out
    }

    func csvCheckins() -> String {
        var out = "streak,priority,date\n"
        for st in s.streaks {
            for k in st.checkins.sorted() {
                out += csv(st.name) + "," + prioName(st.priority) + "," + k + "\n"
            }
        }
        return out
    }

    func exportJSON() -> String {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .iso8601
        guard let d = try? e.encode(s) else { return "{}" }
        return String(data: d, encoding: .utf8) ?? "{}"
    }

    func textReport() -> String {
        var out = "\(cfg.name) report\n\(cfg.tagline)\n\n"
        out += "Level \(level) (\(levelTitle)), XP \(s.xp), coins \(s.coins)\n"
        out += "Total check-ins: \(totalCheckins), best streak ever: \(bestEver)\n\n"
        for st in s.streaks.sorted(by: { $0.priority > $1.priority }) {
            out += "- \(st.name) [\(prioName(st.priority))] current \(current(st)), longest \(longest(st)), total \(st.checkins.count), 30 day rate \(rate(st, days: 30))%\n"
            for n in st.notes { out += "    note: \(n.text)\n" }
        }
        return out
    }

    func sqlSchema() -> String {
        let iso = ISO8601DateFormatter()
        var out = """
        -- \(cfg.name) export (SQLite). Load with: sqlite3 streaks.db < this-file.sql
        CREATE TABLE streaks (id TEXT PRIMARY KEY, name TEXT NOT NULL, priority INTEGER NOT NULL DEFAULT 1, created TEXT, video_url TEXT);
        CREATE TABLE checkins (streak_id TEXT NOT NULL REFERENCES streaks(id), day TEXT NOT NULL, PRIMARY KEY (streak_id, day));
        CREATE TABLE notes (id TEXT PRIMARY KEY, streak_id TEXT NOT NULL REFERENCES streaks(id), created TEXT, text TEXT);
        CREATE TABLE voice_notes (id TEXT PRIMARY KEY, streak_id TEXT NOT NULL REFERENCES streaks(id), created TEXT, file TEXT, title TEXT);

        """
        for st in s.streaks {
            out += "INSERT INTO streaks VALUES (\(sq(st.id.uuidString)), \(sq(st.name)), \(st.priority), \(sq(iso.string(from: st.created))), \(sq(st.videoURL)));\n"
            for k in st.checkins { out += "INSERT INTO checkins VALUES (\(sq(st.id.uuidString)), \(sq(k)));\n" }
            for n in st.notes { out += "INSERT INTO notes VALUES (\(sq(n.id.uuidString)), \(sq(st.id.uuidString)), \(sq(iso.string(from: n.date))), \(sq(n.text)));\n" }
            for v in st.voices { out += "INSERT INTO voice_notes VALUES (\(sq(v.id.uuidString)), \(sq(st.id.uuidString)), \(sq(iso.string(from: v.date))), \(sq(v.file)), \(sq(v.title)));\n" }
        }
        return out
    }
}
