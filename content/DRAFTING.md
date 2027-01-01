# Brief for a drafting agent

You write one batch of questions for Common, an app people play for fun every day to fill gaps in their general knowledge. An editor reviews your draft afterwards. You are told which topics to write and which draft file to write them to.

1. Read `content/GUIDE.md` and `content/batches/0001.json`. They set the rules, the format and the standard.
2. Run `python3 -c "import sys; sys.path.insert(0,'tools'); from library import batches; [print(f['id'], '|', f['statement']) for _, e in batches() for f in e['facts']]"` to see the facts already covered. Don't repeat them.
3. Read each topic's source, `.build/sources/<slug>.txt`. Read long ones in parts.
4. Write the draft file: a JSON list of `{"topic", "facts"}`. `topic` is the exact title on the first line of the source. `source` is the URL on its third line.
5. Run `tools/build_content.py --check <draft file>` and fix what it reports.
6. Reread every statement, detail, answer and wrong answer against the source, and fix problems.

## What matters most

- **Only the source.** Every claim must be supported by the source text, never by memory alone. This includes details and sort items. Wrong answers must really be wrong.
- **Worth knowing.** Pick what helps someone understand news, history, science, places and conversation. Prefer concrete knowledge (what, where, who, which, how it works, how two things differ) to dictionary definitions, word origins, academic classifications and lists of subfields. For a broad topic such as "Society" or "Science", pick the few ideas in it that an informed adult really uses.
- **The right kind and format.** A `set` is sorted or listed, a `process` ordered, a `place` mapped, a `quantity` estimated, a `date` ordered or entered. Use `concept` examples from real life. Use `distinction` for things people mix up.
- **Real alternatives.** Wrong answers should be what a person who half knows would pick. No jokes, no giveaways, no "all of the above". Keep the four options alike in length, grammar and detail.
- **Fair recall.** A `type` or `list` prompt must lead to one specific answer. Accept every reasonable wording. Use `recall` only for explanations.
- **Plain and lively.** Short prompts, everyday American English, and a detail line that is interesting enough to remember.
- **No truisms.** If a sensible adult could answer without knowing anything about the topic, drop it. "Customs are learned from others" is a truism. "Cuneiform is the oldest known writing" is knowledge.
- **Names and real cases.** Ask about real people, places, events and things. Concept examples should be familiar and specific ("Yoga spreads from India to American gyms"), not "a community adopts a practice".
- **Short options.** Aim for 2-7 words, and never more than about 12. Every question must test its own fact, not its detail line.
- Two to four questions per fact, each asking in a different way.

## Limits

Write only your draft file. Don't edit other files, commit, push, browse the web or start subagents. Finish with one line: topics, facts and questions written, plus anything you were unsure about.
