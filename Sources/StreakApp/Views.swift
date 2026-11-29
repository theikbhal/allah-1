import SwiftUI
import AppKit
import Charts

struct IDBox: Identifiable { let id: UUID }

func dayIndex(_ n: Int) -> Int {
    (Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1) % max(n, 1)
}
func prioName(_ p: Int) -> String { ["Low", "Medium", "High"][min(max(p, 0), 2)] }
func prioColor(_ p: Int) -> Color { [Color.gray, Color.orange, Color.red][min(max(p, 0), 2)] }

enum Pane: String, CaseIterable, Identifiable {
    case home = "Home", streaks = "Streaks", stages = "Stages", why = "Why", benefits = "Benefits"
    case guidance = "Hadith and Quran", videos = "Videos", reports = "Reports"
    case rewards = "Rewards and Badges", export = "Export", reminders = "Reminders", share = "Share"
    case contact = "Contact", blog = "Blog", social = "Social", about = "About"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .streaks: return "flame.fill"
        case .stages: return "chart.line.uptrend.xyaxis"
        case .why: return "questionmark.circle.fill"
        case .benefits: return "star.fill"
        case .guidance: return "book.closed.fill"
        case .videos: return "play.rectangle.fill"
        case .reports: return "chart.bar.fill"
        case .rewards: return "gift.fill"
        case .export: return "square.and.arrow.up.on.square"
        case .reminders: return "bell.fill"
        case .share: return "person.2.fill"
        case .contact: return "envelope.fill"
        case .blog: return "text.justify"
        case .social: return "link"
        case .about: return "info.circle"
        }
    }
}

extension Store {
    func isVisible(_ p: Pane) -> Bool {
        switch p {
        case .contact: return cfg.enableContact
        case .blog: return cfg.enableBlog
        case .social: return cfg.enableSocial
        default: return true
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        if store.s.onboarded { MainView() } else { OnboardingView() }
    }
}

// MARK: - Main
struct MainView: View {
    @EnvironmentObject var store: Store
    @State private var sel: Pane? = .home

    var panes: [Pane] { Pane.allCases.filter { store.isVisible($0) } }

    var body: some View {
        NavigationSplitView {
            List(panes, selection: $sel) { p in
                Label(p.rawValue, systemImage: p.icon).tag(p)
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 230)
            .safeAreaInset(edge: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(store.cfg.emoji) \(store.cfg.name)").font(.caption.bold())
                    Text("Level \(store.level) · \(store.levelTitle)").font(.caption)
                    Text("🔥 \(store.bestCurrent)   🪙 \(store.s.coins)").font(.caption)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
            }
        } detail: {
            ZStack {
                switch sel ?? .home {
                case .home: HomeView()
                case .streaks: StreaksView()
                case .stages: StagesView()
                case .why: WhyView()
                case .benefits: BenefitsView()
                case .guidance: GuidanceView()
                case .videos: VideosView()
                case .reports: ReportsView()
                case .rewards: RewardsView()
                case .export: ExportView()
                case .reminders: RemindersView()
                case .share: ShareView()
                case .contact: ContactView()
                case .blog: BlogView()
                case .social: SocialView()
                case .about: AboutView()
                }
                if store.celebrate { ConfettiView() }
                VStack {
                    if let t = store.levelUpText {
                        Text("⭐ \(t)").font(.title.bold())
                            .padding(.horizontal, 24).padding(.vertical, 12)
                            .background(.ultraThickMaterial, in: Capsule())
                    }
                    Spacer()
                    if let m = store.toast {
                        Text(m).padding(.horizontal, 18).padding(.vertical, 10)
                            .background(.ultraThickMaterial, in: Capsule())
                    }
                }
                .padding(20)
                .allowsHitTesting(false)
            }
            .animation(.spring(), value: store.levelUpText)
            .animation(.spring(), value: store.toast)
        }
    }
}

// MARK: - Home
struct HomeView: View {
    @EnvironmentObject var store: Store
    var top: [Streak] { Array(store.s.streaks.sorted { $0.priority > $1.priority }.prefix(5)) }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                PulseEmoji(emoji: store.cfg.emoji)
                Text(store.cfg.name).font(.largeTitle.bold())
                Text(store.cfg.tagline).foregroundStyle(.secondary)

