#!/usr/bin/env python3
"""Show progress and fetch source text for the next unwritten topics. Keeps files already fetched.

Usage: tools/next_topics.py [count] [output folder]
"""
import collections, pathlib, sys
from library import article, batches, slug, topics

count = int(sys.argv[1]) if len(sys.argv) > 1 else 0
done = {entry["topic"] for _, entry in batches()}
everything = topics()
for level in range(1, 6):
    titles = [t["title"] for t in everything if t["level"] == level]
    print(f"Level {level}: {sum(t in done for t in titles)}/{len(titles)} topics written")

# Take subjects in turn within a level, so every session adds variety.
piles = collections.defaultdict(collections.deque)
for t in everything:
    if t["title"] not in done:
        piles[t["level"], t["subject"]].append(t)
queue = []
for level in range(1, 6):
    group = [piles[key] for key in sorted(piles) if key[0] == level]
    while any(group) and len(queue) < count:
        queue += [pile.popleft() for pile in group if pile]
queue = queue[:count]

if queue:
    folder = pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else ".build/sources")
    folder.mkdir(parents=True, exist_ok=True)
for t in queue:
    path = folder / f"{slug(t['title'])}.txt"
    if not path.exists():
        text, url = article(t["title"])
        path.write_text(f"{t['title']}\nLevel {t['level']}, {t['subject']}\n{url}\n\n{text}")
    print(f"{path}: {t['title']} (level {t['level']}, {t['subject']})", flush=True)
