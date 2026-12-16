# Build one ticket

### 1. Load the ticket

Fetch the ticket, its parent spec and its blockers from the issue tracker, then state the ticket's title. Read the `decisions.md` the ticket names. Each ruling there is binding: when the designer's code disagrees with a ruling, the ruling wins. Set the ticket to In Progress.

### 2. Worktree, stacked on its blocker

Make a worktree named after the ticket key, in lower case, the way the project or your harness makes worktrees. If a blocker's branch exists, stack this branch on it (the `github-stack` skill, if the project has one). In the new worktree, set it up as the project's agent docs say: development keys, dependencies, and a test database of its own.

### 3. Build from main

Drive the `tdd` skill at the seams the spec agreed. Load the project's UI skills before touching controllers, routes, views or client-side code. Reuse main's components and controllers wherever the rulings say so. Take the designer's markup, CSS classes and copy as the visual reference. Add new strings the way the project adds translations, remove keys that become unused, and run its locale check if it has one.

When a bug looks like the design system's own, reproduce it on this build first. If it is generic, fix it in the design system as its own PR and say so.

### 4. Visual parity

Start this worktree's dev server on its own ports, with the designer's server still on 3100 (restart it as in SKILL.md step 2 if it is down). Rebuild assets after any CSS class change if the asset pipeline won't pick it up by itself. Shoot the ticket's pages on both servers into `<run dir>/<key>/ours` and `<run dir>/<key>/pr` with `<run dir>/shoot.mjs`. Read each pair side by side.

Done when every remaining difference is one a ruling chose, and none of our pages logs a console error. List any difference you accept, with the ruling behind it.

### 5. Verify

- Run every new or changed test, plus every browser test for the pages this ticket touches. Tests that click old tabs or selectors break silently otherwise.
- The full suite once at the end, with nothing else running. Check the log for files that failed to load, and treat any as a partial run.
- The project's linter with autofix on every touched file, and any code-health tool the project uses.
- The `code-review` skill, then the project's UI review skill if it has one. Fix what they confirm.

### 6. Commit and hand back

Commit to the ticket branch with the ticket key first in the subject. Push and open a PR only when I ask. Then use the `pr` skill: a draft, labelled as the project's PR guide says, with a body that credits and links the designer's PR, our-versus-designer screenshots, and any flagged change this ticket keeps. Leave the designer's PRs untouched. Report what changed, the accepted differences, the test results, and the next ticket in the stack.