                HStack(spacing: 36) {
                    stat("🔥 Best now", "\(store.bestCurrent)")
                    stat("✅ Today", "\(store.checkedToday)/\(store.s.streaks.count)")
                    stat("🪙 Coins", "\(store.s.coins)")
                    stat("⭐ Level", "\(store.level)")
                }

                let l = store.level
                let lo = Store.floorXP(l)
                let hi = Store.floorXP(l + 1)
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(store.levelTitle).font(.headline)
                        Spacer()
                        Text("\(store.s.xp - lo) / \(hi - lo) XP").foregroundStyle(.secondary)
                    }
                    ProgressView(value: Double(store.s.xp - lo), total: Double(hi - lo))
                        .animation(.easeOut(duration: 0.8), value: store.s.xp)
                }

                GroupBox("Today's priorities") {
                    VStack(alignment: .leading, spacing: 8) {
                        if top.isEmpty { Text("No streaks yet. Create one in Streaks.").foregroundStyle(.secondary) }
                        ForEach(top) { st in
                            HStack {
                                Text(prioName(st.priority)).font(.caption.bold())
                                    .padding(.horizontal, 8).padding(.vertical, 2)
                                    .background(prioColor(st.priority).opacity(0.2), in: Capsule())
                                Text(st.name)
                                Text("🔥 \(store.current(st))").foregroundStyle(.secondary)
                                Spacer()
                                Button(store.doneToday(st) ? "Done ✓" : "Check in") {
                                    withAnimation { store.checkIn(st.id) }
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(store.doneToday(st) ? .green : Color(hex: store.cfg.colorHex))
                                .disabled(store.doneToday(st))
                            }
                        }
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if store.chestReady {
                    Button { withAnimation { store.openChest() } } label: {
                        Label("Open today's reward", systemImage: "gift.fill").font(.title3)
                            .padding(.horizontal, 10).padding(.vertical, 4)
                    }
                    .buttonStyle(.borderedProminent).tint(.pink).controlSize(.large)
                } else if store.s.chest == store.today {
                    GroupBox { Text("🎁 \(store.s.chestText)").padding(8).frame(maxWidth: .infinity, alignment: .leading) }
                }

                ShareLink(item: store.shareText) {
                    Label("Tell others about \(store.cfg.name)", systemImage: "square.and.arrow.up")
                }
            }
            .padding(28)
        }
    }

    func stat(_ t: String, _ v: String) -> some View {
        VStack { Text(v).font(.system(size: 30, weight: .bold)); Text(t).font(.caption).foregroundStyle(.secondary) }
    }
}

// MARK: - Streaks (CRUD, search, pagination)
struct StreaksView: View {
    @EnvironmentObject var store: Store
    @State private var search = ""
    @State private var page = 0
    @State private var pageSize = 5
    @State private var editing: Streak? = nil
    @State private var detail: IDBox? = nil
    @State private var deleting: Streak? = nil

    var filtered: [Streak] {
        let q = search.trimmed.lowercased()
        let list = store.s.streaks.filter { st in
            q.isEmpty || st.name.lowercased().contains(q) || st.notes.contains { $0.text.lowercased().contains(q) }
        }
        return list.sorted { a, b in
            a.priority != b.priority ? a.priority > b.priority : a.name.lowercased() < b.name.lowercased()
        }
    }
    var pages: Int { max(1, Int(ceil(Double(filtered.count) / Double(pageSize)))) }
    var pageItems: [Streak] {
        let start = min(page * pageSize, filtered.count)
        let end = min(start + pageSize, filtered.count)
        return Array(filtered[start..<end])
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                TextField("Search streaks and notes", text: $search).textFieldStyle(.roundedBorder)
                Button { editing = Streak() } label: { Label("New streak", systemImage: "plus") }
                    .buttonStyle(.borderedProminent)
            }
            .padding()

