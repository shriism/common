"""Helpers for editing drafts from a short Python script. See content/GUIDE.md."""
import json
from library import ROOT, additions, batches

class Draft:
    def __init__(self, number):
        self.path = ROOT / f".build/drafts/{number}.json"
        self.target = ROOT / f"content/batches/{number}.json"
        self.deepens = number.startswith("D")  # adds to published topics, which can then be edited as well
        self.entries = additions(number) if self.deepens else json.loads(self.path.read_text())

    def fact(self, fid):
        return next(f for e in self.entries for f in e["facts"] if f["id"] == fid)

    def drop(self, *fids):
        for fid in fids:
            self.fact(fid)
            for e in self.entries: e["facts"] = [f for f in e["facts"] if f["id"] != fid]

    def add(self, topic, **fact):
        next(e for e in self.entries if e["topic"] == topic)["facts"].append(fact)

    def set(self, fid, **fields):
        self.fact(fid).update(fields)

    def card(self, fid, start, **fields):
        """Replace the card whose front starts with `start`. No fields removes it. An empty start adds one."""
        cards = self.fact(fid)["cards"]
        if not start: return cards.append(fields)
        index = next(i for i, c in enumerate(cards) if c["front"].startswith(start))
        cards[index:index + 1] = [fields] if fields else []

    def publish(self):
        """Writes the batch. The source quotes were only needed for checking."""
        for e in self.entries:
            for f in e["facts"]:
                for part in (f, *f["cards"]): part.pop("new", None)
                f.pop("quotes", None)
        self.entries = [e for e in self.entries if e["facts"]]
        if not self.deepens: return self.write(self.target, self.entries)
        redone, files = {e["topic"]: e for e in self.entries}, {}
        for path, e in batches(): files.setdefault(path, []).append(redone.get(e["topic"], e))
        for path, entries in files.items():
            if any(e["topic"] in redone for e in entries): self.write(path, entries)

    def write(self, path, entries):
        path.write_text(json.dumps(entries, ensure_ascii=False, indent=1) + "\n")
