import CommonCore
import Foundation
import Network
import Observation

@MainActor @Observable
final class AppModel {
    let content: ContentStore
    let progress: ProgressStore
    let scheduler = Scheduler()

    var session: Session?
    var problem: String?

    private(set) var streak = Streak(activeDays: [], today: Day(.now))
    private(set) var activeDays: Set<Day> = []
    private(set) var dueCount = 0
    private(set) var gapCount = 0
    private(set) var subjects: [ContentStore.SubjectSummary] = []
    private(set) var mastery: [String: ProgressStore.SubjectProgress] = [:]

    private let monitor = NWPathMonitor()
    private var isOnline = true

    var totalFacts: Int { subjects.reduce(0) { $0 + $1.facts } }
    var factsMet: Int { mastery.values.reduce(0) { $0 + $1.met } }
    var factsSolid: Int { mastery.values.reduce(0) { $0 + $1.solid } }
    var newCount: Int { max(0, totalFacts - factsMet) }

    init(content: ContentStore, progress: ProgressStore) {
        self.content = content
        self.progress = progress
        refresh()
        monitor.pathUpdateHandler = { path in
            let online = path.status == .satisfied
            Task { @MainActor [weak self] in self?.isOnline = online }
        }
        monitor.start(queue: .global(qos: .utility))
    }

    static func live() throws -> AppModel {
        guard let library = Bundle.main.path(forResource: "content", ofType: "sqlite") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let folder = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        var path: String? = folder.appending(path: "progress.sqlite").path
        #if DEBUG
        if CommandLine.arguments.contains("-temporaryProgress") { path = nil }
        #endif
        let model = try AppModel(content: ContentStore(path: library), progress: ProgressStore(path: path))
        #if DEBUG
        if CommandLine.arguments.contains("-gallery") { try model.openGallery() }
        #endif
        return model
    }

    func refresh() {
        attempt {
            activeDays = try progress.activeDays()
            streak = Streak(activeDays: activeDays, today: Day(.now))
            dueCount = try progress.dueCount(before: .now)
            gapCount = try progress.gaps().count
            subjects = try content.subjects()
            mastery = try progress.progressBySubject()
        }
    }

    var builder: SessionBuilder { SessionBuilder(content: content, progress: progress, includeMaps: isOnline) }

    func playDaily() { play { try $0.daily(size: Settings.roundSize, now: .now) } }
    func playGaps() { play { try $0.gaps() } }
    func play(topic: String) { play { try $0.topic(topic, now: .now) } }
    func play(subject: String) { play { try $0.subject(subject) } }

    private func play(_ build: (SessionBuilder) throws -> [StudyCard]) {
        attempt {
            let cards = try build(builder)
            if !cards.isEmpty { session = Session(cards: cards, app: self) }
        }
    }

    func attempt(_ work: () throws -> Void) {
        do { try work() } catch { problem = error.localizedDescription }
    }

    #if DEBUG
    /// A text card, a map card and the longest card, for checking the interface.
    private func openGallery() throws {
        var all: [StudyCard] = []
        for topic in try content.topics(subject: nil, limit: 1000) where topic.facts > 0 {
            for fact in try content.facts(topic: topic.title) {
                all += try content.cards(factID: fact.id).map { StudyCard(fact: fact, card: $0, isNew: true) }
            }
        }
        let long = all.max { $0.card.front.count + $0.card.back.count + $0.fact.detail.count < $1.card.front.count + $1.card.back.count + $1.fact.detail.count }
        session = Session(cards: [all.first, all.first { $0.fact.id == "africa/nigeria" && $0.card.place != nil }, long].compactMap { $0 }, app: self)
    }
    #endif
}

enum Settings {
    static let roundSizeKey = "roundSize"
    static var roundSize: Int {
        let saved = UserDefaults.standard.integer(forKey: roundSizeKey)
        return saved > 0 ? saved : 12
    }
}