            List {
                if pageItems.isEmpty { Text("No streaks found.").foregroundStyle(.secondary) }
                ForEach(pageItems) { st in
                    HStack(spacing: 12) {
                        Image(systemName: stage(for: store.current(st)).icon)
                            .font(.title2).foregroundStyle(Color(hex: store.cfg.colorHex))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(st.name).font(.headline)
                            HStack(spacing: 8) {
                                Text(prioName(st.priority)).font(.caption.bold())
                                    .padding(.horizontal, 8).padding(.vertical, 2)
                                    .background(prioColor(st.priority).opacity(0.2), in: Capsule())
                                Text("🔥 \(store.current(st))   🏆 \(store.longest(st))   ✅ \(st.checkins.count)").font(.caption)
                                Text(stage(for: store.current(st)).name).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Button(store.doneToday(st) ? "Done ✓" : "Check in") {
                            withAnimation { store.checkIn(st.id) }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(store.doneToday(st) ? .green : Color(hex: store.cfg.colorHex))
                        .disabled(store.doneToday(st))
                        Button("Open") { detail = IDBox(id: st.id) }
                        Menu {
                            Button("Edit") { editing = st }
                            ShareLink(item: store.shareText(for: st)) { Label("Share", systemImage: "square.and.arrow.up") }
                            Button("Delete", role: .destructive) { deleting = st }
                        } label: { Image(systemName: "ellipsis.circle") }
                        .frame(width: 40)
                    }
                    .padding(.vertical, 4)
                }
            }

            HStack {
                Button { page = max(0, page - 1) } label: { Image(systemName: "chevron.left") }.disabled(page == 0)
                Text("Page \(min(page + 1, pages)) of \(pages)")
                Button { page = min(pages - 1, page + 1) } label: { Image(systemName: "chevron.right") }.disabled(page >= pages - 1)
                Spacer()
                Text("\(filtered.count) streaks").foregroundStyle(.secondary)
                Picker("Per page", selection: $pageSize) {
                    Text("5").tag(5); Text("10").tag(10); Text("20").tag(20)
                }.frame(width: 140)
            }
            .padding()
        }
        .onChange(of: search) { page = 0 }
        .onChange(of: pageSize) { page = 0 }
        .sheet(item: $editing) { st in
            StreakEditView(streak: st, isNew: store.streak(st.id) == nil)
        }
        .sheet(item: $detail) { box in
            StreakDetailView(id: box.id).frame(minWidth: 700, minHeight: 640)
        }
        .confirmationDialog("Delete this streak?",
                            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            presenting: deleting) { st in
            Button("Delete \(st.name)", role: .destructive) { store.delete(st.id) }
        } message: { _ in
            Text("Its check-ins, notes and voice notes will be removed.")
        }
    }
}

struct StreakEditView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var streak: Streak
    let isNew: Bool
    @State private var firstNote = ""

    init(streak: Streak, isNew: Bool) {
        _streak = State(initialValue: streak)
        self.isNew = isNew
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(isNew ? "New streak" : "Edit streak").font(.title.bold())
            TextField("Name (e.g. Read Quran, Walk 30 minutes)", text: $streak.name).textFieldStyle(.roundedBorder)
            Picker("Priority", selection: $streak.priority) {
                Text("Low").tag(0); Text("Medium").tag(1); Text("High").tag(2)
            }.pickerStyle(.segmented)
            TextField("Video URL (optional, YouTube or web)", text: $streak.videoURL).textFieldStyle(.roundedBorder)
            if isNew { TextField("First note (optional)", text: $firstNote).textFieldStyle(.roundedBorder) }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Save") {
                    guard !streak.name.trimmed.isEmpty else { return }
                    streak.name = streak.name.trimmed
                    if isNew && !firstNote.trimmed.isEmpty { streak.notes = [Note(text: firstNote.trimmed)] }
                    store.upsert(streak)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction).buttonStyle(.borderedProminent)
            }
        }
        .padding(24).frame(width: 520)
    }
}

