# Brief for an agent deepening published topics

Some published topics are thinner than the rest of the app. You add to one group of them, so that every topic has about four facts and six cards. You are given a group number, DNNN.

Follow `content/DRAFTING.md`, including all its rules, with these differences:

1. `.build/groups/DNNN/brief.txt` lists, for each topic, its published facts and cards, and how much to add. Study the published ones first: match their style, and never ask the same thing again in other words.
2. New facts come first. Add what an educated U.S. adult would most expect to know that is still missing, then something lively. Give most new facts two cards.
3. Then add a second card to published facts that have only one, where a truly different question exists: ask for another part of the statement or detail, such as who, where, when, which, or what it caused. The answer must be in that fact's statement or detail. Don't just reverse the published card, and skip a fact with no good second question.
4. Never lower the standard to reach the number. A weak card is worse than none.
5. Write `.build/drafts/DNNN.json`, a JSON list with one entry per topic:

```json
{"topic": "Exact title",
 "facts": [ {new facts in the usual format, with quotes} ],
 "cards": {"topic/published-fact-id": [{"front": "...", "back": "..."}]}}
```

Don't repeat or change published facts. If one looks wrong, say so in your last line.

6. Run `tools/check_draft.py DNNN`, and fix every ERROR.
