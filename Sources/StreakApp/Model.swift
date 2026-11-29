import SwiftUI
import UserNotifications

struct Note: Codable, Identifiable {
    var id = UUID()
    var date = Date()
    var text = ""
}

struct Voice: Codable, Identifiable {
    var id = UUID()
    var date = Date()
    var file = ""
    var title = ""
}

struct Streak: Codable, Identifiable {
    var id = UUID()
    var name = ""
    var priority = 1          // 0 low, 1 medium, 2 high
    var created = Date()
    var videoURL = ""
    var checkins: [String] = []
    var notes: [Note] = []
    var voices: [Voice] = []
}

struct Saved: Codable {
    var onboarded = false
    var xp = 0
    var coins = 0
    var chest = ""
    var chestText = ""
    var streaks: [Streak] = []
    var hours: [Int] = []
    var myWhy = ""
    var myBenefits = ""
    var stageNotes: [String: String] = [:]
}

struct Stage {
    let name: String
    let from: Int
    let icon: String
    let text: String
}

let stages: [Stage] = [
    Stage(name: "Seed", from: 0, icon: "circle.dotted", text: "The intention is planted. Show up again tomorrow."),
    Stage(name: "Sprout", from: 3, icon: "leaf", text: "Three days in. The habit is starting to take root."),
    Stage(name: "Growing", from: 7, icon: "leaf.fill", text: "A full week. Keep it simple and steady."),
    Stage(name: "Strong", from: 21, icon: "flame", text: "Three weeks. This is becoming part of who you are."),
    Stage(name: "Rooted", from: 40, icon: "mountain.2.fill", text: "Forty days. Deeply rooted. Protect it."),
    Stage(name: "Unshakable", from: 100, icon: "star.fill", text: "One hundred days. Little can shake you now."),
    Stage(name: "Legacy", from: 365, icon: "crown.fill", text: "A full year. Teach it to others and keep going.")
]

func stage(for days: Int) -> Stage {
    stages.last { $0.from <= days } ?? stages[0]
}

struct DayCount: Identifiable {
    let id = UUID()
    let date: Date
    let count: Int
}

struct Badge: Identifiable {
    let id = UUID()
    let name: String
    let detail: String
    let icon: String
    let earned: (Store) -> Bool
}

let badgeList: [Badge] = [
    Badge(name: "First check-in", detail: "Check in once", icon: "checkmark.seal.fill", earned: { $0.totalCheckins >= 1 }),
    Badge(name: "3 day streak", detail: "Best streak 3", icon: "flame.fill", earned: { $0.bestEver >= 3 }),
    Badge(name: "7 day streak", detail: "Best streak 7", icon: "flame.fill", earned: { $0.bestEver >= 7 }),
    Badge(name: "21 day streak", detail: "Best streak 21", icon: "flame.fill", earned: { $0.bestEver >= 21 }),
    Badge(name: "40 day streak", detail: "Best streak 40", icon: "flame.fill", earned: { $0.bestEver >= 40 }),
    Badge(name: "100 day streak", detail: "Best streak 100", icon: "star.fill", earned: { $0.bestEver >= 100 }),
    Badge(name: "50 check-ins", detail: "Total 50", icon: "checkmark.circle.fill", earned: { $0.totalCheckins >= 50 }),
    Badge(name: "365 check-ins", detail: "Total 365", icon: "crown.fill", earned: { $0.totalCheckins >= 365 }),
    Badge(name: "Note taker", detail: "Write a note", icon: "note.text", earned: { $0.notesCount >= 1 }),
    Badge(name: "Voice keeper", detail: "Record a voice note", icon: "mic.fill", earned: { $0.voiceCount >= 1 }),
    Badge(name: "Multi-tasker", detail: "Keep 3 streaks", icon: "square.stack.fill", earned: { $0.s.streaks.count >= 3 }),
    Badge(name: "Level 5", detail: "Reach level 5", icon: "star.circle.fill", earned: { $0.level >= 5 })
]

final class Store: ObservableObject {
    static let slots: [Int] = [8, 10, 12, 14, 16, 17, 18, 20]
    static let titles = ["Beginner", "Committed", "Dedicated", "Disciplined", "Resilient", "Steadfast", "Master", "Legend"]

    let cfg: Config
    let dir: URL
    @Published var s: Saved { didSet { save() } }
    @Published var celebrate = false
    @Published var levelUpText: String? = nil
    @Published var toast: String? = nil

    var audioDir: URL { dir.appendingPathComponent("audio") }

