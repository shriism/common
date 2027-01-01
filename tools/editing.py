"""Helpers for editing drafts from a short Python script. See content/GUIDE.md."""
import json
from library import ROOT

class Draft:
    def __init__(self, number):
        self.path = ROOT / f".build/drafts/{number}.json"
        self.target = ROOT / f"content/batches/{number}.json"
        self.entries = json.loads(self.path.read_text())

    def fact(self, fid):
        return next(f for e in self.entries for f in e["facts"] if f["id"] == fid)

    def drop(self, *fids):
        for fid in fids:
            self.fact(fid)
            for e in self.entries: e["facts"] = [f for f in e["facts"] if f["id"] != fid]

    def set(self, fid, **fields):
        self.fact(fid).update(fields)

    def question(self, fid, start, **fields):
        """Replace the question whose prompt starts with `start`. No fields removes it. An empty start adds one."""
        questions = self.fact(fid)["questions"]
        if not start: return questions.append(fields)
        index = next(i for i, q in enumerate(questions) if q["prompt"].startswith(start))
        questions[index:index + 1] = [fields] if fields else []

    def publish(self):
        self.target.write_text(json.dumps(self.entries, ensure_ascii=False, indent=1) + "\n")
