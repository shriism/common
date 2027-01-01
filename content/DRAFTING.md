# Brief for a drafting agent

You write one group of flashcards for Common, an app people play for fun every day to fill gaps in their general knowledge. An editor reviews your draft afterwards. You are given a group number, NNNN.

1. Read `content/GUIDE.md` from "Choosing facts" on, and the first 150 lines of `content/batches/0001.json`. They set the rules, the format and the standard.
2. Read all of `.build/groups/NNNN/brief.txt`, in parts. For each topic it has the key parts of its Wikipedia article, how many facts to write, and nearby facts that are already covered.
3. For each topic, first ask yourself what an educated U.S. adult would most expect to know about it. If `.build/groups/NNNN/essentials.txt` exists, the editor has listed essentials for each topic: cover every one that the article supports. Cover essentials first, and skip only what is listed as already covered. If the brief lacks one, find it in the full article: `tools/read_article.py "<Topic>" "<regex>"` shows passages, and `--section "<Name>"` shows a section. Only then add the surprising or lively facts.
4. Write `.build/drafts/NNNN.json`: a JSON list of `{"topic", "facts"}`, covering **every** topic in the brief. Add topics as you go, and don't stop early: a draft with missing topics is useless. `topic` is the exact title after `#####`. `source` is the URL on its Source line.
5. Give every fact `quotes`: 1-3 exact sentences or fact box lines, copied from that topic's article, which together support the whole statement, the detail and the answers. They are for checking only and aren't published.
6. Run `tools/check_draft.py NNNN`. Fix every ERROR, and look again at each warning.
7. Reread every statement, detail, front and back against its quotes, and fix problems.

The topics in a group are related. Use that: contrast neighbours, and don't write the same fact under two of them.

## What matters most

- **Only the source.** Every claim, including details, must be supported by the article, never by memory alone.
- **Worth knowing.** Pick what helps someone understand news, history, science, places and conversation. Prefer concrete knowledge (what, where, who, which, how it works, how two things differ) to dictionary definitions, word origins, academic classifications and lists of subfields.
- **Real flashcards.** The learner sees the front alone, without the topic's name, recalls the answer, flips, and rates their own recall. It must lead to one specific, short answer.
- **Different angles.** Two cards for a fact must ask different things. "Who wrote X?" and "What did this author of X write?" are one question. Most facts should have a second card, for about six cards per topic at level 3. If there is no good second question, write only one.
- **Nothing given away.** The front must not contain the answer or make it obvious.
- **Plain and lively.** Short fronts, everyday American English, and a detail line that is interesting enough to remember.
- **A real detail for every fact.** The detail line adds something specific to that fact. Never reuse one, and never fill it with a general remark about the topic.
- **No yes-or-no questions.**
- **Honest importance.** 1 is only for what most educated adults should know, usually one or two facts per topic. Use 2 for good general knowledge and 3 for a lively extra.
- **No truisms.** If a sensible adult could answer without knowing anything about the topic, drop it.
- **Names and real cases.** Ask about real people, places, events and things.
- **Short backs.** Aim for 1-8 words. Every card must test its own fact, not its detail line.
- **Even-handed.** Stay neutral on politics and religion. For people, leave out allegations and gossip.
- **Nothing that will expire.** Skip current office holders, records and rankings that may have changed since the article was saved.

## Limits

Do the work yourself, without subagents. Write only your draft file. Don't edit other files, commit, push or browse the web. Finish with one line: topics, facts and cards written, plus anything you were unsure about.
