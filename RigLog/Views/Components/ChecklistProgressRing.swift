import SwiftUI

struct ChecklistProgressRing: View {
    let fraction: Double
    var isComplete: Bool = false
    var size: CGFloat = 44

    private var clampedFraction: Double {
        min(max(fraction, 0), 1)
    }

    private var percentLabel: String {
        "\(Int((clampedFraction * 100).rounded()))%"
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.tertiarySystemFill), lineWidth: 5)
            Circle()
                .trim(from: 0, to: clampedFraction)
                .stroke(
                    isComplete ? RigLogTheme.forest : RigLogTheme.accent,
                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.35), value: clampedFraction)
            Text(percentLabel)
                .font(.caption2.weight(.semibold).monospacedDigit())
                .foregroundStyle(.primary)
        }
        .frame(width: size, height: size)
        .accessibilityLabel("Progress")
        .accessibilityValue(percentLabel)
    }
}
