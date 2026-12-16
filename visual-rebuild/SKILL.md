---
name: visual-rebuild
description: Rebuild a designer's PR or stack from main with only the visual changes, every behaviour change ruled on first. Pass a PR number or "Stack #N" to plan, or a ticket key to build one ticket.
disable-model-invocation: true
argument-hint: "<PR | PR URL | Stack #N | ticket key> [designer=<github login>]"
---

# Visual rebuild

A **visual rebuild** copies a designer's look onto main's behaviour. The designer's branch is a **visual reference**: read it for markup, classes and layout, then build from main's code, reusing what main already has. Every change beyond look is a **flagged change** that waits for my ruling. Designers' "visual" PRs often sit on stale bases and mix in behaviour, dead code and preview-only seed data.

If `g-review` keeps an author file for the designer (`$XDG_CONFIG_HOME/agent-skills/g-review/authors/<login>.md`, default under `~/.config`), read it: it lists their recurring habits.

## Settings

Read the `visual-rebuild` section of `$XDG_CONFIG_HOME/agent-skills/config.yml` (default `~/.config/agent-skills/config.yml`):

- `main_checkout`: a dedicated checkout of this repo kept on `origin/main` for side-by-side runs. Default: `<repo path>-visual-main`.
- `run_root`: where run directories go. Default: `<main_checkout>/tmp/visual-rebuild`.
- `issue_team`: the issue-tracker team for the spec and tickets.

Ask for any that are missing and offer to save them there. Never write settings or credentials into this skill's folder.

Past runs in `run_root` are precedent: read each `decisions.md` there before the grill.

## Pick the phase from the argument

- A **ticket key** (`ABC-1234`) → build that one ticket: follow [BUILD.md](BUILD.md) and stop.
- A **PR number**, PR URL or **"Stack #N"** → plan: run the steps below, in one unbroken session, and stop at step 7.

## Plan

### 1. Resolve the target

- `git fetch origin` before any diff. A stale `origin/main` can invent a whole flagged change.
- A "Stack #N" is not a PR number: resolve it with `gh api repos/{owner}/{repo}/stacks/N`. List every PR with its author, head branch, base and size.
- Find the **base age**: `git merge-base origin/main <head>`, then `git log --oneline <merge-base>..origin/main -- <files the PR touches>`. Commits there mean main has moved under the designer; the audit must account for each one.
- Name the run `<slug>` (`pr1234`, `stack56`) and make the run directory `<run_root>/<slug>/` with `main/` and `pr/` inside it. Copy `shoot.mjs` from this skill's folder into it (Playwright resolves from the script's location, so it has to live inside a checkout that has Playwright installed).

Done when you can say, per PR: what it claims, its head SHA, and which main commits it predates.

### 2. Run main and the designer's branch side by side

| Checkout | Path | Ports |
|---|---|---|
| main | `main_checkout` (reuse; `git switch --detach origin/main` when its tree is clean) | 3200, and 3236 for an asset dev server |
| designer | `<repo path>-visual-<slug>`, made with `git worktree add` by hand (worktree hooks can mangle branch names that contain `/`) | 3100, and 3136 |

The developer's own server usually holds 3000, so leave it alone. Set up each new checkout the way the project's README or agent docs say: copy the local env file and any development key from the main working copy (chmod 600 for keys), install dependencies, migrate, and build assets. A branch with no migrations can share the dev database; a branch with migrations gets its own. If a command is blocked for you, give me the `! cd <path> && …` line to run myself.

Ask me which development login to use for screenshots, and pass it to `shoot.mjs` as `LOGIN_EMAIL` and `LOGIN_PASSWORD` in the environment. Never write it to a file. Pick records that cover every state the PR touches: open and closed, empty and populated, each variant the view serves, and the validation-error re-render.

Done when both servers return 200 on every page in your shot list.

### 3. Audit and screenshot, in parallel

Dispatch two background subagents in one message. Give each the run directory and the PR list.

- **Diff audit**: follow [AUDIT.md](AUDIT.md) and write `<run dir>/audit.md`.
- **Screenshots**: on both servers, run `node <run dir>/shoot.mjs <base> <run dir>/<main|pr> <name>=<path> …` for every page and state. Read each `main/` and `pr/` pair and list every visual difference, plus every console error and redirect the script prints.

While they run, open the grill with questions that need neither report (step 4). When they report, check each behaviour claim against main at file:line before it becomes a question. Subagent claims can be wrong.

Done when you hold two lists: the **visual target** (every difference, by page) and the **flagged changes** (numbered, each verified).

### 4. Grill every flagged change

Use the `grilling` and `domain-modeling` skills. Ask in rounds, with a recommended answer on each question. Ask these first:

- **Carry over prior rulings?** List every earlier `decisions.md` ruling this PR touches again, and ask once whether they all stand. Usual defaults: visual-only; keep design-system components the designer picked on purpose; leave the designer's PRs untouched and credit and link them in ours; generic design-system bugs get fixed in the design system, not worked around in the app.
- **Reuse over port**: where main already has the component or controller, the question is "reuse main's X" rather than "port the PR's X".

Done when every flagged change and every visual difference that needs a decision has a ruling, and the frontier is empty. Then write the rulings table to `<run dir>/decisions.md` (header: PR, branch, dates, pointers to `audit.md` and the screenshots).

### 5. Spec

Follow the `to-spec` skill here (if it can't be invoked from a skill, read its `SKILL.md` and follow it). Publish to the issue tracker under `issue_team`, in the current cycle if the work is planned for it, otherwise the backlog. Link the designer's PRs, and link any existing ticket the work fulfils. Testing seams, unless I pick others:

- request or controller tests on the pages, carrying every ruling the HTML can show;
- browser tests only for JavaScript behaviour;
- visual parity checked by hand with `shoot.mjs` against the designer's server, and kept out of CI.

### 6. Tickets

Follow the `to-tickets` skill the same way. Slice it like this:

- a **shell** ticket first: the page layout, with the existing sections moved across unchanged so the page still behaves exactly as on main;
- then one ticket per section. Chain tickets that edit the same view, so each stacks on the one below;
- a ticket for each accepted behaviour change, with "this PR changes behaviour" in its title or body;
- a bug found during the audit gets its own backlog ticket, related to the spec rather than a sub-issue of it.

Every ticket body names `<run dir>/decisions.md`, the shot list for its pages, and its done-when: screenshots match the designer's branch except where a ruling says otherwise.

### 7. Stop

Report the tickets as a table (key, title, blocked by, status) in stack order, plus whether the two servers are still up. The next step is mine: clear the context, then run this skill with the first ticket key.
