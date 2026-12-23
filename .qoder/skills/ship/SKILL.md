---
name: ship
description: Run the full AgriPedia change loop for one feature/fix — clarify, branch, spec, plan, failing tests, implement, verify, PR, watch CI to green. Accepts a task description OR a path to a human-authored spec (validated, not rewritten; an implementation plan is always generated for review). Supports checkpoints (--until spec|plan|tests|verify) and resuming a stopped run (/ship resume <branch>). Use when the user says /ship <task>, "ship this", "ship the spec at <path>", or asks to take a change from idea to pull request. Output is always a PR, never a merge.
---

<!-- Qoder port of .claude/skills/ship/SKILL.md — that file is canonical;
  keep this copy in sync with it. Qoder's skill format is identical, so the
  body is verbatim. -->

# /ship — the AgriPedia loop as one command

Take a single feature or fix from description to a green pull request.
It ends at a PR URL — merge and deploy are always human.

## Input

```
/ship <description>                 full run, steps 1–8
/ship docs/specs/<file>.md          human-authored spec — validate, plan, STOP for
                                    plan review by default (resume to continue)
/ship <description> --until spec    stop after spec — review WHAT
/ship <description> --until plan    stop after implementation plan — review HOW
/ship <description> --until tests   stop after failing tests — review the contract
/ship <description> --until verify  implemented + green locally, no PR yet
/ship resume <branch>               continue a stopped run where it left off
```

One change per invocation. If the description contains multiple unrelated
changes, ask the user to split, then ship the first. Natural-language stops
("ship X but stop after the plan") map to the same checkpoints.

For non-trivial tasks (new page, multi-file feature, anything touching
data flow), suggest `--until plan` if the user didn't — spec + plan review
before code is the cheapest review that exists.

### Human-authored spec input

When the input is a path to an existing spec (or "ship the spec at …"),
the user owns WHAT — the spec step becomes **validate, don't write**:

1. **Branch first** (step 1 below), then move the spec onto the branch — even a
   human-authored spec is never worked on from `main`.
2. Read the spec. Check every `_TEMPLATE.md` section is filled — especially
   acceptance criteria (they become the step-4 tests) and the cost analysis.
3. Gaps or contradictions → ask the user; never silently invent WHAT. Small
   editorial fixes (typos, formatting) are fine; scope changes are not.
4. Append the Ship status block, tick step 2 as `(spec by user)`.
5. Write the implementation plan (step 3) — the user's spec is deliberately not
   code-detailed; the plan is where files/flow get decided.
6. **Default: stop at the plan checkpoint** — commit, push, report, and wait
   for the user to review the plan and say `/ship resume <branch>`. Run past
   the plan only if the user explicitly asked for a full run.

## Progress tracking + resume

State lives in two layers; **git artifacts are the truth, the spec block is
the note.**

During step 2, append this block to the END of the spec file and keep it current
(tick a box in the same commit that completes the step):

```markdown
## Ship status (maintained by /ship — do not edit by hand)
- [ ] 1 branch
- [ ] 2 spec
- [ ] 3 implementation plan
- [ ] 4 failing tests (fail confirmed for the spec's reason)
- [ ] 5 implement (tests green)
- [ ] 6 verify (lint + format + tests + build)
- [ ] 7 PR opened: <url>
- [ ] 8 CI green
Stopped at: <checkpoint or "—">   Resume: /ship resume <branch>
```

On `/ship resume <branch>`:

1. `git checkout <branch>`, read the spec's Ship status block for intent.
2. **Verify every ticked box against reality — artifacts outrank checkboxes:**
   branch exists (1); spec file exists (2); spec contains an
   `## Implementation plan` section (3); test files exist and fail (4) or
   pass (5); the verify gates re-run green (6); `gh pr list --head <branch>`
   (7); PR check status (8). Also re-check the **base**: confirm the branch is
   still based on the right parent and is not behind it. If a stacked parent
   merged meanwhile, restack per step 6b before continuing.
