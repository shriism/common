# Writing flashcards

## Each session

Codex drafts, using GPT-6.2 Sol at **medium** effort on the **Secondary** account (`codex_secondary`), or on **Main** (`codex`) for the rest of level 3. Claude edits every batch and publishes it. Use the plan's included usage only, **never credits**.

1. `tools/codex_limits.py` shows the plan usage left. Check it before each round. On Secondary, stop at about 90% of either limit. Main (`tools/codex_limits.py ~/.codex`) has credits that Codex could spend past its limit, so use at most 80% there, counting groups still running, and stop if the credit balance drops.
2. `tools/next_topics.py 60` shows progress and saves source text for the next topics to `.build/sources/`. Level 1 first, then 2, and so on.
3. Delegate groups of about 10 related topics. Each follows `content/DRAFTING.md` and writes `.build/drafts/NNNN.json`.
4. Edit each draft against its sources: wrong or unsupported facts, fronts with more than one right answer, giveaways, two cards that ask the same thing, repeats, and facts not worth knowing. `tools/show_draft.py` prints a draft compactly, `tools/find_source.py` searches the sources, and `tools/editing.py` applies edits and publishes.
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
- `title` names the fact in 1-5 words, in sentence case, for the topic page: "Drake Passage", "Rods and cones". Keep it specific, and don't repeat the topic's name.
- `statement` is the whole fact in one sentence. `detail` adds one or two sentences of context that make it stick.
- Every fact has 1-4 cards, usually 2. All of a fact's cards share one schedule, and the app rotates them.
- **One idea per card.** The learner must be able to say the whole answer before flipping. Split long lists.
- **The front works alone.** No "which of these", no options, nothing to sort or put in order.
- **One right answer**, which the front doesn't give away.
- **Short backs.** Aim for 1-8 words, or one or two short sentences for a "why", "how" or "how do they differ" card. `detail` appears below the back, so don't repeat it.
- **Ask from different angles.** Name to meaning and meaning to name, cause to effect, example to concept. Concepts need cards with **different examples**.

## Format

See `content/batches/0001.json`. `importance` is 1 (essential) to 3. Fact ids are `topic-slug/fact-slug` and must **never change** once published, because learners' progress is stored against them.

```json
{"front": "Which African country is marked?", "back": "Nigeria",
 "map": {"latitude": 9.6, "longitude": 8.1, "radiusKm": 600}}
```

`map` is optional. It shows an unlabelled map with a pin above the front, and `radiusKm` is roughly the size of the place. Use it for `place` facts, next to at least one card without a map, since maps need a connection.

| Kind | Good cards |
|---|---|
| `fact` | Ask for the key name, then ask what that name did or means |
| `set` | Name them all (up to about 7), or ask which group one belongs to |
| `place` | What's marked here, and what it borders or is known for |
| `date` | The year, or which came first |
| `quantity` | The rounded figure, or a comparison |
| `concept` | A real example to name, then explain it |
| `process` | What happens, what comes next, and why |
| `distinction` | How they differ, and an example of each |
