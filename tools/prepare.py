#!/usr/bin/env python3
"""Show progress and prepare groups of related topics for drafting.

Usage: tools/prepare.py [groups] [topics per group]
Each group gets .build/groups/NNNN/brief.txt: the key parts of every article, and the facts already covered nearby.
"""
import collections, json, re, sys
from library import DRAFTS, GROUPS, ROOT, Similar, batches, saved_article, topics

WORDS = {1: 2000, 2: 2000, 3: 1300, 4: 900, 5: 450}  # source text per topic, by level
FACTS = {1: "3-8", 2: "3-8", 3: "4-5", 4: "2-4", 5: "1-3"}

def excerpt(body, budget):
    """The introduction, then the opening paragraphs of each main section in turn until the budget is spent."""
    lead, *sections = re.split(r"\n(?=== [^=])", body)
    def cut(text, limit): return " ".join(text.split(" ")[:limit])
    lead = cut(lead.strip(), budget * 2 // 3)
    left = budget - len(lead.split())
    queues = []
    for section in sections:
        heading, *rest = section.strip().split("\n")
        if re.match(r"=+ (etymology|terminology|name|naming|in popular culture|gallery)", heading, re.I): continue
        queues.append((heading.strip("= "), [p for p in rest if p.strip() and not p.startswith("=") and len(p) > 60]))
    chosen = collections.defaultdict(list)
    for depth in range(6):
        for name, paragraphs in queues:
            if depth < len(paragraphs) and left > 40:
                text = cut(paragraphs[depth], min(left, 130))
                chosen[name].append(text)
                left -= len(text.split())
    parts = [lead] + [f"[{name}] " + " / ".join(chosen[name]) for name, _ in queues if chosen[name]]
    rest = [name for name, _ in queues if not chosen[name]]
    return "\n".join(parts + ([f"(Sections not shown: {'; '.join(rest)})"] if rest else []))

def brief(topic, similar):
    page = saved_article(topic["title"])
    text = excerpt(page["body"], WORDS[topic["level"]])
    box = "\n".join(line[:160].replace("\n", " ") for line in page["infobox"].split("\n")[:22])
    covered = [f"- {i}: {s}" for _, i, s in similar.about(topic["title"], text, 14)]
    return "\n".join([f"##### {topic['title']}", f"Level {topic['level']}, {topic['subject']} > {topic['section']}. Write {FACTS[topic['level']]} facts.",
                      f"Source: {page['url']} (saved {page['modified']})", page["description"] or "", box and f"Fact box:\n{box}", text,
                      "Already covered, don't repeat:\n" + "\n".join(covered) if covered else "", ""])

def main():
    count, size = (int(a) for a in (sys.argv[1:] + ["0", "20"][len(sys.argv) - 1:])[:2])
    written = list(batches())
    done, everything = {e["topic"] for _, e in written}, topics()
    for level in range(1, 6):
        titles = [t["title"] for t in everything if t["level"] == level]
        print(f"Level {level}: {sum(t in done for t in titles)}/{len(titles)} topics written")
    if not count: return
    GROUPS.mkdir(parents=True, exist_ok=True)
    for file in GROUPS.glob("*/topics.json"): done |= set(json.loads(file.read_text()))
    similar = Similar([f for _, e in written for f in e["facts"]])
    used = [int(p.stem) for p in [*(ROOT / "content/batches").glob("*.json"), *DRAFTS.glob("*.json"), *GROUPS.iterdir()] if p.stem.isdigit()]
    number = max(used) + 1
    for _ in range(count):
        # The lowest unfinished level, and the subject with the most left in it. Topics are listed by section, so neighbours are related.
        waiting = [t for t in everything if t["title"] not in done]
        waiting = [t for t in waiting if t["level"] == waiting[0]["level"]]
        subject = collections.Counter(t["subject"] for t in waiting).most_common(1)[0][0]
        group = [t for t in waiting if t["subject"] == subject][:size]
        folder = GROUPS / f"{number:04}"
        folder.mkdir()
        text = "\n".join(brief(t, similar) for t in group)
        (folder / "brief.txt").write_text(text)
        (folder / "topics.json").write_text(json.dumps([t["title"] for t in group], ensure_ascii=False))
        done |= {t["title"] for t in group}
        print(f"{folder.relative_to(ROOT)}: {len(text.split())} words, {subject}: {', '.join(t['title'] for t in group)}")
        number += 1

if __name__ == "__main__": main()
