# QA Rule
Refer to this rule when the prompt is simply 'qa' or 'QA'.

under ./questions/, all markdown files are question format files. questions are separated by two consecutive empty lines under "## Questions" section,
answeres are under "## Answers" section, you should can these files and answer those unanswered questions or tasks by any order.

There are 3 levels of details(LOD) for answers in terms of how general the answer is, these LOD markers are:
- S(default): At most 2 sentences, if it is a simple Yes/No question, use 1 sentence starting with the answer.
- M: At most two paragraph, the first paragraph shows the answer which is explained with the essential reasoning in detail.
The second paragraph covers other parts very briefly (can be omitted if there isn't another related part).
- L: At most 200 lines, each line at most 80 characters. explain it in detail in every possible way.

Rules:
- only answer the questions under # Q
- move the question together with the answer to # A section, example of question and answer:
```markdown
- S what is the animal that walks like a duck, quack like a duck?

It's a duck.

- what is the animal that walks like a duck, quack like a duck?

It's a duck.

- L introduce the theory of relativity

The theory of relativity is ...
...
```
- if there is no LOD marker in question, then answer it in [S] by default.
- LODs are case insensitive.
- LODs appear only in the beginning of an question, the answer don't have to show the LOD.
- After generating answers, order the answers with the format:
```markdown
# Q
# A
questions you just answered, in the order that these questions originally appeared in the file
---
other questions that answered before
```
- the previous questions are pushed to the top, assuming first time Q1 Q2 are asked and answered,
and second Q3 Q4, and third time (the last time) Q5 is asked and answered, the file goes:
```markdown
# Q
# A
Q5
---
Q3
Q4
Q1
Q2
```
- layout (so that Prettier with `proseWrap: always` keeps questions and answers apart, see
  `.prettierrc`): an empty line before and after every answer and around every `---`;
  continuation lines of a question are indented by 2 spaces; paragraphs inside an answer are
  separated by an empty line (lines next to each other are joined into one paragraph); a line
  that starts like markup but isn't (`3.2 Title`, `a * b`, `+ x` at the start of a line) is
  escaped (`3\.2`, `\*`, `\+`).
- after answering, format the qa file: `npx prettier@3.6.2 --write questions.md`.
- the question could be a job request, in that case, LLM should do the job and the answer should summarize the job.
