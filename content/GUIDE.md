# Writing flashcards

## Each session

Codex works only on the **Secondary** account (`codex_secondary`, limits: `tools/codex_limits.py`), up to **90%** of either limit. **Never use the primary account** (`codex`, `~/.codex`). When Secondary runs out, stop until it resets. GPT-6.2 Sol at **medium** effort drafts and runs the blind test, the same writer as the first batches. In a trial, GPT-6.1 Terra missed essentials and padded its cards, and Sol at low effort wrote thinner topics. Claude edits every batch and publishes it. Use the plan's included usage only, **never credits**.

Once per computer, save every topic's article: `tools/fetch_articles.py` (20-60 minutes, 1.2 GB kept). Articles date from May 2026, so check anything that may have changed since.

1. `tools/codex_limits.py` shows the plan usage left. Stop at the percentage above, counting groups still running.
2. `tools/prepare.py 3 20` shows progress and prepares 3 groups of 20 related topics, lowest level first.
3. **Essentials.** Skim the briefs and write `.build/groups/NNNN/essentials.txt`: one line per topic with the few things an educated adult should know about it. This is where drafts are weakest.
4. **Draft.** Delegate each group: follow `content/DRAFTING.md` for group NNNN.
5. **Blind test.** Run `tools/check_draft.py NNNN --questions`, then delegate to a fresh agent: follow `content/BLIND_TEST.md` for group NNNN.
6. **Edit.** `tools/check_draft.py NNNN --edit` prints every card with its warnings and blind answers. Read every card through level 4. Look for missing essentials, wrong or unsupported facts, more than one right answer, giveaways, repeats, and facts not worth knowing. Keep the depth even across the app: a level 3 topic should end with about four facts and six cards, so replace what you cut. `tools/read_article.py` searches an article, and `tools/editing.py` applies edits and publishes.
7. Run `tools/build_content.py`, then commit and push: `Add batch NNNN: 20 topics`.

To deepen published topics, `tools/deepen.py <first batch> <last batch>` prepares groups `D001`, `D002`…. Delegate them with `content/DEEPENING.md`, then blind-test, edit and publish as usual: `Draft("D001").publish()` updates the original batches.

For level 5, read every card with a warning, every fact of importance 1, and a random fifth of the rest. If more than 2% of that fifth is wrong, redo the group.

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
