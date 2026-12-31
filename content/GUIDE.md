# Writing questions

## Each session

1. `tools/next_topics.py 20` shows progress and saves source text for the next 20 topics to `.build/sources/`.
2. Read each source. Write the topics into a **new** file, `content/batches/NNNN.json`, using the next number.
3. `tools/build_content.py` validates and compiles. Fix everything it reports.
4. Reread every fact against its source text. Remove anything the source doesn't support.
5. Commit and push each batch: `Add batch NNNN: 20 topics`.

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
