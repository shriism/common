import Foundation
import GRDB

/// The learner's own data. Every answer is an append-only log entry with a UUID, so
/// two devices can later merge by exchanging log entries.
public final class ProgressStore: Sendable {
    private let db: DatabaseQueue

    /// Pass nil for an in-memory store.
    public init(path: String?) throws {
        db = try path.map { try DatabaseQueue(path: $0) } ?? DatabaseQueue()
        var migrator = DatabaseMigrator()
        migrator.registerMigration("v1") { db in
            try db.execute(sql: """
                CREATE TABLE memory (
                    fact_id TEXT PRIMARY KEY NOT NULL, subject TEXT NOT NULL,
                    due DOUBLE NOT NULL, stability DOUBLE NOT NULL,
                    state TEXT NOT NULL, updated_at DOUBLE NOT NULL
                );
                CREATE INDEX memory_due ON memory(due);
                CREATE TABLE answer (
                    id TEXT PRIMARY KEY NOT NULL, fact_id TEXT NOT NULL, question_id TEXT NOT NULL,
                    outcome TEXT NOT NULL, scheduled BOOLEAN NOT NULL,
                    answered_at DOUBLE NOT NULL, day TEXT NOT NULL
                );
                CREATE INDEX answer_fact ON answer(fact_id, answered_at);
                CREATE INDEX answer_day ON answer(day);
                """)
        }
        try migrator.migrate(db)
    }

    public func memory(factID: String) throws -> MemoryState? {
        try db.read { db in
            try String.fetchOne(db, sql: "SELECT state FROM memory WHERE fact_id = ?", arguments: [factID])
                .map { try JSONDecoder().decode(MemoryState.self, from: Data($0.utf8)) }
        }
    }

    /// Saves an answer. `memory` is nil for repeat attempts within a session, which
    /// are practice only and must not change the schedule.
    public func record(fact: Fact, questionID: String, outcome: Outcome, memory: MemoryState?, now: Date, calendar: Calendar = .current) throws {
        let encoded = try memory.map { String(decoding: try JSONEncoder().encode($0), as: UTF8.self) }
        try db.write { db in
            try db.execute(sql: "INSERT INTO answer VALUES (?, ?, ?, ?, ?, ?, ?)", arguments: [
                UUID().uuidString, fact.id, questionID, outcome.rawValue, memory != nil,
                now.timeIntervalSince1970, Day(now, calendar: calendar).key])
            if let memory, let encoded {
                try db.execute(sql: "INSERT OR REPLACE INTO memory VALUES (?, ?, ?, ?, ?, ?)", arguments: [
                    fact.id, fact.subject, memory.due.timeIntervalSince1970, memory.stability, encoded, now.timeIntervalSince1970])
            }
        }
    }

    public func dueFactIDs(before date: Date, limit: Int) throws -> [String] {
        try db.read {
            try String.fetchAll($0, sql: "SELECT fact_id FROM memory WHERE due <= ? ORDER BY due LIMIT ?",
                                arguments: [date.timeIntervalSince1970, limit])
        }
    }

    public func dueCount(before date: Date) throws -> Int {
        try db.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM memory WHERE due <= ?", arguments: [date.timeIntervalSince1970]) ?? 0 }
    }

    public func seenFactIDs() throws -> Set<String> {
        try db.read { Set(try String.fetchAll($0, sql: "SELECT fact_id FROM memory")) }
    }

    /// Most recently used question first.
    public func recentQuestionIDs(factID: String) throws -> [String] {
        try db.read {
            try String.fetchAll($0, sql: "SELECT question_id FROM answer WHERE fact_id = ? GROUP BY question_id ORDER BY MAX(answered_at) DESC", arguments: [factID])
        }
    }

    public func activeDays() throws -> Set<Day> {
        try db.read { Set(try String.fetchAll($0, sql: "SELECT DISTINCT day FROM answer").compactMap(Day.init(key:))) }
    }

    public struct SubjectProgress: Sendable, Equatable {
        public var met = 0
        /// Expected to be remembered for at least three weeks.
        public var solid = 0
        public init(met: Int = 0, solid: Int = 0) { self.met = met; self.solid = solid }
    }

    public func progressBySubject() throws -> [String: SubjectProgress] {
        try db.read { db in
            let rows = try Row.fetchAll(db, sql: "SELECT subject, COUNT(*) met, SUM(stability >= 21) solid FROM memory GROUP BY subject")
            return Dictionary(uniqueKeysWithValues: rows.map { ($0["subject"], SubjectProgress(met: $0["met"], solid: $0["solid"])) })
        }
    }

    /// Facts missed on their most recent scheduled answer.
    public func gaps(limit: Int = 50) throws -> [String] {
        try db.read {
            try String.fetchAll($0, sql: """
                SELECT fact_id FROM (
                    SELECT fact_id, outcome, MAX(answered_at) latest FROM answer WHERE scheduled GROUP BY fact_id
                ) WHERE outcome = 'missed' ORDER BY latest DESC LIMIT ?
                """, arguments: [limit])
        }
    }
}
