import SwiftUI

/// Soft honesty nudge when an active item hasn’t been touched across recent didSomething check-ins.
struct StuckFocusBanner: View {
    let itemTitle: String
    var canSwap: Bool
    let onSwap: () -> Void
    let onKeep: () -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text("Still focused on \(itemTitle)?")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.pbTextPrimary)
                Text(canSwap
                     ? "Swap with something from backlog, or keep it on your shortlist."
                     : "Keep it on your shortlist, or move it to backlog when you’re ready.")
                    .font(.subheadline)
                    .foregroundStyle(Color.pbTextSecondary)

                HStack(spacing: Spacing.s) {
                    Button("Keep", action: onKeep)
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(Color.pbTextPrimary)
                        .background(Color.pbSurfaceMuted, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
                        .buttonStyle(.pressable)

                    Button(canSwap ? "Swap" : "Move to backlog", action: onSwap)
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(Color.pbOnBrand)
                        .background(Color.pbBrand, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
                        .buttonStyle(.pressable)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }
}
