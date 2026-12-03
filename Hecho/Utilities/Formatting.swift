import Foundation

extension Date {
    /// "Today", "Tomorrow", "in 11 days", "in 3 months", "2 days ago".
    var relativeDayLabel: String {
        let cal = Calendar.current
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: .now), to: cal.startOfDay(for: self)).day ?? 0
        switch days {
        case 0: return "Today"
        case 1: return "Tomorrow"
        case -1: return "Yesterday"
        case 2..<45: return "in \(days) days"
        case 45...: return "in \(Int((Double(days) / 30).rounded())) months"
        case (-45)...(-2): return "\(-days) days ago"
        default: return formatted(.dateTime.month(.abbreviated).year())
        }
    }

    var shortDate: String { formatted(.dateTime.month(.abbreviated).day().year()) }
    var longDate: String { formatted(.dateTime.weekday(.wide).month(.wide).day()) }
}

extension Decimal {
    var currencyString: String {
        formatted(.currency(code: Locale.current.currency?.identifier ?? "USD").precision(.fractionLength(0)))
    }
}

enum Greeting {
    static func forNow(_ date: Date = .now) -> String {
        switch Calendar.current.component(.hour, from: date) {
        case 5..<12: "Good morning"
        case 12..<17: "Good afternoon"
        case 17..<22: "Good evening"
        default: "Hello, night owl"
        }
    }
}
