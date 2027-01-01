#!/usr/bin/env python3
"""Prepare groups that add facts and cards to thin published topics.

Usage: tools/deepen.py <first batch> <last batch> [topics per group]   every topic in those batches under the target,
the thinnest first.
Each group gets .build/groups/DNNN/brief.txt: what is published, how much to add, and the key parts of every article.
"""
import json, sys
from library import GROUPS, Similar, batches, topics
from prepare import brief

FACTS, CARDS = 4, 6  # target per level 3 topic

def main():
    first, last, size = (int(a) for a in (sys.argv[1:] + ["22"])[:3])
    levels, written = {t["title"]: t for t in topics()}, list(batches())
    taken = {t for f in GROUPS.glob("D*/topics.json") for t in json.loads(f.read_text())}
    similar = Similar([f for _, e in written for f in e["facts"]])
    thin = []
    for path, e in written:
        facts, cards = len(e["facts"]), sum(len(f["cards"]) for f in e["facts"])
        if first <= int(path.stem) <= last and e["topic"] not in taken and (facts < 3 or cards < CARDS): thin.append((e, facts, cards))
    thin.sort(key=lambda t: not (t[1] < 3 or t[2] < 5))  # the thinnest first
    number = max([int(p.name[1:]) for p in GROUPS.glob("D*")] + [0]) + 1
    for start in range(0, len(thin), size):
        folder, group = GROUPS / f"D{number:03}", thin[start:start + size]
        folder.mkdir()
        parts = []
        for e, facts, cards in group:
            published = "\n".join(f"- {f['id']} “{f['title']}”: {f['statement']} + {f['detail']}\n" +
                                  "\n".join(f"    {c['front']} → {c['back']}" for c in f["cards"]) for f in e["facts"])
            text = brief(levels[e["topic"]], similar)
            head, rest = text.split("\n", 1)
            rest = rest.split("\n", 1)[1]
            goal = f"Add {max(1, FACTS - facts)} new fact{'s' if FACTS - facts > 1 else ''}, and enough cards to take the topic from {cards} to 6 or 7."
            parts.append(f"{head}\n{goal}\nPublished now:\n{published}\n{rest}")
        text = "\n".join(parts)
        (folder / "brief.txt").write_text(text)
        (folder / "topics.json").write_text(json.dumps([e["topic"] for e, *_ in group], ensure_ascii=False))
        print(f"{folder.name}: {len(text.split())} words, {len(group)} topics: {', '.join(e['topic'] for e, *_ in group)}")
        number += 1

if __name__ == "__main__": main()