struct StreakDetailView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @StateObject private var rec = VoiceRecorder()
    let id: UUID
    @State private var newNote = ""

    var body: some View {
        Group {
            if let st = store.streak(id) { content(st) } else { Text("This streak was removed.").padding() }
        }
    }

    func content(_ st: Streak) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(st.name).font(.largeTitle.bold())
                    Text(prioName(st.priority)).font(.caption.bold()).padding(.horizontal, 8).padding(.vertical, 2)
                        .background(prioColor(st.priority).opacity(0.2), in: Capsule())
                    Spacer()
                    Button("Close") { dismiss() }
                }
                HStack(spacing: 30) {
                    Text("🔥 \(store.current(st)) now")
                    Text("🏆 \(store.longest(st)) best")
                    Text("✅ \(st.checkins.count) total")
                    Label(stage(for: store.current(st)).name, systemImage: stage(for: store.current(st)).icon)
                }
                HStack {
                    Button(store.doneToday(st) ? "Done today ✓" : "Check in today") { withAnimation { store.checkIn(st.id) } }
                        .buttonStyle(.borderedProminent).disabled(store.doneToday(st))
                    if store.doneToday(st) { Button("Undo today") { store.undoCheckIn(st.id) } }
                    Button("Listen 🔊") { Speaker.shared.speak("\(st.name). Current streak \(store.current(st)) days. Best streak \(store.longest(st)) days.") }
                    ShareLink(item: store.shareText(for: st)) { Label("Share", systemImage: "square.and.arrow.up") }
                }

                Text("Last 28 days").font(.headline)
                heat(st)

                Text("Notes").font(.headline)
                HStack {
                    TextField("Write a note", text: $newNote).textFieldStyle(.roundedBorder)
                    Button("Add") { store.addNote(id, newNote); newNote = "" }
                }
                ForEach(st.notes) { n in
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(n.date.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(.secondary)
                            Text(n.text)
                        }
                        Spacer()
                        Button { Speaker.shared.speak(n.text) } label: { Image(systemName: "speaker.wave.2") }
                        Button(role: .destructive) { store.deleteNote(id, n.id) } label: { Image(systemName: "trash") }
                    }
                    .padding(8).background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
                }

                Text("Voice notes").font(.headline)
                HStack {
                    Button {
                        if rec.recording {
                            if let f = rec.stopRecording() {
                                store.addVoice(id, file: f, title: "Voice note " + Date().formatted(date: .abbreviated, time: .shortened))
                            }
                        } else {
                            rec.startRecording(dir: store.audioDir)
                        }
                    } label: {
                        Label(rec.recording ? "Stop and save" : "Record voice note", systemImage: rec.recording ? "stop.circle.fill" : "mic.fill")
                    }
                    .buttonStyle(.borderedProminent).tint(rec.recording ? .red : .accentColor)
                    if rec.recording { Text("Recording...").foregroundStyle(.red) }
                }
                if let e = rec.error { Text(e).font(.caption).foregroundStyle(.red) }
                ForEach(st.voices) { v in
                    HStack {
                        Image(systemName: "waveform")
                        Text(v.title)
                        Spacer()
                        Button(rec.playing == v.id.uuidString ? "Stop" : "Play") {
                            if rec.playing == v.id.uuidString { rec.stopPlay() }
                            else { rec.play(store.audioURL(v.file), id: v.id.uuidString) }
                        }
                        Button(role: .destructive) { store.deleteVoice(id, v.id) } label: { Image(systemName: "trash") }
                    }
                    .padding(8).background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
                }

                if let url = embedURL(st.videoURL) {
                    Text("Video").font(.headline)
                    WebView(url: url).id(url).frame(height: 300).clipShape(RoundedRectangle(cornerRadius: 10))
                    Button("Open video in browser") { NSWorkspace.shared.open(URL(string: st.videoURL.trimmed) ?? url) }
                }
            }
            .padding(24)
        }
    }

    func heat(_ st: Streak) -> some View {
        let set = Set(st.checkins)
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(20), spacing: 4), count: 14), spacing: 4) {
            ForEach(0..<28, id: \.self) { i in
                let d = Calendar.current.date(byAdding: .day, value: -(27 - i), to: Date())!
                RoundedRectangle(cornerRadius: 4)
                    .fill(set.contains(Store.key(d)) ? Color(hex: store.cfg.colorHex) : Color.gray.opacity(0.25))
                    .frame(width: 20, height: 20)
            }
        }
    }
}

