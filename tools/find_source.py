#!/usr/bin/env python3
"""Show source passages around a pattern, to check facts while editing.

Usage: tools/find_source.py <slug> <regex> [<slug> <regex> ...]
"""
import re, sys
from library import ROOT
args = sys.argv[1:]
for slug, pattern in zip(args[::2], args[1::2]):
    text = (ROOT / f".build/sources/{slug}.txt").read_text()
    hits = list(re.finditer(pattern, text, re.I))
    print(f"\n== {slug} / {pattern}: {len(hits)} found")
    for m in hits[:3]:
        print("  …" + re.sub(r"\s+", " ", text[max(0, m.start() - 130):m.end() + 130]))
