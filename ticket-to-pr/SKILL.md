---
name: ticket-to-pr
description: Use when shipping a feature, fix, or refactor and you want a high-quality, reviewable PR with zero rework. Combines interview-driven scoping (catches scope creep), granular code writing (small digestible commits), Code Health verification (no regressions), and vault drift analysis. Enforces strict checkpoints at each phase—scope sign-off, validation plan approval, per-unit code review—before opening a PR. Produces minimal, justified changes with clear decision trails.
model: opus
---

Think of this as a checklist for getting from a ticket to a solid PR—one that won't need rework and that a reviewer can actually understand in one sitting. We do this by asking the right questions upfront, catching scope creep before it becomes a problem, writing specs alongside code (not after), and making sure we're not leaving technical debt in our wake.

---

## Prerequisites

You need three things:
- **A ticket:** Linear URL or ID, or just a request that'll become one.
- **A single purpose:** One feature, one fix, one concern per PR. Not three things smooshed together.
- **A working directory:** The project root.

### Optional tooling — check once, before Phase 3

Two phases lean on things that don't exist in every project. Check for both up front and say which you found:

- **Code Health tools** (`pre_commit_code_health_safeguard`, `analyze_change_set`) come from the CodeScene MCP server. Not connected? Drop every Code Health gate below and say so once: "No CodeScene MCP here, so no Code Health gate — tests and review are the quality bar." Don't substitute a different linter and call it Code Health, and don't guess a score.
- **A vault** is a separate docs repo the project treats as its source of truth. No vault? Skip Phase 5 and say so once: "No vault in this project — skipping drift analysis." Don't repurpose the phase into a README-editing pass unless asked.

---

## Phase 1: Ticket Evaluation & Scoping

### The Job
Look at the ticket and ask: "Can we do this in one PR, or is this actually three PRs in disguise?"

### How

1. **Grab the ticket.**
   - If it's a URL: pull the title, description, acceptance criteria, any linked work.
   - If it's just a request: suggest a Linear ticket first, or work with what you've got.

2. **Smell test for scope.**
   
   Too big looks like:
   - Touching three unrelated systems at once (adding a feature AND fixing auth AND updating docs).
   - Acceptance criteria that span 3+ different areas.
   - Feels like 2+ days of solid work.
   - Multiple people would naturally split it up.

3. **Make the call:**
   - **Scope looks good?** Move to Phase 2 (the interview).
   - **Scope is bloated?** Stop and suggest a breakdown into smaller tickets (1–3 days each). Ask: "Should I split this up and we do one piece, or keep it together?" If they want to split it, create the tickets and pick one to start with.

---

## Phase 2: Interview Process

### The Job
Get past the ticket description and figure out what we're *actually* solving, what the constraints are, and what "done" really looks like. Think of it like a detective asking questions before starting an investigation—get the facts straight before you code.

### The Questions

**1. What's the actual problem?**
   - Forget the ticket title. From the human using this—what does "done" feel like?
   - Is someone complaining about a bug? Are we hitting a performance wall? Is something broken in production?
   - Repeat it back: "So if I'm right, we're solving X by doing Y?"

**2. What can't we touch?**
   - Any parts of the code that are off-limits?
   - Are we locked into backward compatibility, or can we break things?
   - Any performance targets, or deadlines, or infrastructure constraints?

**3. What changes?**
   - Which files or systems need tweaking?
   - Are we building something new, or reshaping what's there?
   - Any database schema changes, or data migrations?

**4. What could go wrong?**
   - If X breaks, is that acceptable or do we need to catch it?
   - Are there timing issues, or things that have to happen in order?
   - Is this going to run on multiple threads or processes? Do we care?

**5. How do we know it's done?**
   - Can we write a test that proves it works?
   - How would you manually test this (your answer tells us what we might miss)?
   - Is there a rollout plan? Are we sneaking this in with a feature flag, or flipping a switch?

**6. Cut it down.**
   - What's the bare minimum that solves the problem?
   - Any nice-to-haves we can defer?
   - "Do we *have* to handle that edge case, or is that a separate task?"

### Scope Creep Guardrail

**Watch for this pattern:** during the interview, answers start expanding the ticket.

Red flags:
- "While we're at it, we should also..."
- "The current code has a bug we need to fix too..."
- "We'll need to refactor X first..."

**When you spot it:**
1. Call it out: "This sounds like X, which wasn't in the original ticket. Is it essential, or is this a follow-up?"
2. If essential: loop back and re-evaluate scope (might need to break it up).
3. If follow-up: create a new Linear ticket and note it.
4. Keep the interview focused on the original ask.

**Hard stop:** If scope keeps expanding after pushback, stop. Say: "This is now 2–3 tickets. Should we split it, or do you want to tackle it all at once?" Don't guess.