    init() {
        let c = Config.load()
        cfg = c
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let d = base.appendingPathComponent(c.slug.isEmpty ? "streakapp" : c.slug)
        dir = d
        try? FileManager.default.createDirectory(at: d.appendingPathComponent("audio"), withIntermediateDirectories: true)
        if let data = try? Data(contentsOf: d.appendingPathComponent("data.json")),
           let v = try? JSONDecoder().decode(Saved.self, from: data) {
            s = v
        } else {
            s = Saved()
        }
        if s.hours.isEmpty { s.hours = c.defaultHours.isEmpty ? [8] : c.defaultHours }
    }

    private func save() {
        if let d = try? JSONEncoder().encode(s) {
            try? d.write(to: dir.appendingPathComponent("data.json"))
        }
    }

    // MARK: Dates
    static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f
    }()
    static func key(_ d: Date) -> String { fmt.string(from: d) }
    static func date(_ k: String) -> Date? { fmt.date(from: k) }
    var today: String { Store.key(Date()) }

    // MARK: CRUD
    func streak(_ id: UUID) -> Streak? { s.streaks.first { $0.id == id } }
    func index(_ id: UUID) -> Int? { s.streaks.firstIndex { $0.id == id } }
    func audioURL(_ file: String) -> URL { audioDir.appendingPathComponent(file) }

    func upsert(_ st: Streak) {
        if let i = index(st.id) {
            s.streaks[i] = st
        } else {
            s.streaks.insert(st, at: 0)
            flash("Streak created")
        }
    }

    func delete(_ id: UUID) {
        if let st = streak(id) {
            for v in st.voices { try? FileManager.default.removeItem(at: audioURL(v.file)) }
        }
        s.streaks.removeAll { $0.id == id }
    }

    func addNote(_ id: UUID, _ text: String) {
        let t = text.trimmed
        guard let i = index(id), !t.isEmpty else { return }
        s.streaks[i].notes.insert(Note(text: t), at: 0)
    }

    func deleteNote(_ id: UUID, _ noteID: UUID) {
        guard let i = index(id) else { return }
        s.streaks[i].notes.removeAll { $0.id == noteID }
    }

    func addVoice(_ id: UUID, file: String, title: String) {
        guard let i = index(id) else { return }
        s.streaks[i].voices.insert(Voice(file: file, title: title), at: 0)
        flash("Voice note saved")
    }

    func deleteVoice(_ id: UUID, _ voiceID: UUID) {
        guard let i = index(id) else { return }
        if let v = s.streaks[i].voices.first(where: { $0.id == voiceID }) {
            try? FileManager.default.removeItem(at: audioURL(v.file))
        }
        s.streaks[i].voices.removeAll { $0.id == voiceID }
    }

    // MARK: Streak maths
    func doneToday(_ st: Streak) -> Bool { st.checkins.contains(today) }

    func current(_ st: Streak) -> Int {
        let set = Set(st.checkins)
        let cal = Calendar.current
        var d = Date()
        if !set.contains(Store.key(d)) { d = cal.date(byAdding: .day, value: -1, to: d)! }
        var n = 0
        while set.contains(Store.key(d)) {
            n += 1
            d = cal.date(byAdding: .day, value: -1, to: d)!
        }
        return n
    }

    func longest(_ st: Streak) -> Int {
        let days = Set(st.checkins).compactMap { Store.date($0) }.sorted()
        let cal = Calendar.current
        var best = 0
        var run = 0
        var prev: Date? = nil
        for d in days {
            if let p = prev, cal.dateComponents([.day], from: p, to: d).day == 1 { run += 1 } else { run = 1 }
            best = max(best, run)
            prev = d
        }
        return best
    }

    var totalCheckins: Int { s.streaks.reduce(0) { $0 + $1.checkins.count } }
    var bestEver: Int { s.streaks.map { longest($0) }.max() ?? 0 }
    var bestCurrent: Int { s.streaks.map { current($0) }.max() ?? 0 }
    var notesCount: Int { s.streaks.reduce(0) { $0 + $1.notes.count } }
    var voiceCount: Int { s.streaks.reduce(0) { $0 + $1.voices.count } }
    var checkedToday: Int { s.streaks.filter { doneToday($0) }.count }

    func perDay(_ days: Int) -> [DayCount] {
        var counts: [String: Int] = [:]
        for st in s.streaks { for k in st.checkins { counts[k, default: 0] += 1 } }
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date())
        return (0..<days).map { i in
            let d = cal.date(byAdding: .day, value: -(days - 1 - i), to: start)!
            return DayCount(date: d, count: counts[Store.key(d)] ?? 0)
        }
    }

    func rate(_ st: Streak, days: Int) -> Int {
        let set = Set(st.checkins)
        let cal = Calendar.current
        var n = 0
        for i in 0..<days {
            let d = cal.date(byAdding: .day, value: -i, to: Date())!
            if set.contains(Store.key(d)) { n += 1 }
        }
        return Int((Double(n) / Double(days) * 100).rounded())
    }

    // MARK: Actions with rewards
    func checkIn(_ id: UUID) {
        guard let i = index(id) else { return }
        let k = today
        guard !s.streaks[i].checkins.contains(k) else { return }
        s.streaks[i].checkins.append(k)
        s.coins += 5
        addXP(10)
        let n = current(s.streaks[i])
        if [3, 7, 21, 40, 100, 365].contains(n) {
            s.coins += 25
            addXP(40)
            fireConfetti()
            flash("🎉 \(n) day streak! Stage: \(stage(for: n).name)")
        } else {
            flash("Checked in: +10 XP, +5 coins")
        }
    }

    func undoCheckIn(_ id: UUID) {
        guard let i = index(id), s.streaks[i].checkins.contains(today) else { return }
        s.streaks[i].checkins.removeAll { $0 == today }
        s.xp = max(0, s.xp - 10)
        s.coins = max(0, s.coins - 5)
    }

    var chestReady: Bool { checkedToday >= 1 && s.chest != today }
    func openChest() {
        guard chestReady else { return }
        s.chest = today
        let c = Int.random(in: 10...30)
        s.coins += c
        s.chestText = "+\(c) coins. " + (["Small and consistent beats big and rare.", "Show up again tomorrow.", "Progress, not perfection.", "Make your intention for Allah alone."].randomElement() ?? "")
        addXP(Int.random(in: 10...25))
        fireConfetti()
    }

    // MARK: Levels
    static func levelFor(_ xp: Int) -> Int { Int(sqrt(Double(xp) / 50.0)) + 1 }
    static func floorXP(_ l: Int) -> Int { 50 * (l - 1) * (l - 1) }
    var level: Int { Store.levelFor(s.xp) }
    var levelTitle: String { Store.titles[min(level - 1, Store.titles.count - 1)] }

    func addXP(_ n: Int) {
        let before = level
        s.xp += n
        if level > before {
            levelUpText = "Level \(level): \(levelTitle)"
            fireConfetti()
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) { self.levelUpText = nil }
        }
    }

    func fireConfetti() {
        celebrate = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) { self.celebrate = false }
    }

    func flash(_ msg: String) {
        toast = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { self.toast = nil }
    }

    // MARK: Share text
    var shareText: String {
        "I'm using \(cfg.name) to build daily streaks. \(cfg.tagline)" + (cfg.repoURL.isEmpty ? "" : " " + cfg.repoURL)
    }
    func shareText(for st: Streak) -> String {
        "I'm on a \(current(st)) day streak: \(st.name), with \(cfg.name)! 🔥" + (cfg.repoURL.isEmpty ? "" : " " + cfg.repoURL)
    }

    // MARK: Notifications (minimum one)
    func requestAndSchedule() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in
            self.schedule()
        }
    }

    func schedule() {
        let msgs = ["Time to check in on your streaks.", cfg.tagline, "Do not break the chain. One small step today.", "Check in and keep your streak alive."]
        let c = UNUserNotificationCenter.current()
        c.removeAllPendingNotificationRequests()
        for h in s.hours {
            let content = UNMutableNotificationContent()
            content.title = cfg.emoji + " " + cfg.name
            content.body = msgs[h % msgs.count]
            content.sound = .default
            var dc = DateComponents()
            dc.hour = h
            dc.minute = 0
            let trigger = UNCalendarNotificationTrigger(dateMatching: dc, repeats: true)
            c.add(UNNotificationRequest(identifier: "streak-\(h)", content: content, trigger: trigger))
        }
    }

    func toggle(_ h: Int) {
        if s.hours.contains(h) {
            if s.hours.count > 1 { s.hours.removeAll { $0 == h } }
        } else {
            s.hours.append(h)
            s.hours.sort()
        }
        schedule()
    }

    static func label(_ h: Int) -> String {
        let suffix = h >= 12 ? "PM" : "AM"
        let n = h % 12 == 0 ? 12 : h % 12
        return "\(n):00 \(suffix)"
    }
}
