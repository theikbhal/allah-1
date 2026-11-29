import SwiftUI
import AppKit

struct Verse: Codable, Hashable, Identifiable {
    var title: String
    var text: String
    var source: String
    var id: String { title + "|" + source }
}

struct SocialLink: Codable, Hashable, Identifiable {
    var label: String
    var url: String
    var id: String { label + "|" + url }
}

struct Config: Codable {
    var slug = "streaks"
    var name = "My Streaks"
    var tagline = "Show up every day. Small steps, every day."
    var emoji = "🔥"
    var iconText = "S"
    var iconStyle = "emoji"          // emoji, text, symbol
    var symbol = "flame.fill"
    var colorHex = "#F2711C"
    var color2Hex = "#A52A1D"
    var why = "I want to become consistent in what matters. Every day I show up is a vote for the person I want to become, a step toward pleasing Allah, and a benefit to my family."
    var benefits: [String] = [
        "Builds discipline and self-trust",
        "Small daily steps compound over time",
        "Makes progress visible and keeps motivation alive",
        "Reduces procrastination and decision fatigue",
        "Leaves a good habit as a legacy for my family"
    ]
    var verses: [Verse] = [
        Verse(title: "Consistency", text: "The most beloved deeds to Allah are the most consistent, even if small.", source: "Sahih al-Bukhari 6464, Sahih Muslim 783"),
        Verse(title: "Strive", text: "Strive for what benefits you, seek help from Allah and do not give up.", source: "Sahih Muslim 2664"),
        Verse(title: "Patience", text: "O you who believe, be patient, be steadfast, remain ready, and fear Allah that you may succeed.", source: "Quran 3:200"),
        Verse(title: "Effort", text: "Man will have nothing except what he strives for.", source: "Quran 53:39"),
        Verse(title: "Change", text: "Allah does not change the condition of a people until they change what is in themselves.", source: "Quran 13:11"),
        Verse(title: "Ease", text: "Indeed, with hardship comes ease.", source: "Quran 94:5-6")
    ]
    var videos: [String] = []
    var enableContact = false
    var email = ""
    var phone = ""
    var enableBlog = false
    var blogURL = ""
    var enableSocial = false
    var socials: [SocialLink] = []
    var defaultHours: [Int] = [8]
    var repoURL = ""
}

extension Config {
    static func load() -> Config {
        if let u = Bundle.main.url(forResource: "config", withExtension: "json"),
           let d = try? Data(contentsOf: u),
           let c = try? JSONDecoder().decode(Config.self, from: d) {
            return c
        }
        return Config()
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

extension Color {
    init(hex: String) {
        let h = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var v: UInt64 = 0
        Scanner(string: h).scanHexInt64(&v)
        self.init(red: Double((v >> 16) & 255) / 255,
                  green: Double((v >> 8) & 255) / 255,
                  blue: Double(v & 255) / 255)
    }

    var hex: String {
        let c = NSColor(self).usingColorSpace(.sRGB) ?? NSColor.orange
        let r = Int((c.redComponent * 255).rounded())
        let g = Int((c.greenComponent * 255).rounded())
        let b = Int((c.blueComponent * 255).rounded())
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
