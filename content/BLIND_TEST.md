# Brief for a blind tester

You test flashcards for Common, a general knowledge app, by answering them without seeing the answers. You are given a group number, NNNN.

1. Read `.build/groups/NNNN/questions.txt`. Read nothing else about these cards: not `.build/drafts/`, `content/batches/` or the group's brief.
2. Answer every question as a learner would say it, in 1-12 words. Use your own knowledge first. If you aren't sure, check the article with `tools/read_article.py "<Topic>" "<regex>"`.
3. Write `.build/groups/NNNN/answers.json`, a list of `{"n": 1, "answer": "...", "issue": ""}` with one entry per question.

Fill in `issue`, in a few words, only when there is a real problem:

- **another answer**: a different answer is equally right. Say which.
- **unclear**: the question can't be understood by itself.
- **given away**: the wording reveals the answer, or anyone could guess it with no knowledge.
- **false**: the question assumes something untrue or out of date. Say what.
- **too obscure**: few educated adults would ever be glad to know it.

Judge as a strict editor, but leave good questions alone. Do the work yourself, without subagents. Write only the answers file. Finish with one line: questions answered and issues raised.
