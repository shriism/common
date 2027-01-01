#!/usr/bin/env python3
"""Print a batch compactly for editing. Usage: tools/show_draft.py <file>..."""
import json, sys
for path in sys.argv[1:]:
    for entry in json.load(open(path)):
        print(f"\n# {entry['topic']}")
        for f in entry["facts"]:
            print(f"\n{f['id']} [{f['kind']} {f['importance']}] {f['statement']}\n  + {f['detail']}")
            for q in f["questions"]:
                form = q["format"]
                if form == "choice": rest = f"{q['answer']} ✗ {' | '.join(q['wrong'])}"
                elif form == "type": rest = " = ".join(q["accepted"])
                elif form == "list": rest = "; ".join(" = ".join(i) for i in q["items"])
                elif form == "order": rest = " > ".join(q["items"])
                elif form == "sort": rest = "; ".join(f"{g['name']}: {', '.join(g['items'])}" for g in q["groups"])
                elif form == "recall": rest = q["answer"]
                else: rest = ", ".join(f"{k} {v}" for k, v in q.items() if k not in ("format", "prompt"))
                print(f"  {form}: {q['prompt']} → {rest}")
