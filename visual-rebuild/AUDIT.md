# Diff audit

Read every PR's diff in full against freshly fetched `origin/main`, with the designer's checkout and the main checkout both on disk. Read whole files where a hunk alone can't say what a change does. Write `<run dir>/audit.md` with the five sections below, citing file:line in both checkouts. Earlier `audit.md` files under `run_root` are precedent for the format.

Sort every changed hunk into exactly one bucket: **visual**, **behaviour** (flag it), **unrelated** (drop it) or **dead** (never called, so don't port it).

## 1. Behaviour changes

A table, numbered B1, B2, …: the change, where it is, and whether main already does it (and how). Behaviour includes:

- model changes: validations, normalisation, callbacks, new rules on shared models (and every other writer they hit);
- routes, new actions, redirects, permitted params, and stray params a new input posts;
- new or rewritten client-side controllers, autosave, live formatting, events with no listener;
- fields that become editable, required or hidden, or change their range or the variants they show for;
- app-wide boot or config changes (initializers, editor libraries), and monkeypatches of the design system;
- test edits that weaken an assertion rather than follow new markup.

## 2. Shared code

Every file the PR edits that other pages also render (shared components, partials, controllers used elsewhere). For each one: who else uses it (grep), and what those pages would do at the PR's base.

## 3. Reuse map

A table: each UI piece in the PR, the closest thing on main today (component, partial, client-side controller), and how close it is. This table is what lets the grill offer "reuse main's X" instead of porting. Check main's versions, not the PR base's: main may have rebuilt the same piece since the designer branched.

## 4. Main today

How main renders the affected pages now: the views, components and controllers involved, with file:line. Name the files a rebuild would touch.

## 5. Suspicious

The stale base and the main commits it collides with, dead code, preview-only seeds, unrelated fixes bundled in to get CI green, brittle selectors reaching into design-system internals, and translation changes (run the project's locale check if it has one). Check the designer's recurring issues in their `g-review` author file too, if there is one.

Finish when every changed file in every PR is accounted for in one of the buckets.
