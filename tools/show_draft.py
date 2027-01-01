#!/usr/bin/env python3
"""Print a batch compactly for editing. Usage: tools/show_draft.py <file>..."""
import json, sys
for path in sys.argv[1:]:
    for entry in json.load(open(path)):
        print(f"\n# {entry['topic']}")
        for f in entry["facts"]:
            print(f"\n{f['id']} “{f['title']}” [{f['kind']} {f['importance']}] {f['statement']}\n  + {f['detail']}")
            for c in f["cards"]:
                place = "".join(f" {k}={v}" for k, v in c.get("map", {}).items())
                print(f"  {c['front']} → {c['back']}{place}")
