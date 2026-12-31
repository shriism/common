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
                Section {
                    Picker("Cards per round", selection: $roundSize) {
                        Text("8").tag(8)
                        Text("12").tag(12)
                        Text("20").tag(20)
                    }
                }
                Section {
                    Toggle("Reminder", isOn: $reminderOn)
                    if reminderOn { DatePicker("Time", selection: time, displayedComponents: .hourAndMinute) }
                } footer: {
                    if wasDenied { Text("Allow notifications in iOS Settings.") }
                }
                Section("Sources") {
                    Link("Wikipedia Vital Articles", destination: URL(string: "https://en.wikipedia.org/wiki/Wikipedia:Vital_articles")!)
                    Link("CC BY-SA 4.0", destination: URL(string: "https://creativecommons.org/licenses/by-sa/4.0/")!)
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
        content.title = "Time to play"
        content.sound = .default
        let when = DateComponents(hour: reminderMinutes / 60, minute: reminderMinutes % 60)
        try? await center.add(UNNotificationRequest(identifier: "daily", content: content,
                                                    trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true)))
    }
}
