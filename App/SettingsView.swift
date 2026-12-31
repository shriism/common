import SwiftUI
import UserNotifications

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Settings.roundSizeKey) private var roundSize = 12
    @AppStorage("reminderOn") private var reminderOn = false
    @AppStorage("reminderMinutes") private var reminderMinutes = 19 * 60
    @State private var wasDenied = false

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: reminderMinutes / 60, minute: reminderMinutes % 60, second: 0, of: .now) ?? .now
        } set: {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: $0)
            reminderMinutes = (parts.hour ?? 19) * 60 + (parts.minute ?? 0)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Daily round") {
                    Picker("Length", selection: $roundSize) {
                        Text("Short, 8 cards").tag(8)
                        Text("Regular, 12 cards").tag(12)
                        Text("Long, 20 cards").tag(20)
                    }
                }
                Section {
                    Toggle("Daily reminder", isOn: $reminderOn)
                    if reminderOn { DatePicker("Time", selection: time, displayedComponents: .hourAndMinute) }
                } footer: {
                    if wasDenied { Text("Notifications are off for Common. Turn them on in the Settings app, then try again.") }
                }
                Section("About the content") {
                    Text("Topics come from Wikipedia's Vital Articles, by Wikipedia contributors. Questions are written for this app, and each fact links to its source.")
                        .font(.subheadline)
                    Link("Vital Articles on Wikipedia", destination: URL(string: "https://en.wikipedia.org/wiki/Wikipedia:Vital_articles")!)
                    Link("CC BY-SA 4.0 license", destination: URL(string: "https://creativecommons.org/licenses/by-sa/4.0/")!)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
            .onChange(of: reminderOn) { Task { await updateReminder() } }
            .onChange(of: reminderMinutes) { Task { await updateReminder() } }
        }
    }

    private func updateReminder() async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["daily"])
        guard reminderOn else { return }
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else {
            wasDenied = true
            reminderOn = false
            return
        }
        wasDenied = false
        let content = UNMutableNotificationContent()
        content.title = "Your daily round is ready"
        content.body = "A few minutes keeps what you've learned."
        content.sound = .default
        let when = DateComponents(hour: reminderMinutes / 60, minute: reminderMinutes % 60)
        try? await center.add(UNNotificationRequest(identifier: "daily", content: content,
                                                    trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true)))
    }
}
