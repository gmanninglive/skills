---
name: standup
description: Summarise a working day's agent sessions, issue-tracker changes, GitHub PR activity and notes-repo commits as stand-up bullets. Run at the end of the day for tomorrow's stand-up, or in the morning to cover the previous working day.
disable-model-invocation: true
argument-hint: "[morning | evening | YYYY-MM-DD] [owner=<github org>] [notes=<repo path>]"
---

Write my stand-up notes from what I actually did on one working day.

## 0. Settings

Read the `standup` section of `$XDG_CONFIG_HOME/agent-skills/config.yml` (default
`~/.config/agent-skills/config.yml`). An `owner=` or `notes=` argument overrides it for this run.

- `github_owner`: the GitHub organisation whose PRs count. Unset means every owner.
- `notes_repos`: git repos of notes or docs whose commits count (a vault, a wiki). Unset means none.
- `git_author`: the author name to filter those commits by. Unset means `git config user.name`.
- `issue_tracker`: `linear`, or `none` to skip tickets.

If the file or the section is missing, ask me for these once, then offer to save my answers there. Never
save them inside this skill's folder.

## 1. Pick the day

- `evening`, or no argument after 12:00 local time: today.
- `morning`, or no argument before 12:00: the previous working day. On a Monday that's Friday.
- `YYYY-MM-DD`: that date.

Work out the day's start and end in local time, then convert both to UTC (`date -u`). Transcript timestamps
are UTC ISO strings, so compare them as strings against those bounds. Say which day you're covering in the
first line of the output.

## 2. Gather (run the independent calls in parallel)

**Agent sessions.** Every `*.jsonl` under `~/.claude/projects/*/` (not `*/subagents/*`) modified on or
after the day's start, plus Codex's under `~/.codex/sessions/` when that folder exists. For each one:

- My prompts: entries with `.type=="user"`, not `isMeta`, timestamp inside the day. Keep string content, or the
  `text` parts of array content. Drop `<system-reminder>`, `<task-notification>`, `<local-command…>` and
  `<bash-…>` noise. Keep `<command-name>` lines, since they show which skill ran and on what.
- What came of it: the last ~1500 characters of assistant `text` content.
- A compacted session starts its continuation with "This session is being continued…": that summary is the
  best record of the earlier part of the day.
- Skip the session you're running in.

**Issue tracker**, when `issue_tracker` is `linear` (the Linear MCP's `list_issues`, `updatedAt` = the day's start, with id, title, status,
assignee, createdAt, completedAt and project):

- assignee `me`
- creator `me`

`updatedAt` doesn't say who made the change. Only count a ticket as my work if a session, PR or notes commit
backs it up, or I created, completed or own it. If a ticket someone else owns changed that day and nothing
ties it to me, leave it out.

**GitHub**, `github_owner` only when it is set: then ignore PRs in any other owner's repos, personal ones
included (`gh search prs --owner=<github_owner> --updated='>=<day>' --json number,title,state,isDraft,repository,author,url`;
leave out `--owner` when it is unset):

- `--author=@me`: my PRs
- `--reviewed-by=@me` and `--commenter=@me`: others' PRs I reviewed (filter out my own)

For PRs that say "merged", check they merged that day (`gh pr view --json mergedAt`) before saying so.

**Notes repos.** For each of `notes_repos`:
`git -C <repo> log --since=<start> --until=<end> --author='<git_author>'`.

## 3. Write it

I read these notes out loud, and English isn't everyone's first language. I must be able to read them in under
3 minutes, so keep the whole thing **under 250 words**.

Use these three headings, as I'll say them at stand-up, even when the notes cover an earlier day. Leave out
any that are empty:

- **Yesterday**: merged PRs, closed tickets, reviews finished, then research and decisions the team needs
  to know
- **Today**: open PRs and work still going, taken from the record. Don't invent plans
- **Blockers**: what's waiting, and on whom

Write in plain English:

- One short sentence per bullet, ideally under 15 words.
- Simple, common words. Say what changed for the people who use the product, not how the code works.
- No code names, file names, methods, flags, error codes or SHAs. Say "the claim list", not
  `InvoicesController`.
- At most one ticket number per bullet, in brackets at the end, e.g. "(ABC-123)". Leave out PR numbers.
- Group related work into one bullet. Six PRs for one feature is one bullet: "Checkout work: all 7 PRs are merged."
- No tables, no nested bullets, no bold inside bullets.
- Name people by first name.
- Leave out small things: comment tidy-ups, re-runs of CI, spec fixes, ticket moves.

Then, after the bullets and separated from them:

- Anything you couldn't confirm, e.g. a session that ends on a question or an unposted draft. One line each.

Never claim something happened that the record doesn't show.

Print the result in the chat. Don't post or save it anywhere unless I ask.
