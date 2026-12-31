import CommonCore
import Foundation
import Observation

/// One round of play.
@MainActor @Observable
final class Session: Identifiable {
    struct Verdict: Equatable {
        var outcome: Outcome
        /// What the learner answered, when it's worth showing back.
        var given: String?
        var skipped = false
    }

    let title: String
    private(set) var queue: [QuizCard]
    private(set) var index = 0
    private(set) var verdict: Verdict?
    private(set) var results: [(fact: Fact, outcome: Outcome, wasNew: Bool)] = []

    @ObservationIgnored private unowned let app: AppModel
    private var attempts: [String: Int] = [:]
    private let repeatsMissed: Bool
    private static let maxAttempts = 4

    init(title: String, cards: [QuizCard], app: AppModel, repeatsMissed: Bool = true) {
        self.repeatsMissed = repeatsMissed
        self.title = title
        queue = cards
        self.app = app
    }

    var card: QuizCard? { index < queue.count ? queue[index] : nil }
    var isFinished: Bool { card == nil }
    var isRetry: Bool { card.map { attempts[$0.fact.id, default: 0] > 0 } ?? false }
    var fraction: Double { queue.isEmpty ? 1 : Double(index) / Double(queue.count) }

    func answer(_ outcome: Outcome, given: String? = nil) {
        guard verdict == nil else { return }
        verdict = Verdict(outcome: outcome, given: given)
    }

    func skip() {
        guard verdict == nil else { return }
        verdict = Verdict(outcome: .missed, skipped: true)
    }

    /// Saves the result and moves on. `outcome` lets the learner refine the verdict.
    func advance(as outcome: Outcome? = nil) {
        guard let card, let verdict else { return }
        let final = outcome ?? verdict.outcome
        app.attempt { try record(card, final) }
        self.verdict = nil
        index += 1
    }

    /// Leaving while feedback is showing still keeps that answer.
    func close() {
        if verdict != nil { advance() }
        app.session = nil
    }

    private func record(_ card: QuizCard, _ outcome: Outcome) throws {
        let fact = card.fact
        let isFirst = attempts[fact.id] == nil
        attempts[fact.id, default: 0] += 1
        if isFirst { results.append((fact, outcome, card.isNew)) }
        if repeatsMissed, outcome == .missed, attempts[fact.id]! < Self.maxAttempts {
            queue.insert(try app.builder.retry(card), at: min(index + 4, queue.count))
        }
        let now = Date.now
        let memory = isFirst
            ? try app.scheduler.review(app.progress.memory(factID: fact.id), outcome: outcome, level: fact.level, now: now)
            : nil
        try app.progress.record(fact: fact, questionID: card.question.id, outcome: outcome, memory: memory, now: now)
    }
}
