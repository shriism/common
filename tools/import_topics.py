#!/usr/bin/env python3
"""Refresh content/topics.tsv from Wikipedia's Vital Articles data (all levels).

Usage: tools/import_topics.py [local.json]
"""
import csv, json, pathlib, string, sys, time, urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
URL = "https://en.wikipedia.org/w/index.php?title=Wikipedia:Vital_articles/data/{}.json&action=raw"

def download():
    merged = {}
    for key in [*string.ascii_uppercase, "others"]:
        request = urllib.request.Request(URL.format(key), headers={"User-Agent": "vital-articles-import/1.0"})
        with urllib.request.urlopen(request, timeout=60) as response:
            merged.update(json.load(response))
        time.sleep(0.4)
    return merged

data = json.load(open(sys.argv[1])) if len(sys.argv) > 1 else download()
rows = []
for title, entry in data.items():
    entry = entry[0] if isinstance(entry, list) else entry
    rows.append((entry["level"], entry.get("topic") or "Other", entry.get("section") or "", title))
rows.sort()
with open(ROOT / "content/topics.tsv", "w", newline="") as out:
    writer = csv.writer(out, delimiter="\t", lineterminator="\n")
    writer.writerow(["level", "subject", "section", "title"])
    writer.writerows(rows)
print(f"{len(rows)} topics")
