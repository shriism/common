#!/usr/bin/env python3
"""Validate content/batches and compile them into App/Resources/content.sqlite.

Usage: tools/build_content.py [--check [draft files]]
"""
import hashlib, json, re, sqlite3, sys
from library import ROOT, batches, topics

DEMAND = {"choice": 0, "sort": 1, "order": 1, "map": 1, "number": 1, "type": 2, "list": 2, "recall": 2}
KINDS = {"fact", "set", "place", "date", "quantity", "concept", "process", "distinction"}
FIELDS = {
    "choice": {"answer", "wrong"}, "type": {"accepted"}, "list": {"items"}, "order": {"items"},
    "number": {"value", "tolerance", "unit"}, "map": {"latitude", "longitude", "radiusKm"},
    "sort": {"groups"}, "recall": {"answer"},
}

def question_problems(q):
    form = q.get("format")
    if form not in FIELDS:
        return [f"unknown format {form!r}"]
    out = []
    if keys := set(q) ^ (FIELDS[form] | {"format", "prompt"}):
        return [f"{form}: missing or unexpected fields {sorted(keys)}"]
    if not 8 <= len(q["prompt"]) <= 160:
        out.append(f"prompt is {len(q['prompt'])} characters (8-160)")
    if form == "choice":
        options = [q["answer"], *q["wrong"]]
        if len(q["wrong"]) != 3: out.append("choice needs exactly 3 wrong answers")
        if len({o.casefold() for o in options}) != len(options): out.append("duplicate options")
        if max(map(len, options)) > 90: out.append("option over 90 characters")
        if len(q["answer"]) > 25 and len(q["answer"]) > 1.6 * max(map(len, q["wrong"])):
            out.append("answer is given away by its length")
    elif form == "type" and (not q["accepted"] or len(q["accepted"][0]) > 40):
        out.append("typed answer must exist and be 40 characters or fewer")
    elif form == "list" and not (2 <= len(q["items"]) <= 20 and all(q["items"])):
        out.append("list needs 2-20 items, each with accepted answers")
    elif form == "order" and not 3 <= len(q["items"]) <= 7:
        out.append("order needs 3-7 items")
    elif form == "number" and q["tolerance"] < 0:
        out.append("negative tolerance")
    elif form == "map" and not (abs(q["latitude"]) <= 85 and abs(q["longitude"]) <= 180 and q["radiusKm"] >= 50):
        out.append("map coordinates out of range or radius under 50 km")
    elif form == "sort":
        items = [i for g in q["groups"] for i in g["items"]]
        if not 2 <= len(q["groups"]) <= 4: out.append("sort needs 2-4 groups")
        if len(items) != len(set(items)) or not 3 <= len(items) <= 10: out.append("sort needs 3-10 unique items")
    return out

def validate(drafts):
    known, errors, seen_topics, seen_facts, entries = {t["title"] for t in topics()}, [], set(), set(), []
    for path, entry in batches(*drafts):
        title = entry["topic"]
        def fail(message): errors.append(f"{path.name}: {title}: {message}")
        if title not in known: fail("not in the topic list")
        if title in seen_topics: fail("written twice")
        seen_topics.add(title)
        if not entry["facts"]: fail("has no facts")
        for fact in entry["facts"]:
            fid = fact["id"]
            if fid in seen_facts: fail(f"duplicate fact id {fid}")
            seen_facts.add(fid)
            if not re.fullmatch(r"[a-z0-9-]+/[a-z0-9-]+", fid): fail(f"bad fact id {fid}")
            if fact["kind"] not in KINDS: fail(f"{fid}: unknown kind {fact['kind']}")
            if fact["importance"] not in (1, 2, 3): fail(f"{fid}: importance must be 1-3")
            if not fact["source"].startswith("https://en.wikipedia.org/wiki/"): fail(f"{fid}: needs a Wikipedia source")
            if len(fact["statement"]) > 240 or len(fact["detail"]) > 400: fail(f"{fid}: statement or detail too long")
            questions = fact["questions"]
            for q in questions:
                for problem in question_problems(q): fail(f"{fid}: {problem}")
            demands = {DEMAND.get(q.get("format")) for q in questions}
            if 0 not in demands: fail(f"{fid}: needs a choice question to introduce it")
            if not demands & {1, 2}: fail(f"{fid}: needs a question that requires recall")
        entries.append(entry)
    return entries, errors

def compile_database(entries):
    target = ROOT / "App/Resources/content.sqlite"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.unlink(missing_ok=True)
    db = sqlite3.connect(target)
    db.executescript("""
        CREATE TABLE topic (id INTEGER PRIMARY KEY, title TEXT UNIQUE, subject TEXT, level INTEGER, fact_count INTEGER DEFAULT 0);
        CREATE TABLE fact (id TEXT PRIMARY KEY, topic_id INTEGER, kind TEXT, statement TEXT, detail TEXT, source TEXT, importance INTEGER);
        CREATE TABLE question (id TEXT PRIMARY KEY, fact_id TEXT, prompt TEXT, payload TEXT);
    """)
    db.executemany("INSERT INTO topic (title, subject, level) VALUES (:title, :subject, :level)", topics())
    ids = dict(db.execute("SELECT title, id FROM topic"))
    for entry in entries:
        topic_id = ids[entry["topic"]]
        db.execute("UPDATE topic SET fact_count = ? WHERE id = ?", (len(entry["facts"]), topic_id))
        for f in entry["facts"]:
            db.execute("INSERT INTO fact VALUES (?,?,?,?,?,?,?)",
                       (f["id"], topic_id, f["kind"], f["statement"], f["detail"], f["source"], f["importance"]))
            for q in f["questions"]:
                payload = {k: v for k, v in q.items() if k != "prompt"}
                digest = hashlib.sha256(json.dumps(q, sort_keys=True).encode()).hexdigest()[:10]
                db.execute("INSERT INTO question VALUES (?,?,?,?)",
                           (f"{f['id']}#{digest}", f["id"], q["prompt"], json.dumps(payload, ensure_ascii=False)))
    db.executescript("""
        CREATE INDEX topic_subject ON topic(subject, level);
        CREATE INDEX fact_topic ON fact(topic_id);
        CREATE INDEX question_fact ON question(fact_id);
    """)
    db.commit(); db.execute("VACUUM"); db.close()
    return target

check = "--check" in sys.argv
entries, errors = validate(sys.argv[2:] if check else [])
if errors:
    sys.exit("\n".join(errors))
facts = [f for e in entries for f in e["facts"]]
print(f"{len(entries)} topics, {len(facts)} facts, {sum(len(f['questions']) for f in facts)} questions: all valid")
if not check:
    target = compile_database(entries)
    print(f"wrote {target.relative_to(ROOT)} ({target.stat().st_size / 1e6:.1f} MB)")
