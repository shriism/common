import Foundation
import Testing
@testable import CommonCore

private let t0 = Date(timeIntervalSince1970: 1_800_000_000)
private func fact(_ id: String, _ subject: String = "Geography", level: Int = 3) -> Fact {
    Fact(id: id, title: "t", topic: "T", subject: subject, level: level, kind: .fact, statement: "s", detail: "d", source: nil, importance: 1)
}

@Suite struct SchedulerTests {
    let scheduler = Scheduler(fuzz: false)
    @Test func strongerAnswersWaitLonger() throws {
        let due = try [Outcome.missed, .shaky, .knew, .instant].map { try scheduler.review(nil, outcome: $0, level: 3, now: t0).due }
        #expect(due == due.sorted() && due.first! > t0 && due.last! > due.first!)
    }
    @Test func intervalsGrowThenLapseShrinks() throws {
        let first = try scheduler.review(nil, outcome: .knew, level: 3, now: t0)
        let second = try scheduler.review(first, outcome: .knew, level: 3, now: first.due)
        #expect(second.stability > first.stability)
        let lapsed = try scheduler.review(second, outcome: .missed, level: 3, now: second.due)
        #expect(lapsed.stability < second.stability && lapsed.lapses == 1)
        #expect(scheduler.recallProbability(second, now: second.due) < 0.95)
    }
    @Test func optionsMatchTheReviewsTheyPreview() throws {
        let state = try scheduler.review(nil, outcome: .knew, level: 3, now: t0)
        let options = try scheduler.options(state, level: 3, now: state.due)
        #expect(options.count == 4)
        for (outcome, next) in options {
            #expect(try scheduler.review(state, outcome: outcome, level: 3, now: state.due) == next)
        }
    }
    @Test func obscureTopicsAreReviewedLessOften() throws {
        let core = try scheduler.review(nil, outcome: .instant, level: 1, now: t0)
        let obscure = try scheduler.review(nil, outcome: .instant, level: 5, now: t0)
        #expect(obscure.due > core.due)
    }
}

@Suite struct StreakTests {
    let today = Day(key: "2026-03-10")!
    private func streak(_ offsets: some Sequence<Int>) -> Streak {
        Streak(activeDays: Set(offsets.map { today.adding(-$0) }), today: today)
    }
    @Test func countsDaysAndAllowsTodayToBePending() {
        #expect(streak(0..<3).days == 3)
        let pending = streak(1..<4)
        #expect(pending.days == 3 && !pending.playedToday)
    }
    @Test func missedDayBreaksOrUsesRestDay() {
        #expect(streak([0, 2, 3]).days == 1)
        let saved = streak([0] + Array(2..<9))
        #expect(saved.days == 8 && saved.restDays == 0)
    }
    @Test func dayArithmeticCrossesMonthsAndDST() {
        #expect(Day(key: "2026-03-01")!.adding(-1).key == "2026-02-28")
        #expect(Day(key: "2026-03-07")!.adding(2).key == "2026-03-09")
    }
}

@Suite struct SessionTests {
    @Test func cardsRotateAndUnusedOnesGoFirst() {
        let cards = ["a", "b", "c"].map { Flashcard(id: $0, factID: "f", front: "", back: "") }
        #expect(SessionBuilder.pick(cards, recent: [])?.id == "a")
        #expect(SessionBuilder.pick(cards, recent: ["a"])?.id == "b")
        #expect(SessionBuilder.pick(cards, recent: ["b", "c", "a"])?.id == "a")
    }
    @Test func spreadSeparatesSubjects() {
        let mixed = SessionBuilder.spread([fact("1", "A"), fact("2", "A"), fact("3", "A"), fact("4", "B"), fact("5", "C")])
        #expect(zip(mixed, mixed.dropFirst()).allSatisfy { $0.subject != $1.subject })
        #expect(mixed.count == 5)
    }
    @Test func progressRoundTripsAndRepeatsDoNotReschedule() throws {
        let store = try ProgressStore(path: nil), scheduler = Scheduler(fuzz: false), f = fact("f")
        let state = try scheduler.review(nil, outcome: .missed, level: 3, now: t0)
        try store.record(fact: f, cardID: "c1", outcome: .missed, memory: state, now: t0)
        try store.record(fact: f, cardID: "o", outcome: .knew, memory: nil, now: t0.addingTimeInterval(60))
        #expect(try store.memory(factID: "f") == state)
        #expect(try store.gaps() == ["f"])
        #expect(try store.recentCardIDs(factID: "f") == ["o", "c1"])
        #expect(try store.dueCount(before: t0) == 0)
        #expect(try store.dueCount(before: state.due) == 1)
        #expect(try store.progressBySubject()["Geography"]?.met == 1)
    }
}

/// Runs against the compiled library when it has been built (tools/build_content.py).
@Suite struct LibraryTests {
    static let path = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../../App/Resources/content.sqlite").standardized.path
    static var isBuilt: Bool { FileManager.default.fileExists(atPath: path) }

    @Test(.enabled(if: isBuilt)) func buildsAMixedDailyRoundAndMakesRoomForNewFacts() throws {
        let content = try ContentStore(path: Self.path), progress = try ProgressStore(path: nil), scheduler = Scheduler(fuzz: false)
        let builder = SessionBuilder(content: content, progress: progress)
        let first = try builder.daily(now: t0)
        #expect(first.count == 12 && first.allSatisfy { $0.isNew })
        #expect(Set(first.map(\.fact.subject)).count >= 8)
        for card in first {
            let state = try scheduler.review(nil, outcome: .knew, level: card.fact.level, now: t0)
            try progress.record(fact: card.fact, cardID: card.card.id, outcome: .knew, memory: state, now: t0)
        }
        let second = try builder.daily(now: t0.addingTimeInterval(86_400 * 60))
        #expect(second.filter(\.isNew).count == 4 && second.count == 12)
        #expect(Set(second.map(\.fact.id)).count == 12)
    }

    @Test(.enabled(if: isBuilt)) func mapCardsCanBeLeftOut() throws {
        let content = try ContentStore(path: Self.path)
        #expect(try content.cards(factID: "africa/nigeria").contains { $0.place != nil })
        let builder = SessionBuilder(content: content, progress: try ProgressStore(path: nil), includeMaps: false)
        let offline = try builder.flashcards(for: "africa/nigeria")
        #expect(!offline.isEmpty && offline.allSatisfy { $0.place == nil })
    }
}
