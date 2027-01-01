import Foundation
import GRDB

/// Read-only access to the compiled card library.
public final class ContentStore: Sendable {
    private let db: DatabaseQueue

    public init(path: String) throws {
        var config = Configuration()
        config.readonly = true
        db = try DatabaseQueue(path: path, configuration: config)
    }

    public struct SubjectSummary: Identifiable, Sendable, Hashable {
        public let name: String
        public let topics: Int
        public let topicsReady: Int
        public let facts: Int
        public var id: String { name }
    }

    public struct TopicSummary: Identifiable, Sendable, Hashable {
        public let title: String
        public let subject: String
        public let level: Int
        public let facts: Int
        public var id: String { title }
    }

    public func subjects() throws -> [SubjectSummary] {
        try db.read { db in
            try Row.fetchAll(db, sql: """
                SELECT subject, COUNT(*) topics, SUM(fact_count > 0) ready, SUM(fact_count) facts
                FROM topic GROUP BY subject ORDER BY subject
                """).map { SubjectSummary(name: $0["subject"], topics: $0["topics"], topicsReady: $0["ready"], facts: $0["facts"]) }
        }
    }

    /// Topics with facts come first, then the most important.
    public func topics(subject: String?, matching search: String = "", limit: Int = 200) throws -> [TopicSummary] {
        try db.read { db in
            var sql = "SELECT title, subject, level, fact_count FROM topic WHERE 1"
            var args: StatementArguments = []
            if let subject { sql += " AND subject = ?"; args += [subject] }
            if !search.isEmpty { sql += " AND instr(lower(title), lower(?)) > 0"; args += [search] }
            sql += " ORDER BY fact_count > 0 DESC, level, title LIMIT ?"
            args += [limit]
            return try Row.fetchAll(db, sql: sql, arguments: args).map {
                TopicSummary(title: $0["title"], subject: $0["subject"], level: $0["level"], facts: $0["fact_count"])
            }
        }
    }

    public func facts(topic: String) throws -> [Fact] {
        try fetchFacts("WHERE topic.title = ? ORDER BY fact.importance, fact.rowid", [topic])
    }

    public func facts(ids: [String]) throws -> [Fact] {
        let found = try fetchFacts("WHERE fact.id IN (SELECT value FROM json_each(?))", [Self.json(ids)])
        let byID = Dictionary(uniqueKeysWithValues: found.map { ($0.id, $0) })
        return ids.compactMap { byID[$0] }
    }

    /// Most important facts the learner hasn't met, per subject.
    public func newFacts(subject: String, excluding seen: Set<String>, limit: Int) throws -> [Fact] {
        try fetchFacts("""
            WHERE topic.subject = ? AND fact.id NOT IN (SELECT value FROM json_each(?))
            ORDER BY topic.level, fact.importance, fact.rowid LIMIT ?
            """, [subject, Self.json(Array(seen)), limit])
    }

    public func cards(factID: String) throws -> [Flashcard] {
        try db.read { db in
            try Row.fetchAll(db, sql: "SELECT id, front, back, map FROM card WHERE fact_id = ? ORDER BY rowid", arguments: [factID]).map { row in
                let map: String? = row["map"]
                return Flashcard(id: row["id"], factID: factID, front: row["front"], back: row["back"],
                                 place: try map.map { try JSONDecoder().decode(Flashcard.Place.self, from: Data($0.utf8)) })
            }
        }
    }

    private static func json(_ strings: [String]) -> String {
        String(decoding: (try? JSONEncoder().encode(strings)) ?? Data("[]".utf8), as: UTF8.self)
    }

    private func fetchFacts(_ clause: String, _ arguments: StatementArguments) throws -> [Fact] {
        try db.read { db in
            try Row.fetchAll(db, sql: """
                SELECT fact.*, topic.title topic_title, topic.subject, topic.level
                FROM fact JOIN topic ON topic.id = fact.topic_id \(clause)
                """, arguments: arguments).map { row in
                Fact(id: row["id"], title: row["title"], topic: row["topic_title"], subject: row["subject"], level: row["level"],
                     kind: KnowledgeKind(rawValue: row["kind"]) ?? .fact, statement: row["statement"],
                     detail: row["detail"], source: URL(string: row["source"]), importance: row["importance"])
            }
        }
    }
}
