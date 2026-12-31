import CommonCore
import SwiftUI

struct TodayView: View {
    @Environment(AppModel.self) private var model
    @State private var showsSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    round
                    StreakPanel(streak: model.streak, activeDays: model.activeDays)
                    if model.gapCount > 0 {
                        Button(action: model.playGaps) {
                            HStack {
                                Text("Gaps").font(.headline)
                                Spacer()
                                Text(model.gapCount, format: .number).foregroundStyle(.secondary)
                                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                            }
                            .panel()
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Practice facts you missed")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
            .background(Color(.systemGroupedBackground))
            .screenTitle("Today")
            .toolbar {
                Button("Settings", systemImage: "gearshape") { showsSettings = true }
            }
            .sheet(isPresented: $showsSettings) { SettingsView() }
        }
    }

    private var hasCards: Bool { model.dueCount + model.newCount > 0 }

    private var round: some View {
        VStack(spacing: 20) {
            HStack(spacing: 0) {
                stat(model.dueCount, "Due")
                Divider().frame(height: 36)
                stat(model.newCount, "New")
            }
            if hasCards {
                Button(model.streak.playedToday ? "Play again" : "Start", action: model.playDaily)
                    .buttonStyle(ActionStyle(.filled(.brand)))
                    .accessibilityIdentifier("play")
            } else {
                Label("All done", systemImage: "checkmark.circle.fill").font(.headline).foregroundStyle(.green)
            }
        }
        .padding(.top, 4)
        .panel()
    }

    private func stat(_ value: Int, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value, format: .number).font(.system(.largeTitle, design: .rounded, weight: .bold)).monospacedDigit()
            Text(label).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct StreakPanel: View {
    let streak: Streak
    let activeDays: Set<Day>

    var body: some View {
        let today = Day(.now)
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Streak").font(.headline)
                Spacer()
                if streak.restDays > 0 {
                    Label("\(streak.restDays)", systemImage: "moon.zzz.fill").foregroundStyle(.secondary)
                        .accessibilityLabel("\(streak.restDays) rest days saved")
                }
                Label("\(streak.days)", systemImage: "flame.fill")
                    .foregroundStyle(streak.days > 0 ? Color.orange : .secondary)
                    .accessibilityLabel(streak.days == 1 ? "1 day" : "\(streak.days) days")
                    .accessibilityIdentifier("streak")
            }
            .font(.headline.monospacedDigit())
            HStack {
                ForEach((0..<7).reversed(), id: \.self) { back in
                    let day = today.adding(-back), played = activeDays.contains(day)
                    let date = Calendar.current.date(byAdding: .day, value: -back, to: .now)!
                    VStack(spacing: 6) {
                        Text(date.formatted(.dateTime.weekday(.narrow))).font(.caption).foregroundStyle(.secondary)
                        Image(systemName: played ? "checkmark.circle.fill" : "circle")
                            .font(.title3).foregroundStyle(played ? Color.orange : Color(.tertiaryLabel))
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement()
                    .accessibilityLabel("\(date.formatted(.dateTime.weekday(.wide))), \(played ? "played" : "not played")")
                }
            }
        }
        .panel()
    }
}