// MARK: - Stages
struct StagesView: View {
    @EnvironmentObject var store: Store
    @State private var sel: UUID? = nil

    var days: Int {
        if let id = sel, let st = store.streak(id) { return store.current(st) }
        return store.bestCurrent
    }

    var body: some View {
        let cur = stage(for: days)
        let nxt = stages.first { $0.from > days }
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Stages").font(.largeTitle.bold())
                Picker("Streak", selection: $sel) {
                    Text("Best of all streaks").tag(UUID?.none)
                    ForEach(store.s.streaks) { Text($0.name).tag(UUID?.some($0.id)) }
                }.frame(width: 360)

                GroupBox {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("\(cur.name) · day \(days)", systemImage: cur.icon).font(.title2.bold())
                        Text(cur.text)
                        if let n = nxt {
                            ProgressView(value: Double(days - cur.from), total: Double(n.from - cur.from))
                            Text("\(n.from - days) more days to reach \(n.name)").font(.caption).foregroundStyle(.secondary)
                        } else {
                            Text("You reached the final stage. Keep going.").foregroundStyle(.secondary)
                        }
                    }
                    .padding(8).frame(maxWidth: .infinity, alignment: .leading)
                }

                Text("All stages and your notes").font(.headline)
                ForEach(stages, id: \.name) { stg in
                    DisclosureGroup {
                        TextEditor(text: Binding(
                            get: { store.s.stageNotes[stg.name] ?? "" },
                            set: { store.s.stageNotes[stg.name] = $0 }
                        ))
                        .frame(height: 90)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(.gray.opacity(0.3)))
                    } label: {
                        HStack {
                            Image(systemName: days >= stg.from ? "checkmark.circle.fill" : stg.icon)
                                .foregroundStyle(days >= stg.from ? .green : .secondary)
                            Text("\(stg.name) · from day \(stg.from)").font(.headline)
                            Text(stg.text).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(28)
        }
    }
}

// MARK: - Why / Benefits / Guidance
struct WhyView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Why").font(.largeTitle.bold())
                GroupBox {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(store.cfg.why)
                        Button("Listen 🔊") { Speaker.shared.speak(store.cfg.why) }
                    }.padding(8).frame(maxWidth: .infinity, alignment: .leading)
                }
                Text("My own why").font(.headline)
                TextEditor(text: $store.s.myWhy).frame(height: 160)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.gray.opacity(0.3)))
                HStack {
                    Button("Listen to my why 🔊") { Speaker.shared.speak(store.s.myWhy) }.disabled(store.s.myWhy.trimmed.isEmpty)
                    Button("Stop") { Speaker.shared.stop() }
                }
            }
            .padding(28)
        }
    }
}

struct BenefitsView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Benefits").font(.largeTitle.bold())
                ForEach(store.cfg.benefits, id: \.self) { b in
                    HStack(alignment: .top) {
                        Image(systemName: "checkmark.seal.fill").foregroundStyle(.green)
                        Text(b)
                    }
                }
                Button("Listen 🔊") { Speaker.shared.speak(store.cfg.benefits.joined(separator: ". ")) }
                Text("My own benefits").font(.headline).padding(.top, 8)
                TextEditor(text: $store.s.myBenefits).frame(height: 140)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.gray.opacity(0.3)))
            }
            .padding(28)
        }
    }
}

