#!/usr/bin/env python3
"""Read a topic's saved Wikipedia article.

Usage: tools/read_article.py "<Topic>"                     introduction, fact box and section names
       tools/read_article.py "<Topic>" --section "<Name>"  one section in full
       tools/read_article.py "<Topic>" "<regex>" ...       passages around each pattern
"""
import re, sys
from library import saved_article

title, *rest = sys.argv[1:]
page = saved_article(title)
body = page["body"]
if not rest:
    print(page["url"], f"(saved {page['modified']})", page["description"], page["infobox"], body.split("\n==")[0], sep="\n")
    print("\nSections:", *re.findall(r"^(==+ .+?) ==+ *$", body, re.M), sep="\n")
elif rest[0] == "--section":
    found = re.search(rf"^(==+) {re.escape(rest[1])} ==+ *$", body, re.M | re.I)
    if not found: sys.exit("No such section")
    end = re.search(rf"^={{2,{len(found[1])}}} ", body[found.end():], re.M)
    print(body[found.start():found.end() + end.start() if end else None])
else:
    text = page["infobox"] + "\n" + body
    for pattern in rest:
        hits = list(re.finditer(pattern, text, re.I))
        print(f"\n== {pattern}: {len(hits)} found")
        for m in hits[:4]: print("  …" + re.sub(r"\s+", " ", text[max(0, m.start() - 200):m.end() + 200]))