3. Resume from the first step whose artifact is missing or contradicts the
   block. A half-done step redoes cleanly.
4. Never trust "Stopped at" over what the code actually shows.
5. If the user edited the plan while reviewing (that's allowed and expected —
   the plan is theirs to redline), the edited plan wins: re-read it before
   continuing and follow it, or push back explicitly if it now conflicts
   with the spec or a guardrail.

The user never edits the status block or restructures the spec's WHAT
sections — the skill owns tracking. The implementation plan is the one
section the user MAY redline during review.

## Hard guardrails (never violate, no exceptions)

- **Never merge** a PR, never approve one, never enable auto-merge.
- **Never commit or push to `main`** — all work on a fresh branch. **The branch
  is created FIRST (step 1), before the spec file is authored.** One spec = one
  branch = one PR. A spec is never written on `main`.
- **Never break stored crops** — `CropData` JSON saved by older app versions
  must still load.
- **Never commit secrets** — env files, secret literals in config.
- **Stop and ask** before proceeding if the task touches:
  crop advice and sensor thresholds (`lib/FuzzyLogic.dart`), the stored
  crop format and Firebase paths (`lib/CropManager.dart`, `lib/CropData.dart`,
  `lib/load_savecrop.dart`), Firebase project config, app permissions, and the
  application ID or signing, or anything where the spec's "what could break"
  answer is a guess.
- If any step below fails 3 attempts in a row, stop and report state —
  don't thrash.

## Writing standard — ASD-STE100 (Simplified Technical English)

All prose this skill writes uses ASD-STE100: spec sections (step 2), the
implementation plan (step 3), commit message bodies, the PR body (step 7),
and the final report. Readers include non-native English speakers and
on-call staff reading under pressure — STE removes ambiguity.

Apply these core rules:

- **Words** — use one word for one meaning, and keep it the same
  everywhere in the document. Use simple, common words ("use" not
  "utilize", "start" not "initiate", "make sure" not "ensure"). Project
  terms (the project name, framework names, endpoint, migration) are
  permitted technical names; define a new term the first time it occurs.
- **Sentences** — one topic per sentence. Procedural sentences: max 20
  words. Descriptive sentences: max 25 words. Paragraphs: max 6 sentences.
