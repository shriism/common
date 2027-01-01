#!/usr/bin/env python3
"""Validate content/batches and compile them into App/Resources/content.sqlite.

Usage: tools/build_content.py [--check|--replace [draft files]]   (--replace: the drafts stand in for published topics)
"""
import hashlib, json, re, sqlite3, sys
from library import ROOT, batches, topics

KINDS = {"fact", "set", "place", "date", "quantity", "concept", "process", "distinction"}
NEEDS_OPTIONS = re.compile(r"\b(of these|of the following|which (pair|list|statement|description|estimate))\b", re.I)

def card_problems(card):
    if keys := set(card) - {"map"} ^ {"front", "back"}:
        return [f"missing or unexpected fields {sorted(keys)}"]
    front, back, out = card["front"], card["back"], []
    if not 8 <= len(front) <= 160: out.append(f"front is {len(front)} characters (8-160)")
    if not 1 <= len(back) <= 200: out.append(f"back is {len(back)} characters (1-200)")
    if re.match(r"(yes|no)([,.]|$)", back, re.I): out.append("a yes-or-no card")
    if NEEDS_OPTIONS.search(front): out.append(f"front only works with options: {front}")
    if place := card.get("map"):
        if set(place) != {"latitude", "longitude", "radiusKm"}:
            out.append("map needs latitude, longitude and radiusKm")
        elif not (abs(place["latitude"]) <= 85 and abs(place["longitude"]) <= 180 and place["radiusKm"] >= 50):
            out.append("map coordinates out of range or radius under 50 km")
    return out

def validate(drafts, replace=False):
    redone = {e["topic"] for d in drafts for e in json.loads(open(d).read())} if replace else set()
    known, errors, seen_topics, seen_facts, entries = {t["title"] for t in topics()}, [], set(), set(), []
    for path, entry in batches(*drafts):
        title = entry["topic"]
        if title in redone and str(path) not in drafts: continue
        def fail(message): errors.append(f"{path.name}: {title}: {message}")
        if title not in known: fail("not in the topic list")
        if title in seen_topics: fail("written twice")
        seen_topics.add(title)
        if not entry["facts"]: fail("has no facts")
        if len({f.get("title") for f in entry["facts"]}) != len(entry["facts"]): fail("repeated fact title")
        for fact in entry["facts"]:
            fid = fact["id"]
            if fid in seen_facts: fail(f"duplicate fact id {fid}")
            seen_facts.add(fid)
            if not re.fullmatch(r"[a-z0-9-]+/[a-z0-9-]+", fid): fail(f"bad fact id {fid}")
            if not 2 <= len(fact.get("title", "")) <= 45: fail(f"{fid}: needs a title of 2-45 characters")
            if fact["kind"] not in KINDS: fail(f"{fid}: unknown kind {fact['kind']}")
            if fact["importance"] not in (1, 2, 3): fail(f"{fid}: importance must be 1-3")
            if not fact["source"].startswith("https://en.wikipedia.org/wiki/"): fail(f"{fid}: needs a Wikipedia source")
            if len(fact["statement"]) > 240 or len(fact["detail"]) > 400: fail(f"{fid}: statement or detail too long")
            cards = fact["cards"]
            for card in cards:
                for problem in card_problems(card): fail(f"{fid}: {problem}")
            if not 1 <= len(cards) <= 4: fail(f"{fid}: needs 1-4 cards")
            if len({c["front"].casefold() for c in cards}) != len(cards): fail(f"{fid}: repeated front")
            if all("map" in c for c in cards): fail(f"{fid}: needs a card that works offline, without a map")
        entries.append(entry)
    return entries, errors

def compile_database(entries):
    target = ROOT / "App/Resources/content.sqlite"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.unlink(missing_ok=True)
    db = sqlite3.connect(target)
    db.executescript("""
        CREATE TABLE topic (id INTEGER PRIMARY KEY, title TEXT UNIQUE, subject TEXT, level INTEGER, fact_count INTEGER DEFAULT 0);
        CREATE TABLE fact (id TEXT PRIMARY KEY, topic_id INTEGER, title TEXT, kind TEXT, statement TEXT, detail TEXT, source TEXT, importance INTEGER);
        CREATE TABLE card (id TEXT PRIMARY KEY, fact_id TEXT, front TEXT, back TEXT, map TEXT);
    """)
    db.executemany("INSERT INTO topic (title, subject, level) VALUES (:title, :subject, :level)", topics())
    ids = dict(db.execute("SELECT title, id FROM topic"))
    for entry in entries:
        topic_id = ids[entry["topic"]]
        db.execute("UPDATE topic SET fact_count = ? WHERE id = ?", (len(entry["facts"]), topic_id))
        for f in entry["facts"]:
            db.execute("INSERT INTO fact VALUES (?,?,?,?,?,?,?,?)",
                       (f["id"], topic_id, f["title"], f["kind"], f["statement"], f["detail"], f["source"], f["importance"]))
            for card in f["cards"]:
                digest = hashlib.sha256(card["front"].encode()).hexdigest()[:10]
                place = json.dumps(card["map"]) if "map" in card else None
                db.execute("INSERT INTO card VALUES (?,?,?,?,?)", (f"{f['id']}#{digest}", f["id"], card["front"], card["back"], place))
    db.executescript("""
        CREATE INDEX topic_subject ON topic(subject, level);
        CREATE INDEX fact_topic ON fact(topic_id);
        CREATE INDEX card_fact ON card(fact_id);
    """)
    db.commit(); db.execute("VACUUM"); db.close()
    return target

replace = "--replace" in sys.argv
check = replace or "--check" in sys.argv
entries, errors = validate(sys.argv[2:] if check else [], replace)
if errors:
    sys.exit("\n".join(errors))
facts = [f for e in entries for f in e["facts"]]
print(f"{len(entries)} topics, {len(facts)} facts, {sum(len(f['cards']) for f in facts)} cards: all valid")
if not check:
    target = compile_database(entries)
    print(f"wrote {target.relative_to(ROOT)} ({target.stat().st_size / 1e6:.1f} MB)")
