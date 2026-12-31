import CommonCore
import SwiftUI

struct TodayView: View {
    @Environment(AppModel.self) private var model
    @State private var showsSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    round
                    StreakPanel(streak: model.streak, activeDays: model.activeDays)
                    if model.gapCount > 0 {
                        Button(action: model.playGaps) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Fix your gaps").font(.headline)
                                    Text("Practice what you missed last time: \(model.gapCount)").font(.subheadline).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.secondary)
                            }
                            .panel()
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Today")
            .toolbar {
                Button("Settings", systemImage: "gearshape") { showsSettings = true }
            }
            .sheet(isPresented: $showsSettings) { SettingsView() }
        }
    }

    private var hasCards: Bool { model.dueCount + model.newCount > 0 }

    private var round: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 5) {
                ForEach(model.subjects.filter { $0.facts > 0 }) { subject in
                    let style = SubjectStyle.of(subject.name)
                    Image(systemName: style.symbol).font(.caption).frame(maxWidth: .infinity, minHeight: 28)
                        .background(style.color, in: .rect(cornerRadius: 8))
                }
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).font(.largeTitle.bold())
                Text(subtitle).font(.body).opacity(0.9)
            }
            if hasCards {
                Button(model.streak.playedToday ? "Play another round" : "Start", action: model.playDaily)
                    .buttonStyle(TileButtonStyle(tint: .brand))
                    .accessibilityIdentifier("play")
            }
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.brand, in: .rect(cornerRadius: 28))
    }

    private var title: String {
        if !hasCards { return "All caught up" }
        return model.streak.playedToday ? "Done for today" : "Your daily round"
    }

    private var subtitle: String {
        if !hasCards { return "You've met every fact in the library. Reviews will appear here when they're due." }
        switch (model.dueCount, model.newCount) {
        case (0, let new): return "\(new) new facts to discover"
        case (let due, 0): return "\(due) ready to review"
        case (let due, let new): return "\(due) ready to review, \(new) new to discover"
        }
    }
}

struct StreakPanel: View {
    let streak: Streak
    let activeDays: Set<Day>

    var body: some View {
        let today = Day(.now)
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text(streak.days == 0 ? "Start a streak today" : "\(streak.days)-day streak").font(.title2.bold())
                Spacer()
                if streak.restDays > 0 {
                    Label("\(streak.restDays) rest", systemImage: "moon.zzz.fill").font(.subheadline).foregroundStyle(.secondary)
                        .accessibilityLabel("\(streak.restDays) rest days saved")
                }
            }
            HStack {
                ForEach((0..<7).reversed(), id: \.self) { back in
                    let day = today.adding(-back), played = activeDays.contains(day)
                    let date = Calendar.current.date(byAdding: .day, value: -back, to: .now)!
                    VStack(spacing: 8) {
                        Image(systemName: played ? "checkmark.circle.fill" : "circle")
                            .font(.title2).foregroundStyle(played ? Color.accentColor : Color(.tertiaryLabel))
                        Text(date.formatted(.dateTime.weekday(.narrow))).font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement()
                    .accessibilityLabel("\(date.formatted(.dateTime.weekday(.wide))), \(played ? "played" : "not played")")
                }
            }
            Text("Seven days played earns a rest day, used automatically if you miss one.")
                .font(.footnote).foregroundStyle(.secondary)
        }
        .panel()
    }
}
