# Writing questions

## Each session

Codex drafts, using GPT-6.2 Sol at **medium** effort on the **Secondary** account (`codex_secondary`). Claude edits every batch and publishes it. Use the plan's included usage only, **never credits**, and never the Main account.

1. `tools/codex_limits.py` shows the plan usage left. Check it before each round. Stop at about 90% of either limit, or if the credit balance is not 0.
2. `tools/next_topics.py 60` shows progress and saves source text for the next topics to `.build/sources/`. Level 1 first, then 2, and so on.
3. Delegate groups of about 10 related topics. Each follows `content/DRAFTING.md` and writes `.build/drafts/NNNN.json`.
4. Edit each draft against its sources: wrong or unsupported facts, more than one right answer, giveaways, weak wrong answers, missing accepted answers, repeats, and facts not worth knowing. `tools/show_draft.py` prints a draft compactly, `tools/find_source.py` searches the sources, and `tools/editing.py` applies edits and publishes.
5. Run `tools/build_content.py`, then commit and push: `Add batch NNNN: 10 topics`.

Progress is worked out from the batch files, so a session can stop after any commit and the next one continues.

## Choosing facts

The reader is a U.S. adult filling gaps in general knowledge. Ask: *would an informed person be expected to know this, or be glad to?*

- Levels 1–3: 3–8 facts. Level 4: 2–4. Level 5: 1–3. Never pad.
- Test knowledge, not calculation or puzzle-solving.
- Skip trivia about the article itself, and figures that go out of date quickly. Round what remains.
- For people: who they were, what they did and why it matters. Birthplaces and exact dates rarely qualify.
- Where facts are disputed, say so or leave them out.
- Don't repeat a fact another topic already covers. Search the batches first.

## Writing

- Use your own words. Never copy sentences from Wikipedia.
- `statement` is the whole fact in one sentence. `detail` adds one or two sentences of context that make it stick.
- Every fact needs a `choice` question and at least one that requires recall.
- Concepts need two or more choice questions with **different examples**.
- Wrong answers must be plausible, clearly wrong, and similar in length and style to the right one.
- A question must make sense alone, have one defensible answer, and not give that answer away.
- Typed answers: include common names, abbreviations and spellings. Small typos are already forgiven.

## Format

See `content/batches/0001.json` for all of these. `importance` is 1 (essential) to 3. Fact ids are `topic-slug/fact-slug` and must **never change** once published, because learners' progress is stored against them.

| Format | Fields |
|---|---|
| `choice` | `answer`, `wrong` (exactly 3) |
| `type` | `accepted` (first is displayed) |
| `list` | `items` (each a list of accepted names) |
| `order` | `items` in the correct order |
| `number` | `value`, `tolerance`, `unit` |
| `map` | `latitude`, `longitude`, `radiusKm` |
| `sort` | `groups` of `name` and `items` |
| `recall` | `answer` (self-graded) |
