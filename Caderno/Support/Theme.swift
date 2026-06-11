import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

// Modo de tema escolhido pelo usuário (Sistema segue o macOS/iOS).
enum ThemeMode: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "Sistema"
        case .light: return "Claro"
        case .dark: return "Escuro"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// Paleta "papel quente" do Caderno — cada cor resolve dinamicamente
// para a variante clara ou escura conforme a aparência ativa.
enum Paper {
    static let background = Color(light: "#F5F0E8", dark: "#211D17")
    static let card = Color(light: "#FDFBF7", dark: "#2C2720")
    static let accent = Color(light: "#C9A87C", dark: "#C9A87C")
    static let accentDark = Color(light: "#A8865C", dark: "#DABE94")
    static let ink = Color(light: "#3D362C", dark: "#EAE3D6")
    static let inkSecondary = Color(light: "#7A7164", dark: "#A39A8A")
    static let line = Color(light: "#E5DDCF", dark: "#3B352B")

    static let work = Color(light: "#8A9A7B", dark: "#9BB08A")     // sálvia
    static let personal = Color(light: "#B07D8C", dark: "#C492A2") // rosa queimado

    static let priorityHigh = Color(light: "#C26D5C", dark: "#D58372")
    static let priorityMedium = accent
    static let priorityLow = work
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
    // Cor dinâmica: resolve o hex claro ou escuro conforme a aparência.
    init(light: String, dark: String) {
        #if os(macOS)
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(Color(hex: isDark ? dark : light))
        })
        #else
        self.init(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
        #endif
    }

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
