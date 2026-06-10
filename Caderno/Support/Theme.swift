import SwiftUI

// Paleta "papel quente" do Caderno.
enum Paper {
    static let background = Color(hex: "#F5F0E8")
    static let card = Color(hex: "#FDFBF7")
    static let accent = Color(hex: "#C9A87C")
    static let accentDark = Color(hex: "#A8865C")
    static let ink = Color(hex: "#3D362C")
    static let inkSecondary = Color(hex: "#7A7164")
    static let line = Color(hex: "#E5DDCF")

    static let work = Color(hex: "#8A9A7B")     // sálvia
    static let personal = Color(hex: "#B07D8C") // rosa queimado

    static let priorityHigh = Color(hex: "#C26D5C")
    static let priorityMedium = Color(hex: "#C9A87C")
    static let priorityLow = Color(hex: "#8A9A7B")
}

// Cores disponíveis para blocos de rotina.
struct BlockPalette {
    static let all: [(name: String, hex: String)] = [
        ("Âmbar", "#C9A87C"),
        ("Sálvia", "#8A9A7B"),
        ("Ardósia", "#7B8A9A"),
        ("Rosa", "#B07D8C"),
        ("Lavanda", "#9A8AB0"),
        ("Chumbo", "#6E6A63"),
    ]
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >> 8) & 0xFF) / 255
        let b = Double(value & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

extension Font {
    static var paperTitle: Font { .system(.title, design: .serif).weight(.semibold) }
    static var paperTitle2: Font { .system(.title2, design: .serif).weight(.semibold) }
    static var paperHeadline: Font { .system(.headline, design: .serif) }
}

// Formatadores pt-BR compartilhados.
enum PTBR {
    static let locale = Locale(identifier: "pt_BR")

    static func longDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "EEEE, d 'de' MMMM"
        return formatter.string(from: date).capitalizedFirst
    }

    static func mediumDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "d 'de' MMMM 'de' yyyy"
        return formatter.string(from: date)
    }

    static func shortTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    static func weekdayName(_ index: Int) -> String {
        let names = ["domingo", "segunda-feira", "terça-feira", "quarta-feira",
                     "quinta-feira", "sexta-feira", "sábado"]
        return names[max(0, min(6, index))]
    }
}

extension String {
    var capitalizedFirst: String {
        guard let first = first else { return self }
        return first.uppercased() + dropFirst()
    }
}