### What You End Up With

A bullet list:
- The problem in one sentence.
- What changes (files/systems).
- Constraints (what we can and can't do).
- Success criteria (what "done" looks like).
- Edge cases and how we handle them.
- Any follow-up work we spotted (with new tickets if you created them).

**Confirm:** "Does this match what you meant, and is the scope locked?" Loop until yes.

---

## Phase 3: Validation Plan

### The Job
Write down *how we'll know* the code works before we start coding. Get the user's buy-in on the plan. This is your safety net—if you follow it, you won't ship broken code.

### Steps

1. **Convert acceptance criteria into tests.**
   - Each criterion becomes a concrete test or manual check.
   - Example: "Users can upload files" becomes: "Write a test: upload 10MB file, confirm it stays put and you can get it back."

2. **Add code quality checks.**
   - Code Health: we run `pre_commit_code_health_safeguard` before each commit.
   - Before opening the PR: `analyze_change_set` to make sure we didn't accidentally break anything.
   - If Code Health drops, we refactor until it's solid again. No exceptions.
   - No CodeScene MCP? Leave this section out of the plan rather than listing checks we can't run.

3. **Remember the vault.**
   - After we're done coding, we scan the vault to see if documentation is out of date.
   - You sign off on each change we need to make there.
   - No vault? Leave this section out too.

4. **Present it:**
   ```
   Validation Plan
   ===============
   
   What Works:
   - [ ] Test: <name> — proves <outcome>
   - [ ] Manual: <step> — confirms <outcome>
   
   Code Quality:  (omit if no CodeScene MCP)
   - [ ] pre_commit_code_health_safeguard passes; Code Health ≥ 9.0
   - [ ] analyze_change_set passes; no surprises vs. main
   - [ ] If Code Health drops, refactor until it's back up
   
   Documentation:  (omit if no vault)
   - [ ] Scan vault for outdated info
   - [ ] You review and approve any changes we need to make
   ```

5. **Get the nod.**
   - Ask: "Does this cover everything you need?"
   - Not sure? We refine and ask again.

---

## Phase 4: Implementation

### The Job
Have a separate agent write minimal, reviewable code. One unit of work at a time. Specs live alongside code, not after.

### Prerequisites
- Interview is done and documented.
- Validation plan has your thumbs-up.
- (If touching existing code) We've checked the baseline Code Health.

### Steps

1. **Map out the units.**
   - Before writing anything, list the chunks of work (usually 1–5).
   - Each unit = one concern, with tests baked in.
   - Example:
     ```
     1. Add migration + schema tests
     2. Add model logic + unit tests
     3. Add API endpoint + integration tests
     ```
   - Show it to you: "Does this order make sense?"

2. **Build one unit (code + specs together).**
   - **Read the existing code first.** See how it's styled, how it works. Match that.
   - **One concern per unit.** Not "arbitrary number of lines"—one migration, one method, one endpoint. Thing is, specs test it too.
   - **Inside each unit, do this:**
     1. Write the test first (or at the same time as code). Describe what should happen.
     2. Write just enough code to make the test pass.
     3. Run the test. It passes, right?
     4. Sanity check: does the test actually test behavior, or is it just copying the code?
   - **Keep it simple.** No speculation, no "just in case" abstractions. Touch only what the ticket asks for. If a line doesn't have a reason, delete it.
   - **Don't fix style.** Match what's there, even if it's not what you'd write.
   - **Run the tests.** Don't run the formatter (you handle that with LSP and pre-push hooks). Fix the actual problem, never hide a failure.

3. **Stop at the checkpoint.**
   - Tell me what changed (brief): code and tests together.
   - Tell me: tests passing, specs aren't just echoing code.
   - Ask: "Next unit, or stop to review this one?"
   - **Don't commit yet.** Waiting for your say-so.

4. **Code Health check.**
   - After a unit is ready, run `pre_commit_code_health_safeguard`.
   - If Code Health is below 9.0, refactor the unit until it passes.
   - Don't move to the next unit until this one is clean.
   - No CodeScene MCP? Skip this step; the unit's tests passing is the gate instead.

5. **Review if needed.**
   - You read the code, ask questions.
   - We fix what you flag.
   - Tests run again.

6. **Commit (with your permission).**
   - Message says what changed and why.
   - One idea per commit; a reviewer should get it in one read.

7. **Loop.**
   - Next unit. Repeat.

### The Hard Rules

- **No commit without you saying the word.** Doesn't matter if it's ready. You say it, we commit.
- **Database changes are a checkpoint.** `migrate`, `rollback`, `seed`—each one stops and asks. Mentioning we're about to do it isn't permission.
- **Tests must pass.** Don't skip them, don't mark them pending, don't turn off the linter rule. Fix the actual problem.
- **Stay in the lane.** If you spot unrelated cleanup, note it. Don't do it now.
- **Clean up after yourself.** If your changes orphaned a variable or method, remove it.

---

## Phase 5: Vault Drift Analysis

### The Job
**No vault in this project? Skip this phase.** Say so in one line and go straight to the PR.

Make sure the vault stays the single source of truth. Code changes, decisions get made during implementation—the vault should reflect all of that.

### Steps

1. **After code is done:**
   - Figure out which vault sections relate to this work (design docs, API docs, decision logs, etc.).
   - Scan them for "this is out of date" or "this is missing."

2. **Sort the drift:**
   - **New decisions we made** (e.g., why we picked approach A over B, or constraints we found).
   - **Architecture changed** (diagrams, descriptions need updates).
   - **API changed** (new endpoints, different responses, removed fields).
   - **Edge cases documented?** (error handling, concurrency, timing stuff).

3. **Show you:**
   ```
   Vault Needs Updates
   ===================
   
   [File] — out of date because: [reason]
   - Old version: [what it says]
   - Should say: [what it should say]
   
   [File] — missing: [what should be there]
   ```

4. **Get your call for each one.**
   - "Should we update the vault to [X], or do you want to code comment this instead?"
   - Options:
     - "Yes, update it to [X]"
     - "No, leave it; I'll add a code comment"
     - "New note for the vault: [decision]"

5. **Update the vault as you approve.**
   - Keep it terse. Link to code. Use wiki-links.

6. **Done.**
   - Vault matches code.
   - Decisions are written down.
   - Next person reading the vault gets the full picture.

---

## Core Principles (Throughout)

### Think Before Coding
Say what you're assuming. If there are different ways to do it, mention them. If something's confusing, stop and ask.

### Simplicity First
Minimum code that solves the problem. No abstractions for one-off use. No "flexibility" that wasn't asked for. If 200 lines could be 50, rewrite it. Think: "Would a senior engineer look at this and say I'm overcomplicating?"

### Surgical Changes
Don't "improve" adjacent code or formatting. Don't refactor what isn't broken. Match the style that's there. Every changed line traces back to the ticket. Clean up only what your changes broke.

### Code Health Isn't Negotiable
Target 10.0 (or at least 9.0+). Run safeguards before every commit. If Code Health drops, refactor. No bypassing this—it's not being pedantic, it's protecting the codebase from slowly getting harder to work with. Where the CodeScene MCP isn't connected there's nothing to measure: say so once, and let tests and review carry the quality bar.

### Goal-Driven
Write success criteria before you start. Transform acceptance criteria into tests. Verify before you're done. Loop until you can say: "It works the way we said it would."

### Tone
Plain English. No jargon (unless you have to—define it once if so). Lead with the answer. Assume you're talking to someone who's been doing this 30+ years, so speak plainly but precisely. No massive paragraphs.

---

## The End Result

A PR that:
- Does one thing, well.
- Has a clean commit history (each commit makes sense by itself).
- Passes Code Health checks (no regressions).
- Has tests that prove it works.
- Is documented (code and vault aligned).
- Is actually reviewable (small chunks, clear messages).

---

## Running This

When you hand me a ticket:

1. **Phase 1:** I look at scope. If it's bloated, I propose splitting it. You decide.
2. **Phase 2:** I interview you. We nail down the actual problem and constraints. I catch scope creep.
3. **Phase 3:** I write a validation plan. You sign off.
4. **Phase 4:** I code one unit at a time. You review at each checkpoint.
5. **Phase 5:** If there's a vault, I check it for drift and we update it together. No vault, I skip it and say so.
6. **Done:** PR is ready to merge, or ready to commit if we're not doing a PR.

---

## When Things Go Sideways

- **Scope creeping during interview:** I pause and ask if that's essential. If not, new ticket. If yes, we loop back to Phase 1.
- **Requirements don't align:** I call it out. You clarify.
- **You disagree with the validation plan:** Back to Phase 3, we refine.
- **Code Health doesn't restore:** Refactor. No moving on. (Only where the CodeScene MCP is connected.)
- **Test fails:** Fix the bug, not the test. If the spec is wrong, fix the spec.
- **Specs just copy the code:** Rewrite them. They should test *behavior*, not echo implementation.

---

## Quick Sanity Check

Before I commit anything, I should be able to say:

- **What problem are we solving?** (You told me in the interview.)
- **How do we know it works?** (The validation plan.)
- **Is every line justified?** (Yes, it traces to the ticket.)
- **Is code quality solid?** (Code Health ≥ 9.0—or tests green and reviewed, where Code Health isn't available.)
- **Is the vault up to date?** (Yes—or there's no vault, and I said so.)
- **Can a reviewer follow this?** (Yes, granular commits, clear messages.)

If any of those are fuzzy, we don't move on.