struct GuidanceView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        List(store.cfg.verses) { v in
            VStack(alignment: .leading, spacing: 6) {
                Text(v.title).font(.caption.bold()).foregroundStyle(.green)
                Text("“\(v.text)”")
                Text(v.source).font(.caption).foregroundStyle(.secondary)
                HStack {
                    Button("Listen 🔊") { Speaker.shared.speak(v.text) }
                    Button("Copy") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString("\(v.text) (\(v.source))", forType: .string)
                    }
                }
            }
            .padding(.vertical, 6)
        }
        .safeAreaInset(edge: .bottom) {
            Text("Translations are paraphrased. Please verify wording and gradings with a qualified scholar.")
                .font(.caption).foregroundStyle(.secondary).padding(8)
        }
    }
}

// MARK: - Videos
struct VideosView: View {
    @EnvironmentObject var store: Store
    @State private var picked: String? = nil

    var items: [(String, String)] {
        var out: [(String, String)] = []
        for (i, u) in store.cfg.videos.enumerated() { out.append(("Video \(i + 1)", u)) }
        for st in store.s.streaks where !st.videoURL.trimmed.isEmpty { out.append((st.name, st.videoURL)) }
        return out
    }

    var body: some View {
        HSplitView {
            List(items, id: \.1, selection: $picked) { it in
                VStack(alignment: .leading) {
                    Text(it.0).font(.headline)
                    Text(it.1).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                .tag(Optional(it.1))
            }
            .frame(minWidth: 240, maxWidth: 320)

            VStack {
                if let p = picked, let url = embedURL(p) {
                    WebView(url: url).id(url)
                    Button("Open in browser") { NSWorkspace.shared.open(URL(string: p.trimmed) ?? url) }.padding(8)
                } else {
                    Text(items.isEmpty ? "No videos yet. Add a video URL to a streak, or ask the app generator to include videos." : "Select a video.")
                        .foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
    }
}

// MARK: - Reports
struct ReportsView: View {
    @EnvironmentObject var store: Store
    @State private var range = 30

    var body: some View {
        let data = store.perDay(range)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Reports").font(.largeTitle.bold())
                HStack(spacing: 30) {
                    stat("Streaks", "\(store.s.streaks.count)")
                    stat("Total check-ins", "\(store.totalCheckins)")
                    stat("Best ever", "\(store.bestEver)")
                    stat("Last \(range) days", "\(data.reduce(0) { $0 + $1.count })")
                }
                Picker("Range", selection: $range) {
                    Text("7 days").tag(7); Text("30 days").tag(30); Text("90 days").tag(90)
                }.pickerStyle(.segmented).frame(width: 320)

                Chart(data) { d in
                    BarMark(x: .value("Day", d.date, unit: .day), y: .value("Check-ins", d.count))
                        .foregroundStyle(Color(hex: store.cfg.colorHex))
                }
                .frame(height: 220)

                Text("Per streak").font(.headline)
                Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 6) {
                    GridRow {
                        Text("Streak").bold(); Text("Now").bold(); Text("Best").bold()
                        Text("30 day %").bold(); Text("Total").bold(); Text("Priority").bold()
                    }
                    Divider()
                    ForEach(store.s.streaks) { st in
                        GridRow {
                            Text(st.name)
                            Text("\(store.current(st))")
                            Text("\(store.longest(st))")
                            Text("\(store.rate(st, days: 30))%")
                            Text("\(st.checkins.count)")
                            Text(prioName(st.priority))
                        }
                    }
                }
            }
            .padding(28)
        }
    }

    func stat(_ t: String, _ v: String) -> some View {
        VStack { Text(v).font(.system(size: 28, weight: .bold)); Text(t).font(.caption).foregroundStyle(.secondary) }
    }
}

// MARK: - Rewards and badges
struct RewardsView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Rewards and Badges").font(.largeTitle.bold())
                HStack(spacing: 36) {
                    stat("⭐ Level", "\(store.level)")
                    stat("✨ XP", "\(store.s.xp)")
                    stat("🪙 Coins", "\(store.s.coins)")
                }
                Text("Title: \(store.levelTitle)").font(.title3)
                if store.chestReady {
                    Button { withAnimation { store.openChest() } } label: { Label("Open today's reward", systemImage: "gift.fill") }
                        .buttonStyle(.borderedProminent).tint(.pink).controlSize(.large)
                } else {
                    Text(store.s.chest == store.today ? "🎁 \(store.s.chestText)" : "Check in on any streak today to unlock your daily reward.")
                        .foregroundStyle(.secondary)
                }
                Text("Badges").font(.headline)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))], spacing: 12) {
                    ForEach(badgeList) { b in
                        let on = b.earned(store)
                        VStack(spacing: 4) {
                            Image(systemName: on ? b.icon : "lock.fill").font(.title)
                                .foregroundStyle(on ? Color.orange : Color.gray)
                            Text(b.name).font(.caption.bold())
                            Text(b.detail).font(.caption2).foregroundStyle(.secondary)
                        }
                        .padding(10).frame(maxWidth: .infinity)
                        .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
                        .opacity(on ? 1 : 0.5)
                    }
                }
                Text("Points and badges are only a helper. Make your intention for Allah alone.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(28)
        }
    }

    func stat(_ t: String, _ v: String) -> some View {
        VStack { Text(v).font(.system(size: 30, weight: .bold)); Text(t).font(.caption).foregroundStyle(.secondary) }
    }
}

