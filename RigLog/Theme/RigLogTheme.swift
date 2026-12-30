import SwiftUI

enum RigLogTheme {
    static let accent = Color("AccentColor")
    static let forest = Color(red: 0.122, green: 0.420, blue: 0.227)
    static let forestDark = Color(red: 0.239, green: 0.608, blue: 0.431)
    static let clay = Color(red: 0.769, green: 0.361, blue: 0.227)
    static let sand = Color(red: 0.925, green: 0.910, blue: 0.863)
    static let overdue = Color.red
    static let dueSoon = Color.orange
    static let upcoming = Color.accentColor

    static func urgencyColor(_ urgency: ReminderUrgency) -> Color {
        switch urgency {
        case .overdue: return overdue
        case .dueSoon: return dueSoon
        case .upcoming: return upcoming
        case .unscheduled: return .secondary
        }
    }
}

struct RigLogCardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding()
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

extension View {
    func rigLogCard() -> some View {
        modifier(RigLogCardBackground())
    }
}
