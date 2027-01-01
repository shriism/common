# Brief for a drafting agent

You write one batch of flashcards for Common, an app people play for fun every day to fill gaps in their general knowledge. An editor reviews your draft afterwards. You are told which topics to write and which draft file to write them to.

1. Read `content/GUIDE.md` and `content/batches/0001.json`. They set the rules, the format and the standard.
2. Run `python3 -c "import sys; sys.path.insert(0,'tools'); from library import batches; [print(f['id'], '|', f['statement']) for _, e in batches() for f in e['facts']]"` to see the facts already covered. Don't repeat them.
3. Read each topic's source, `.build/sources/<slug>.txt`. Read long ones in parts.
4. Write the draft file: a JSON list of `{"topic", "facts"}`. `topic` is the exact title on the first line of the source. `source` is the URL on its third line.
5. Run `tools/build_content.py --check <draft file>` and fix what it reports.
6. Reread every statement, detail, front and back against the source, and fix problems.

## What matters most

- **Only the source.** Every claim must be supported by the source text, never by memory alone. This includes details.
- **Worth knowing.** Pick what helps someone understand news, history, science, places and conversation. Prefer concrete knowledge (what, where, who, which, how it works, how two things differ) to dictionary definitions, word origins, academic classifications and lists of subfields. For a broad topic such as "Society" or "Science", pick the few ideas in it that an informed adult really uses.
- **Real flashcards.** The learner sees the front, recalls the answer, flips, and rates their own recall. A front must work with no options and lead to one specific, short answer.
- **Different angles.** Two cards for a fact must ask different things. Rewording the same question is not a second card.
- **Plain and lively.** Short fronts, everyday American English, and a detail line that is interesting enough to remember.
- **No truisms.** If a sensible adult could answer without knowing anything about the topic, drop it. "Customs are learned from others" is a truism. "Cuneiform is the oldest known writing" is knowledge.
- **Names and real cases.** Ask about real people, places, events and things. Concept examples should be familiar and specific ("Yoga spreads from India to American gyms"), not "a community adopts a practice".
- **Short backs.** Aim for 1-8 words. Every card must test its own fact, not its detail line.

## Limits

Write only your draft file. Don't edit other files, commit, push, browse the web or start subagents. Finish with one line: topics, facts and cards written, plus anything you were unsure about.
