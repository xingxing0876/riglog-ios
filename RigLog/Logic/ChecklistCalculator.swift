import Foundation

enum ChecklistCalculator {
    struct Progress: Equatable, Sendable {
        var completed: Int
        var total: Int

        var fraction: Double {
            guard total > 0 else { return 0 }
            return Double(completed) / Double(total)
        }

        var label: String {
            "\(completed) / \(total) completed"
        }

        var isComplete: Bool {
            total > 0 && completed == total
        }
    }

    static func progress(isChecked: [Bool]) -> Progress {
        Progress(
            completed: isChecked.filter { $0 }.count,
            total: isChecked.count
        )
    }

    static func reset(_ isChecked: inout [Bool]) {
        for index in isChecked.indices {
            isChecked[index] = false
        }
    }
}
