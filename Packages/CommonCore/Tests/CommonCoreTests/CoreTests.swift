import Foundation
import Testing
@testable import CommonCore

private let t0 = Date(timeIntervalSince1970: 1_800_000_000)
private func fact(_ id: String, _ subject: String = "Geography", level: Int = 3) -> Fact {
    Fact(id: id, topic: "T", subject: subject, level: level, kind: .fact, statement: "s", detail: "d", source: nil, importance: 1)
}

@Suite struct AnswerCheckerTests {
    @Test func forgivesCaseAccentsArticlesAndTypos() {
        #expect(AnswerChecker.matches("the são paulo", accepted: ["Sao Paulo"]))
        #expect(AnswerChecker.matches("Missisippi", accepted: ["Mississippi"]))
        #expect(AnswerChecker.matches("Pacfiic", accepted: ["Pacific"]))
    }
    @Test func staysStrictWhereItMatters() {
        #expect(!AnswerChecker.matches("1914", accepted: ["1915"]))
        #expect(!AnswerChecker.matches("Iraq", accepted: ["Iran"]))
        #expect(!AnswerChecker.matches("", accepted: ["Iran"]))
    }
    @Test func listItemsMatchOnceAndExactWins() {
        let items = [["North Carolina"], ["South Carolina"], ["Eastern", "Eastern Time"]]
        #expect(AnswerChecker.matchIndex("south carolina", in: items, excluding: []) == 1)
        #expect(AnswerChecker.matchIndex("south carolina", in: items, excluding: [1]) == nil)
        #expect(AnswerChecker.matchIndex("eastern time", in: items, excluding: []) == 2)
    }
    @Test func numbersAndDistance() {
        #expect(AnswerChecker.parseNumber(" 1,776 ") == 1776)
        #expect(AnswerChecker.parseNumber("nan") == nil)
        let km = AnswerChecker.distanceKm(40.71, -74.0, 51.51, -0.13)
        #expect(km > 5500 && km < 5620)
    }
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
    private let questions = [
        Question(id: "c1", factID: "f", prompt: "", format: .choice(answer: "a", wrong: ["b"])),
        Question(id: "o", factID: "f", prompt: "", format: .order(items: ["a", "b"])),
        Question(id: "t1", factID: "f", prompt: "", format: .type(accepted: ["a"])),
        Question(id: "t2", factID: "f", prompt: "", format: .type(accepted: ["b"])),
    ]
    @Test func demandRisesAndQuestionsRotate() {
        #expect(SessionBuilder.pick(questions, stability: nil, recent: [])?.id == "c1")
        #expect(SessionBuilder.pick(questions, stability: 2, recent: ["c1"])?.id == "o")
        #expect(SessionBuilder.pick(questions, stability: 30, recent: ["t1", "o"])?.id == "t2")
        #expect(SessionBuilder.pick(questions, stability: 30, recent: ["t2", "t1"])?.id == "t1")
    }
    @Test func spreadSeparatesSubjects() {
        let mixed = SessionBuilder.spread([fact("1", "A"), fact("2", "A"), fact("3", "A"), fact("4", "B"), fact("5", "C")])
        #expect(zip(mixed, mixed.dropFirst()).allSatisfy { $0.subject != $1.subject })
        #expect(mixed.count == 5)
    }
    @Test func progressRoundTripsAndRepeatsDoNotReschedule() throws {
        let store = try ProgressStore(path: nil), scheduler = Scheduler(fuzz: false), f = fact("f")
        let state = try scheduler.review(nil, outcome: .missed, level: 3, now: t0)
        try store.record(fact: f, questionID: "c1", outcome: .missed, memory: state, now: t0)
        try store.record(fact: f, questionID: "o", outcome: .knew, memory: nil, now: t0.addingTimeInterval(60))
        #expect(try store.memory(factID: "f") == state)
        #expect(try store.gaps() == ["f"])
        #expect(try store.recentQuestionIDs(factID: "f") == ["o", "c1"])
        #expect(try store.dueCount(before: t0) == 0)
        #expect(try store.dueCount(before: state.due) == 1)
        #expect(try store.progressBySubject()["Geography"]?.met == 1)
    }
    @Test func decodesEveryFormat() throws {
        let samples = [
            #"{"format":"choice","answer":"a","wrong":["b"]}"#, #"{"format":"type","accepted":["a"]}"#,
            #"{"format":"list","items":[["a"]]}"#, #"{"format":"order","items":["a","b"]}"#,
            #"{"format":"number","value":5,"tolerance":1}"#, #"{"format":"map","latitude":1,"longitude":2,"radiusKm":3}"#,
            #"{"format":"sort","groups":[{"name":"g","items":["a"]}]}"#, #"{"format":"recall","answer":"a"}"#,
        ]
        for sample in samples { _ = try JSONDecoder().decode(Question.Format.self, from: Data(sample.utf8)) }
    }
}

@Suite struct GraderTests {
    @Test func partialCreditIsShaky() {
        #expect(Grader.list(found: 4, of: 4) == .knew && Grader.list(found: 3, of: 4) == .shaky && Grader.list(found: 1, of: 4) == .missed)
        #expect(Grader.order(["a", "c", "b", "d"], correct: ["a", "b", "c", "d"]) == .shaky)
        #expect(Grader.order(["d", "b", "c", "a"], correct: ["a", "b", "c", "d"]) == .missed)
        #expect(Grader.sort(wrong: 1, of: 6) == .shaky && Grader.sort(wrong: 1, of: 3) == .missed)
        #expect(Grader.number(3.14, value: 3.14, tolerance: 0) == .knew)
        #expect(Grader.map(distanceKm: 700, radiusKm: 600) == .shaky)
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
        #expect(first.count == 12 && first.allSatisfy { $0.isNew && $0.question.format.demand == 0 })
        #expect(Set(first.map(\.fact.subject)).count >= 8)
        for card in first {
            let state = try scheduler.review(nil, outcome: .knew, level: card.fact.level, now: t0)
            try progress.record(fact: card.fact, questionID: card.question.id, outcome: .knew, memory: state, now: t0)
        }
        let second = try builder.daily(now: t0.addingTimeInterval(86_400 * 60))
        #expect(second.filter(\.isNew).count == 4 && second.count == 12)
        #expect(Set(second.map(\.fact.id)).count == 12)
    }

    @Test(.enabled(if: isBuilt)) func mapQuestionsCanBeLeftOut() throws {
        let content = try ContentStore(path: Self.path)
        let nigeria = try #require(try content.facts(ids: ["africa/nigeria"]).first)
        let all = try content.questions(factID: nigeria.id)
        #expect(all.contains { $0.format.name == "map" })
        let builder = SessionBuilder(content: content, progress: try ProgressStore(path: nil), includeMaps: false)
        #expect(try !builder.questions(for: nigeria.id).contains { $0.format.name == "map" })
    }
}
