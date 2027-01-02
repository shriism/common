#!/usr/bin/env python3
"""Check a draft against its sources and list what an editor should look at.

Usage: tools/check_draft.py NNNN              errors (must be fixed) and warnings (look again)
       tools/check_draft.py NNNN --questions  write .build/groups/NNNN/questions.txt for the blind test
       tools/check_draft.py NNNN --edit       print every card, with warnings and blind-test results beside it

A group number starting with D deepens published topics. Only its new facts and cards are checked, tested and marked with *.
"""
import json, random, re, subprocess, sys, tempfile
from library import DRAFTS, GROUPS, ROOT, Similar, additions, batches, plain, saved_article, words

number, mode = sys.argv[1], (sys.argv[2:] + [""])[0]
draft, folder = DRAFTS / f"{number}.json", GROUPS / number
deepens = number.startswith("D")
entries = additions(number) if deepens else json.loads(draft.read_text())
def fresh(f): return not deepens or "new" in f
cards = [(f, c) for e in entries for f in e["facts"] for c in f["cards"] if fresh(f) or "new" in c]
order = list(range(len(cards)))
random.Random(number).shuffle(order)

if mode == "--questions":
    lines = []
    for n, i in enumerate(order, 1):
        place = cards[i][1].get("map")
        spot = f" [map pin at latitude {place['latitude']}, longitude {place['longitude']}]" if place else ""
        lines.append(f"{n}. {cards[i][1]['front']}{spot}")
    (folder / "questions.txt").write_text("\n".join(lines) + "\n")
    print(f"{len(lines)} questions")
    sys.exit()

def agrees(answer, back):
    """Whether two answers share most of the words of the shorter one."""
    a, b = words(answer), words(back)
    if not a or not b: return plain(answer) == plain(back)
    return len(a & b) / min(len(a), len(b)) >= .5

def mirrored(pin, page):
    """Whether a map pin matches the article's coordinates except for a lost minus sign."""
    for lat, ns, lon, ew in re.findall(r"([\d.]+)°\s*([NS])[\s,]+([\d.]+)°\s*([EW])", page):
        lat, lon = float(lat) * (-1 if ns == "S" else 1), float(lon) * (-1 if ew == "W" else 1)
        near = abs(abs(lat) - abs(pin["latitude"])) < 1 and abs(abs(lon) - abs(pin["longitude"])) < 1
        if near and (abs(lat - pin["latitude"]) > 2 or abs(lon - pin["longitude"]) > 2): return True
    return False

errors, notes = [], {}
def note(key, text): notes.setdefault(key, []).append(text)

published = Similar([f for _, e in batches() for f in e["facts"]])
for e in entries:
    page = saved_article(e["topic"])
    source = plain(page["infobox"] + " " + page["body"])
    details = [f["detail"] for f in e["facts"]]
    if len(set(details)) < len(details): errors.append(f"{e['topic']}: facts share a detail line. Write one for each fact")
    for f in e["facts"]:
        for c in f["cards"] if deepens and not fresh(f) else []:
            if "new" in c and not words(c["back"]) <= words(f["statement"] + " " + f["detail"]): note(c["front"], "answer isn't worded in the fact")
        for c in f["cards"]:
            if "map" in c and mirrored(c["map"], page["infobox"] + " " + page["body"]): errors.append(f"{f['id']}: the map pin lost a minus sign. South and west are negative")
            if re.match(r"(yes|no)([,.]|$)", c["back"], re.I): errors.append(f"{f['id']}: a yes-or-no card: {c['front']}")
        if not fresh(f): continue
        quotes = f.get("quotes") or []
        if not quotes: errors.append(f"{f['id']}: needs quotes")
        for q in quotes:
            if len(q) < 15 or plain(q) not in source: errors.append(f"{f['id']}: quote isn't in the article: {q}")
        if f["source"] != page["url"]: errors.append(f"{f['id']}: source should be {page['url']}")
        backing = set(plain(" ".join(quotes)).split())
        text = " ".join([f["statement"], f["detail"]] + [c["back"] for c in f["cards"]])
        loose = sorted({n for n in re.findall(r"\d+", re.sub(r"\d+(st|nd|rd|th)\b|\b\d{3,4}0s\b", "", text.replace(",", ""))) if n not in backing and n not in plain(" ".join(quotes).replace(",", "")).split()})
        if loose: note(f["id"], f"numbers not in the quotes: {', '.join(loose)}")
        for score, i, s in published.find(f["statement"], 1, .45): note(f["id"], f"like {i}: {s}")
        for c in f["cards"]:
            key = words(c["back"])
            if key and key <= words(c["front"]): note(c["front"], "gives the answer away")
            for other in f["cards"]:
                if other is not c and len(f["cards"]) > 1 and words(other["back"]) and words(other["back"]) <= words(c["front"]) and agrees(other["front"], c["back"]):
                    note(c["front"], "reverses the other card")
own = Similar([f for e in entries for f in e["facts"]])
for e in entries:
    for f in e["facts"]:
        for score, i, s in own.find(f["statement"], 4, .6):
            if i > f["id"]: note(f["id"], f"like {i} in this draft")

blind = folder / "answers.json"
if blind.exists():
    replies = {int(r["n"]): r for r in json.loads(blind.read_text())}
    for n, i in enumerate(order, 1):
        front, back, reply = cards[i][1]["front"], cards[i][1]["back"], replies.get(n)
        if reply is None: note(front, "no blind answer")
        else:
            if not agrees(reply["answer"], back): note(front, f"BLIND ANSWER: {reply['answer']}")
            if reply.get("issue"): note(front, f"blind tester: {reply['issue']}")

if mode == "--edit":
    for e in entries:
        print(f"\n# {e['topic']}")
        for f in e["facts"]:
            print(f"\n{'*' if 'new' in f else ''}{f['id']} “{f['title']}” [{f['kind']} {f['importance']}] {f['statement']}\n  + {f['detail']}")
            for text in notes.get(f["id"], []): print(f"  !! {text}")
            for c in f["cards"]:
                print(f"  {'* ' if 'new' in c else ''}{c['front']} → {c['back']}" + (" [map]" if "map" in c else ""))
                for text in notes.get(c["front"], []): print(f"     !! {text}")
else:
    for key, texts in notes.items(): print(f"look again: {key}: {'; '.join(texts)}")
if deepens:
    draft = tempfile.NamedTemporaryFile("w", suffix=".json").name
    clean = [{**e, "facts": [{**{k: v for k, v in f.items() if k != "new"}, "cards": [{k: v for k, v in c.items() if k != "new"} for c in f["cards"]]} for f in e["facts"]]} for e in entries]
    with open(draft, "w") as out: json.dump(clean, out)
form = subprocess.run([sys.executable, ROOT / "tools/build_content.py", "--replace" if deepens else "--check", str(draft)], capture_output=True, text=True)
errors += [line for line in form.stderr.strip().split("\n") if line]
assigned = folder / "topics.json"
if assigned.exists():
    left = [t for t in json.loads(assigned.read_text()) if t not in {e["topic"] for e in entries}]
    if left: errors.append(f"topics not written: {', '.join(left)}")
print("\n" + ("\n".join(f"ERROR {e}" for e in errors) if errors else f"{len(entries)} topics, {sum(len(e['facts']) for e in entries)} facts, {len(cards)} cards: no errors, {len(notes)} to look at"))
sys.exit(bool(errors))