// MARK: - Export
struct ExportView: View {
    @EnvironmentObject var store: Store
    var slug: String { store.cfg.slug }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Export").font(.largeTitle.bold())
            Text("Save your data as CSV, JSON, text, or an SQLite schema with data.").foregroundStyle(.secondary)
            HStack {
                Button("Streaks CSV") { saveFile(name: "\(slug)-streaks.csv", content: store.csvStreaks()) }
                Button("Check-ins CSV") { saveFile(name: "\(slug)-checkins.csv", content: store.csvCheckins()) }
                Button("JSON") { saveFile(name: "\(slug).json", content: store.exportJSON()) }
                Button("Text report") { saveFile(name: "\(slug)-report.txt", content: store.textReport()) }
                Button("SQLite schema (.sql)") { saveFile(name: "\(slug).sql", content: store.sqlSchema()) }
            }
            Text("Voice notes stay as audio files in: \(store.audioDir.path)").font(.caption).foregroundStyle(.secondary)
            Spacer()
        }
        .padding(28)
    }
}

// MARK: - Reminders
struct RemindersView: View {
    @EnvironmentObject var store: Store
    let cols = [GridItem(.adaptive(minimum: 130))]
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Daily reminders").font(.largeTitle.bold())
            Text("Pick when to be reminded. At least one always stays on.").foregroundStyle(.secondary)
            LazyVGrid(columns: cols, spacing: 12) {
                ForEach(Store.slots, id: \.self) { h in
                    let on = store.s.hours.contains(h)
                    Button { store.toggle(h) } label: {
                        Text(Store.label(h)).frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(on ? Color(hex: store.cfg.colorHex) : .gray)
                }
            }
            Button("Allow notifications") { store.requestAndSchedule() }
            Spacer()
        }
        .padding(30)
    }
}

// MARK: - Share
struct ShareView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Share").font(.largeTitle.bold())
            Text("Tell others. A good habit is better when shared.").foregroundStyle(.secondary)
            GroupBox { Text(store.shareText).padding(8).textSelection(.enabled) }
            HStack {
                ShareLink(item: store.shareText) { Label("Share this app", systemImage: "square.and.arrow.up") }
                Button("Copy message") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(store.shareText, forType: .string)
                }
            }
            Text("To share one streak, open Streaks, then the menu on the streak, then Share.").font(.caption).foregroundStyle(.secondary)
            Spacer()
        }
        .padding(30)
    }
}

