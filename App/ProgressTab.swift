import CommonCore
import SwiftUI

struct ProgressTab: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        stat(model.factsMet, "facts met")
                        stat(model.factsSolid, "solid")
                    }
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("By subject").font(.headline)
                            Text("Solid means you should still remember it in three weeks.").font(.subheadline).foregroundStyle(.secondary)
                        }
                        ForEach(model.subjects.filter { $0.facts > 0 }) { row($0) }
                    }
                    .panel()
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Progress")
        }
    }

    private func stat(_ value: Int, _ label: String) -> some View {
        VStack(alignment: .leading) {
            Text(value, format: .number).font(.largeTitle.bold().monospacedDigit())
            Text(label).font(.subheadline).foregroundStyle(.secondary)
        }
        .panel()
        .accessibilityElement(children: .combine)
    }

    private func row(_ subject: ContentStore.SubjectSummary) -> some View {
        let style = SubjectStyle.of(subject.name), progress = model.mastery[subject.name] ?? .init()
        let total = Double(max(subject.facts, 1))
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(style.short).font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(progress.solid) solid, \(progress.met) of \(subject.facts) met").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.tertiarySystemFill))
                    Capsule().fill(style.color.opacity(0.4)).frame(width: geometry.size.width * Double(progress.met) / total)
                    Capsule().fill(style.color).frame(width: geometry.size.width * Double(progress.solid) / total)
                }
            }
            .frame(height: 10)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}
