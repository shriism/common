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

    func playDaily() { play("Today's round") { try $0.daily(size: Settings.roundSize, now: .now) } }
    func playGaps() { play("Fix your gaps") { try $0.gaps() } }
    func play(topic: String) { play(topic) { try $0.topic(topic, now: .now) } }
    func play(subject: String) { play(subject) { try $0.subject(subject) } }

    private func play(_ title: String, _ build: (SessionBuilder) throws -> [QuizCard]) {
        attempt {
            let cards = try build(builder)
            if !cards.isEmpty { session = Session(title: title, cards: cards, app: self) }
        }
    }

    func attempt(_ work: () throws -> Void) {
        do { try work() } catch { problem = error.localizedDescription }
    }

    #if DEBUG
    /// One question of every format, for checking the interface.
    private func openGallery() throws {
        var found: [String: QuizCard] = [:]
        // Africa goes first so that the UI test always gets the same multiple-choice question.
        let titles = ["Africa"] + (try content.topics(subject: nil).filter { $0.facts > 0 }.map(\.title))
        for title in titles {
            for fact in try content.facts(topic: title) {
                for question in try content.questions(factID: fact.id) where found[question.format.name] == nil {
                    found[question.format.name] = QuizCard(fact: fact, question: question, isNew: question.format.demand == 0)
                }
            }
        }
        let order = ["choice", "type", "list", "order", "sort", "number", "recall", "map"]
        session = Session(title: "Gallery", cards: order.compactMap { found[$0] }, app: self, repeatsMissed: false)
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
