---
name: next-steps
description: Order what's left to do, then walk me through each step: decisions with a recommendation, my tasks to mark done, your tasks to approve.
disable-model-invocation: true
---

Turn whatever is unfinished in this conversation into an ordered plan, then walk it with me one step at a time. The plan is **live**: every answer or outcome I give can add, drop or reorder steps.

## 1. Build the plan

Gather every loose end: unanswered questions, unfinished work, things you said you'd check, follow-ups we deferred. Give each one a kind:

- **decision**: needs my call between options.
- **my task**: only I can do it (run a prod console snippet, approve something, talk to someone, click through a dashboard).
- **your task**: you can do it yourself, once I approve it.

Order them by when they must happen: a step comes after everything it depends on, and a decision comes before the work it would change. The step is done when every loose end is on the list or you've said why it's dropped.

Show the list as a numbered table: step, kind, what it unblocks.

## 2. Walk the steps

Take each step in order, one per `AskUserQuestion` call, never batched. Every question stands alone and ends with a `Skip for now` option.

- **decision**: say what you found that makes it a question, in one or two sentences. Options are the real alternatives (at most three), each with its consequence; the one you recommend is first, labelled `(Recommended)`, and the question says why.
- **my task**: say exactly what to do (the snippet, the link, who to ask). Options: `Done`, `Drop it`, `Skip for now`. Tell me to use the free-text option to mark it done with an outcome, such as a console result or what someone said.
- **your task**: say what you'll do and what it changes. Options: `Do it`, `Drop it`, `Skip for now`. Act only on `Do it`, then report the result in one line.

`Skip for now` moves the step, and every step that depends on it, to the back of the queue. Carry on with what doesn't depend on it.

## 3. Re-plan after each answer

After every answer, re-read the plan against it: drop steps the answer made moot, add steps it created, reorder if dependencies moved. When the plan changed, show the updated table with the change marked; when it didn't, say so in one line. Then ask the next step.

When only skipped steps remain, offer them again in order. If I skip one a second time, it stays parked. Finish with the final table: done, dropped, parked.