- **Voice and tense** — active voice. Simple tenses only (present, past,
  future). Instructions use the imperative ("Run the migration", not "The
  migration should be run").
- **Instructions** — one instruction per sentence, unless the actions
  occur at the same time. Use numbered lists for steps in sequence.
- **Grammar** — keep articles ("the", "a"). No contractions. No "-ing"
  words as nouns or modifiers where a simple verb or noun works. No
  phrasal verbs when a single verb exists ("remove" not "take out").
- **Warnings and cautions** — put them BEFORE the related instruction.
  Start with the command, then give the reason ("Do not edit migration
  007. It is already on main.").

STE does NOT apply to: code, identifiers, file paths, shell commands,
quoted error output, conventional-commit subject lines, and text the user
wrote. In a human-authored spec, never rewrite the user's WHAT sections
to STE — write only the sections this skill adds (plan, Ship status) in
STE. Chat replies to the user follow the session's normal style.

## Procedure — in order, no skipped steps

### 0. Clarify first — ALWAYS, before any other step

Before touching git, the spec, or code, surface every clarification and point
of confusion up front — do not defer them or quietly assume:

- Re-read the task. List anything ambiguous, underspecified, or contradictory:
  unclear scope, "done" that isn't falsifiable, unknown files/flows, competing
  interpretations, anything where the "what could break" answer is a guess.
- Ask ALL such questions in one batch now, at the start — not spread across the
  run. Cheapest correction is before code exists.
- If the task touches an ask-first domain (see guardrails above), that stop
  happens here too.
- Only when the answers leave no material ambiguity, proceed to step 1. If the
  task is genuinely unambiguous, say so in one line and continue — but the
  check is mandatory, not the questions.

### 1. Branch FIRST — always, before the spec exists

**One spec = one branch = one PR. The spec is authored ON its own branch,
never on `main`.** This is unconditional: it holds for a full run, for
`--until spec`, and for a human-authored spec you are only validating. `main`'s
working tree must never carry an uncommitted spec.

- `git checkout main && git pull --ff-only origin main` (sync only — do not
  create or edit any file while on `main`).
- **Pick the base before branching.** List your own open PRs and the files they
  change (`gh pr list --author @me`, then `gh pr diff <n> --name-only`). If this
  change will edit a file one of them already edits, branch from **that branch**
  instead of `main`, and record the parent in the spec's Branch field.

  The rule keys on *file overlap*, not relatedness: work in the same area that
  touches different files still starts from `main`. A stacked child cannot merge
  until its parent lands; rewriting or merging the parent also requires a
  rebase or restack. Past about three deep, serialise instead. If `gh` is
  unavailable, base on `main` and disclose that overlap could not be checked.
- `git checkout -b <type>/<kebab-name>` where `<type>` ∈
  feat | fix | chore | docs | refactor. Derive `<kebab-name>` from the change
  before writing anything.
- Every subsequent step — spec, plan, tests, code — happens on this branch.

### 2. Spec

- On the branch from step 1, copy `docs/specs/_TEMPLATE.md` →
  `docs/specs/<type>-<kebab-name>.md` (or validate the user-provided spec —
  see above).
- Fill EVERY section, including the cost analysis (pick patch vs refactor
  and say why). "Done" must be falsifiable. Write in ASD-STE100 (see
  Writing standard).
- Ambiguity triggering a guardrail above → ask now, not after code.
- Commit the spec on the branch.

### 3. Implementation plan — ALWAYS, regardless of who wrote the spec

Investigate the codebase first (read the files you'll touch, find the
closest existing analog to imitate), then append an
`## Implementation plan` section to the spec, above the Ship status block:

```markdown
## Implementation plan (written by /ship — user may redline during review)
### Design (user-facing changes only; omit for pure backend)
- Placement: route path, nav/sidebar entry, page or component location
- Components: reuse <existing> / create <new> (name them)
- States: loading / empty / error / success — what each looks like
- Data: which endpoints (existing or new), request/response shape
- UI/UX checklist: run docs/UI-GUIDELINES.md against this design;
  list deliberate deviations here (unexplained ones are review findings).
  File missing (new project)? Draft it in this step per its "For new
  projects" section, then STOP at the plan checkpoint for human review
### Changes, in order
1. <file path> — create|modify — what and why, 1–2 lines each
2. …ordered by dependency (migration → route → service → hook → page)
### Flow
- How data/control moves through the pieces above, end to end
### Out of plan
- Tempting adjacent changes deliberately NOT made (stay on-spec)
```

- Every file the implementation will touch appears here — surprises during
  step 5 mean the plan was wrong: update the plan section in the same
  commit that deviates, and flag the deviation in the PR body.
- Write the plan in ASD-STE100 (see Writing standard).
- Commit + push the plan on the branch.
- This is the checkpoint where a human-authored-spec run STOPS by default.

### 4. Failing tests that encode the spec

- Tests in `/test/<subject>_test.dart` with `flutter_test`; fakes for Firebase,
  OpenWeather, and location
- Run them. **Confirm they fail for the spec's reason** — a test failing on
  a typo proves nothing. Record the failure output.
- Docs-only or config-only change with no testable runtime surface: state
  that explicitly in the PR body instead of writing a fake test.

### 5. Implement

- Code until step-4 tests pass, following the plan's order. Touch the
  minimum surface the spec allows.
- New endpoint → API test exists (step 4). New component with logic →
  component test exists. Schema change → new migration file + note the
  rollback in the spec.
- Deviating from the plan → update the plan section in the same commit.

### 6. Verify — all gates, all green

```bash
flutter analyze --no-fatal-infos --no-fatal-warnings
dart format --output=none --set-exit-if-changed test
flutter test && bash tests/council.sh
flutter build bundle
```

- Auto-fixers (format/lint fix commands) are fine; re-run checks after.
- Any red → fix before proceeding. Never weaken a test to make it pass;
  if a test seems wrong, stop and ask.

### 6b. Re-sync with the base, then re-verify

A branch that was current when created may not be current when review starts.

```bash
git fetch origin
git rebase origin/main                                # unstacked branch
git rebase origin/<parent>                            # stacked, parent PR open
git rebase --onto origin/main <last-parent-commit>    # parent squash-merged
```

- Use the third form only when the repository's merge policy squash-merged the
  parent. Squashing replaces the parent's commits with a new SHA on `main`, so a
  plain rebase replays copies of already-merged work and commonly conflicts.
  `--onto` drops those parent commits and replays only the child's commits.
- Identify `<last-parent-commit>` with `git log --oneline origin/main..HEAD`:
  parent commits are the oldest entries and the boundary is their newest commit.
  Confirm it against `git log --oneline <parent-branch>`. Too shallow retains
  parent commits; too deep drops the child's own commits.
- Restacking ends with `git push --force-with-lease`. If the child PR is already
  open, explain the rewrite and ask before force-pushing under a reviewer.
- Re-run every command in step 6 after any rebase or restack. Verification from
  the pre-rebase tree is not evidence for the tree that will be reviewed.
- For other merge policies, follow the repository's documented safe re-sync
  process. On an unexplained conflict, stop and report instead of guessing.

### 7. Commit + push + PR

- Conventional commit message; body says what + why, references the spec.
- `git push -u origin <branch>`
- `gh pr create --base main` — or `--base <parent-branch>` for a stacked branch,
  so review shows only the child's work. Name the parent PR in the body. The
  body must also include: summary, spec path, test evidence (counts), local
  verify results, plan deviations, and reviewer-attention lines. Commit
  bodies and the PR body use ASD-STE100 (see Writing standard).
- **When a squash-merged parent lands: restack, then retarget** — complete step
  6b, re-verify, then `gh pr edit <n> --base main`. Retargeting first shows the
  already-merged parent changes and a conflict banner in the child PR.
- **Immediately after `gh pr create`:** tick boxes 7 (with the PR URL) AND 8
  pre-emptively as `8 CI green (pending — see PR checks)` in the spec,
  commit, push. This is the branch's final commit and the one CI validates —
  ticking later would re-trigger CI forever (chicken-and-egg). The PR's
  check page is the authority for box 8; the spec records the claim.

### 8. Watch CI to green

- `gh run watch <run-id> --exit-status` on the PR's LATEST run (the
  status-tick commit from step 7).
- Red → read the failed step's log, fix, push, watch again (3-attempt rule
  applies). The fix commit re-ticks nothing — boxes stay as-is.
- Green → report: PR URL, one-paragraph summary, anything the human
  reviewer should look at first. Do NOT push another commit just to
  reword box 8 — "pending" + a green check page = done.

## Stopping at a checkpoint

Never leave work stranded in an uncommitted working tree:

- The branch already exists (step 1, before the spec). Commit and push the spec
  on it — a checkpoint that only exists locally isn't resumable
  by anyone else, and `main`'s working tree must stay clean.
- Update the Ship status block (`Stopped at: <checkpoint>`) in that commit.
- Report: branch name, spec path, ticked steps, and the exact resume command.

## Output

Full run: final message must contain PR URL, spec path, test count
(new/total), CI status, plan deviations if any, and open questions. Checkpoint
run: the stopping report above instead of a PR URL. The human merges and
deploys — there is no deploy pipeline; a human builds and releases the app by hand — remind them, don't do it.
