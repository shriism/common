"""Shared helpers for reading the topic list, articles and question batches."""
import csv, json, math, pathlib, re, sqlite3, collections

ROOT = pathlib.Path(__file__).resolve().parent.parent
ARTICLES = ROOT / ".build/articles.sqlite"
GROUPS = ROOT / ".build/groups"
DRAFTS = ROOT / ".build/drafts"

def topics():
    """All topics, most important first. Extras of ours come first within a level."""
    rows = []
    for name in ("extra_topics.tsv", "topics.tsv"):
        with open(ROOT / "content" / name, newline="") as f:
            rows += [{**r, "level": int(r["level"])} for r in csv.DictReader(f, delimiter="\t")]
    return sorted(rows, key=lambda r: r["level"])

def batches(*drafts):
    """Yields (path, topic entry) for every written topic, then for any draft files."""
    for path in [*sorted((ROOT / "content/batches").glob("*.json")), *map(pathlib.Path, drafts)]:
        for entry in json.loads(path.read_text()):
            yield path, entry

def additions(number):
    """A group that deepens published topics: their entries with the draft's new facts and cards added and marked `new`."""
    draft = {e["topic"]: e for e in json.loads((DRAFTS / f"{number}.json").read_text())}
    entries = [e for _, e in batches() if e["topic"] in draft]
    for e in entries:
        facts = {f["id"]: f for f in e["facts"]}
        for fid, cards in draft[e["topic"]].get("cards", {}).items():
            if fid not in facts: raise SystemExit(f"{e['topic']}: no published fact {fid}")
            facts[fid]["cards"] += [{**c, "new": True} for c in cards]
        e["facts"] += [{**f, "new": True} for f in draft[e["topic"]].get("facts", [])]
    return entries

def slug(title):
    return re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-")

def saved_article(title):
    """The saved article for a topic: url, description, infobox, body and modified date."""
    if not ARTICLES.exists(): raise SystemExit("No saved articles. Run tools/fetch_articles.py first.")
    db = sqlite3.connect(ARTICLES)
    db.row_factory = sqlite3.Row
    row = db.execute("select * from articles where title = ?", [title]).fetchone()
    db.close()
    if row is None: raise SystemExit(f"No saved article called {title!r}")
    return dict(row)

def plain(text):
    """Lowercase words and digits only, for comparing text loosely."""
    return " ".join(re.findall(r"[^\W_]+", text.lower().replace("’", "'").replace("'s ", " ")))

COMMON = set("""a an and are as at be been but by can did do does for from had has have he her his how in into is it its
made make many more most name of on one or other she than that the their them then there these they this to used was were what
when where which while who whom whose why will with would first known called both between about after before during s""".split())

def words(text):
    return {w[:-1] if len(w) > 4 and w.endswith("s") else w for w in plain(text).split()} - COMMON

class Similar:
    """Finds facts about the same thing by the rare words they share."""
    def __init__(self, facts):
        self.facts = [(f["id"], f["statement"], words(f["statement"])) for f in facts]
        counts = collections.Counter(w for *_, ws in self.facts for w in ws)
        self.weight = collections.defaultdict(lambda: math.log(len(self.facts) + 1),
                                              {w: math.log((len(self.facts) + 1) / n) for w, n in counts.items()})

    def size(self, ws): return sum(self.weight[w] ** 2 for w in ws) or 1

    def find(self, text, limit, least):
        """(score, id, statement) for the closest facts. A score of 1 means the same words."""
        target = words(text)
        scored = ((self.size(ws & target) / math.sqrt(self.size(ws) * self.size(target)), i, s) for i, s, ws in self.facts if ws & target)
        return sorted((x for x in scored if x[0] >= least), reverse=True)[:limit]

    def about(self, title, text, limit):
        """Facts a new writer on `title` could repeat: those naming it, then those fully covered by the text."""
        name, target = f" {plain(re.sub(r' *[(].*', '', title))} ", words(text)
        scored = [(1 + (name in f" {plain(s)} ") if name in f" {plain(s)} " else self.size(ws & target) / self.size(ws), i, s)
                  for i, s, ws in self.facts]
        return sorted((x for x in scored if x[0] >= .55), reverse=True)[:limit]