// MARK: - Optional pages
struct ContactView: View {
    @EnvironmentObject var store: Store
    func open(_ s: String) { if let u = URL(string: s) { NSWorkspace.shared.open(u) } }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Contact").font(.largeTitle.bold())
            if !store.cfg.email.trimmed.isEmpty {
                HStack {
                    Image(systemName: "envelope.fill")
                    Text(store.cfg.email).textSelection(.enabled)
                    Button("Email") { open("mailto:" + store.cfg.email.trimmed) }
                }
            }
            if !store.cfg.phone.trimmed.isEmpty {
                HStack {
                    Image(systemName: "phone.fill")
                    Text(store.cfg.phone).textSelection(.enabled)
                    Button("Message") { open("sms:" + store.cfg.phone.trimmed.replacingOccurrences(of: " ", with: "")) }
                    Button("Call") { open("tel:" + store.cfg.phone.trimmed.replacingOccurrences(of: " ", with: "")) }
                }
            }
            Spacer()
        }
        .padding(30)
    }
}

struct BlogView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        VStack {
            if let u = URL(string: store.cfg.blogURL.trimmed), u.scheme != nil {
                HStack {
                    Text("Blog").font(.title.bold())
                    Spacer()
                    Button("Open in browser") { NSWorkspace.shared.open(u) }
                }
                .padding()
                WebView(url: u).id(u)
            } else {
                Text("No blog URL set.").foregroundStyle(.secondary)
            }
        }
    }
}

struct SocialView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        List(store.cfg.socials) { l in
            HStack {
                Image(systemName: "link")
                VStack(alignment: .leading) {
                    Text(l.label).font(.headline)
                    Text(l.url).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Open") { if let u = URL(string: l.url.trimmed) { NSWorkspace.shared.open(u) } }
            }
            .padding(.vertical, 4)
        }
    }
}

// MARK: - About
struct AboutView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("\(store.cfg.emoji) \(store.cfg.name)").font(.largeTitle.bold())
            Text(store.cfg.tagline)
            if !store.cfg.repoURL.isEmpty {
                Link(store.cfg.repoURL, destination: URL(string: store.cfg.repoURL)!)
            }
            Text("Your data is stored on this Mac in: \(store.dir.path)").font(.caption).foregroundStyle(.secondary)
            Divider()
            Text("Built with Streak Forge. This app is a reminder, not a source of religious rulings. Please verify hadith wording and gradings with a qualified scholar. Points and badges are only a helper: intend everything for Allah alone.")
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(30)
    }
}

// MARK: - Onboarding
struct OnboardingView: View {
    @EnvironmentObject var store: Store
    @State private var page = 0

    var pages: [(String, String)] {
        [(store.cfg.name, store.cfg.tagline),
         ("Why", store.cfg.why),
         ("Streaks, rewards and reminders", "Create streaks, check in daily, earn XP, coins and badges, and get reminders. Add notes and voice notes along the way.")]
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text(store.cfg.emoji).font(.system(size: 90))
            Text(pages[page].0).font(.largeTitle.bold()).multilineTextAlignment(.center)
            Text(pages[page].1).font(.title3).multilineTextAlignment(.center)
                .frame(maxWidth: 560).foregroundStyle(.secondary)
            Spacer()
            HStack {
                ForEach(0..<pages.count, id: \.self) { i in
                    Circle().fill(i == page ? Color(hex: store.cfg.colorHex) : Color.gray.opacity(0.4)).frame(width: 8, height: 8)
                }
            }
            Button(page == pages.count - 1 ? "Begin" : "Next") {
                if page == pages.count - 1 {
                    store.requestAndSchedule()
                    store.s.onboarded = true
                } else {
                    withAnimation { page += 1 }
                }
            }
            .buttonStyle(.borderedProminent).controlSize(.large)
            .tint(Color(hex: store.cfg.colorHex))
            .keyboardShortcut(.defaultAction)
            .padding(.bottom, 30)
        }
        .padding()
    }
}
