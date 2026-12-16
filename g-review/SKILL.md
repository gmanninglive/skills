---
name: g-review
description: Adversarial code review of one or more PRs in sub agents, surfacing only critical/high issues, then walking through each issue one by one
disable-model-invocation: true
argument-hint: <PR> [PR...]
---

For the following PRs, do an adversarial code review in a sub agent. Run one sub agent per PR, in parallel.
Each sub agent works in its own git worktree with the PR head checked out. Launch each one in its own
message so worktree hooks don't race on `.git/config`. If the project's agent docs say how to give a worktree
its own database, follow them.

Raise only the critical or high severity issues, or any medium severity issues that may escalate to high severity.

Every critical or high issue must be proven with a failing test:

- Write a test against the PR head that fails because of the issue, run it with the project's test runner,
  and confirm the failure is the one claimed (not a setup or fixture error).
- Reach the failing state the way production does: through the entry point a user or job would call (a
  controller, a policy, a public model method). Don't call internals past their guard, or write records in a
  state the guards forbid. Before reporting, trace how a user reaches the state and cite the `file:line` of
  each guard on the way. If a guard blocks it, drop the issue.
- Return the test path, the test code and the failure output with the issue.
- If the issue can't be proven with a failing test, downgrade it to medium and say why it couldn't be proven.
- The proof tests are scratch: never commit or push them to the PR branch.

When suggesting comments, use plain English and write them for a reader who is not a native English speaker.

## Author files

Author files live outside this skill, in `$XDG_CONFIG_HOME/agent-skills/g-review/authors/` (default
`~/.config/agent-skills/g-review/authors/`), one per GitHub login: `<github-login>.md`. Never write them
inside the skill folder. Look up the author with `gh pr view <PR> --json author`, and if their file exists,
pass its full contents into that PR's sub agent prompt (worktree sub agents can't be relied on to read it
themselves).

- Follow its **Context** section as extra review instructions.
- Check findings against its **Recurring issues**. When one matches, label it "seen N times before" and attach
  the recorded resolution and comment. A recurring issue is reported whatever its severity.

## Walkthrough

Once each review is complete, return the results to the main agent. Then we go through each issue for each
review, one by one. Before presenting an issue, check its reachability claim against the code yourself. For a
recurring issue, propose its recorded resolution and ask me to confirm it; for a new issue, ask what to do.

After I decide each issue, update the author's file (create it and its folder if missing, with empty Context
and Recurring issues sections):

- A recurring issue: add the PR number and date to its **Seen** line. If I chose a different resolution,
  update it.
- A new issue: add an entry only if I say it is worth tracking, so one-off bugs stay out.

Entries describe the code pattern and the decision, never the person:

```markdown
### <short name of the pattern>
- Recognise by: <how to spot it in a diff>
- Resolution: <what I decided, e.g. request changes, accept, fix it myself>
- Comment: "<suggested PR comment, plain English>"
- Seen: #<PR> (<YYYY-MM-DD>), …
- Raised with author: no
```

## Escalation

When an entry reaches 3 sightings and **Raised with author** is `no`, draft a short plain-English note for me
to send, saying this has come up several times and what to do instead. Once I confirm it was sent, set
**Raised with author** to the date. If it is seen again after it was raised, suggest a rule for the repo's
`AGENTS.md` or the `code-review` skill instead, as authors who work through agents will keep repeating it
until the agent's instructions change.

PRs: $ARGUMENTS
