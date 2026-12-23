# /ship — the AgriPedia loop as one command (Codex)

Codex port of `.claude/skills/ship/SKILL.md`. Invoke in Codex CLI with
`/ship` — Codex custom prompts are explicit-invoke only (no auto-trigger).

**Task / spec path / flags:** $ARGUMENTS

Take a single feature or fix from description to a green pull request. It
ends at a PR URL — merge and deploy are always human.

## Input forms (parse from $ARGUMENTS)

```
<description>                 full run, steps 1–8
docs/specs/<file>.md          human-authored spec — validate, plan, STOP for
                              plan review by default (resume to continue)
<description> --until spec    stop after spec — review WHAT
<description> --until plan    stop after implementation plan — review HOW
<description> --until tests   stop after failing tests — review the contract
<description> --until verify  implemented + green locally, no PR yet
resume <branch>               continue a stopped run where it left off
```

One change per invocation. If $ARGUMENTS holds multiple unrelated changes,
ask the user to split, then ship the first. Natural-language stops map to
the same checkpoints. For non-trivial tasks, suggest `--until plan` if the
user didn't — spec + plan review before code is the cheapest review there is.

### Human-authored spec input

When $ARGUMENTS is a path to an existing spec, the user owns WHAT — the spec
step becomes **validate, don't write**: **branch first** (step 1) and move the
spec onto the branch; check every `docs/specs/_TEMPLATE.md` section is filled
(especially acceptance criteria and cost analysis); gaps → ask, never silently
invent WHAT; append the Ship status block, tick step 2 as `(spec by user)`;
write the implementation plan (step 3), then **stop at the plan checkpoint by
default** — commit, push, report, wait for `/ship resume <branch>`.

## Progress tracking + resume

**Git artifacts are the truth, the spec block is the note.** During step 2,
append to the END of the spec file, ticking a box in the same commit that
completes each step:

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

On `resume <branch>`: checkout, read the block for intent, then **verify
every ticked box against reality** (branch exists; spec exists; plan section
exists; tests fail/pass; gates green; `gh pr list --head <branch>`; PR
checks). Also re-check the **base**: confirm the branch is still on the right
parent and is not behind it; if a stacked parent merged, restack per 6b first.
Resume from the first step whose artifact is missing or contradicts
the block. Never trust "Stopped at" over the code. If the user redlined the
plan, the edited plan wins — re-read it, or push back if it breaks a
guardrail. The plan is the ONE spec section the user may edit mid-run.

## Hard guardrails (never violate, no exceptions)

- **Never merge** a PR, never approve one, never enable auto-merge.
- **Never commit or push to `main`** — all work on a fresh branch. The branch is
  created FIRST (step 1), before the spec is authored. One spec = one branch =
  one PR; a spec is never written on `main`.
- **Never break stored crops** — `CropData` JSON saved by older app versions
  must still load.
- **Never commit secrets.**
- **Stop and ask** if the task touches: crop advice and sensor thresholds (`lib/FuzzyLogic.dart`), the stored
  crop format and Firebase paths (`lib/CropManager.dart`, `lib/CropData.dart`,
  `lib/load_savecrop.dart`), Firebase project config, app permissions, and the
  application ID or signing, or anything
  where "what could break" is a guess.
- Any step failing 3 attempts in a row → stop and report state.

## Writing standard — ASD-STE100 (Simplified Technical English)

All prose this prompt writes (spec, implementation plan, commit bodies, PR
body, final report) uses ASD-STE100, so non-native readers and on-call staff
get one meaning only. Core rules: one word for one meaning, kept the same
everywhere; simple common words ("use" not "utilize"); project terms are
permitted technical names, defined at first use. One topic per sentence;
procedural sentences max 20 words, descriptive max 25; paragraphs max 6
sentences. Active voice, simple tenses, imperative for instructions; one
instruction per sentence; numbered lists for sequences. Keep articles; no
contractions; no "-ing" nouns/modifiers or phrasal verbs where a simple word
works. Put warnings BEFORE the related instruction, command first, then the
reason. STE does NOT apply to code, identifiers, paths, commands, quoted
errors, conventional-commit subjects, or text the user wrote — in a
human-authored spec, write only the sections this prompt adds in STE. Chat
replies follow the session's normal style.

## Procedure — in order, no skipped steps

0. **Clarify first (ALWAYS)** — before any git/spec/code, surface every
   clarification and confusion up front. Re-read the task; list anything
   ambiguous, underspecified, or contradictory (unclear scope, non-falsifiable
   "done", unknown files/flows, competing readings, any guardrail-touching or
   "what could break" guess). Ask ALL such questions in one batch now — cheapest
   correction is before code. Ask-first-domain stops happen here too. Proceed to
   step 1 only when no material ambiguity remains; if genuinely unambiguous, say
   so in one line and continue. The check is mandatory; the questions are not.
1. **Branch FIRST** — `git checkout main && git pull --ff-only origin main`
   (sync only, edit nothing on `main`). Before branching, list your open PRs and
   their files (`gh pr list --author @me`, `gh pr diff <n> --name-only`). If this
   change overlaps a file, branch from that PR's branch; otherwise use `main`.
   Record a parent in the spec. File overlap, not relatedness, controls stacking;
   a stacked child waits for its parent, and past about three deep should be
   serialised. If `gh` is unavailable, use `main` and disclose the unchecked
   overlap. Then `git checkout -b <type>/<kebab-name>`, `<type>` ∈ feat|fix|
   chore|docs|refactor. This applies to checkpoints and human-authored specs.
2. **Spec** — on the branch, copy `docs/specs/_TEMPLATE.md` →
   `docs/specs/<type>-<kebab-name>.md` (or validate the user's spec). Fill EVERY
   section incl. cost analysis. "Done" must be falsifiable. Write it in
   ASD-STE100. Commit the spec.
3. **Implementation plan (ALWAYS)** — investigate the codebase first, then
   append `## Implementation plan` to the spec above the Ship status block:
   Design (placement, reuse-vs-new components, loading/empty/error/success
   states, endpoints+shapes, docs/UI-GUIDELINES.md checklist with deliberate
   deviations listed — draft that file per its "For new projects" section if
   missing, then stop at the plan checkpoint) for user-facing work; ordered
   file-by-file changes; end-to-end flow; out-of-plan list. Write it in
   ASD-STE100. Commit + push.
   Human-authored-spec runs STOP here by default.
4. **Failing tests** — Tests in `/test/<subject>_test.dart` with `flutter_test`; fakes for Firebase,
  OpenWeather, and location. Run them; confirm they
   fail for the spec's reason. Docs/config-only with no runtime surface: say
   so in the PR body instead of a fake test.
5. **Implement** — code until step-4 tests pass, following the plan's order,
   minimum surface. Deviations update the plan section in the same commit.
6. **Verify** — `flutter analyze --no-fatal-infos --no-fatal-warnings && dart format --output=none --set-exit-if-changed test && flutter test && bash tests/council.sh && flutter build bundle`, all green. Never weaken a test to pass;
   if a test seems wrong, stop and ask.
   **6b. Re-sync with the base, then re-run every gate above** — `git fetch
   origin`; unstacked: `git rebase origin/main`; parent PR open: `git rebase
   origin/<parent>`; parent squash-merged: `git rebase --onto origin/main
   <last-parent-commit>`. Use `--onto` only for a squash-merged parent: the
   squash replaced its commit IDs, so a plain rebase replays already-merged
   work. Find the boundary via `git log --oneline origin/main..HEAD` and confirm
   it against `git log --oneline <parent-branch>`; too shallow retains parent
   commits and too deep drops child commits. A restack ends in `git push
   --force-with-lease`; ask before rewriting an already-open PR branch. For
   other merge policies use the repository's documented sync process. Stop on
   unexplained conflicts. Re-run step 6 after every rebase or restack.
7. **PR** — conventional commit; `git push -u origin <branch>`; `gh pr create
   --base main` (or `--base <parent-branch>` for a stacked child) with summary,
   spec path, test counts, verify results, plan deviations, reviewer-attention
   lines, and the parent PR when stacked. Commit bodies and the PR body use
   ASD-STE100. If a parent squash-merges, restack
   (6b), *then* `gh pr edit <n> --base main`; retargeting first pollutes the
   child diff. Immediately after creation: tick box 7 (URL)
   and box 8 as `pending — see PR checks`, commit, push (final commit; the
   check page is the authority for box 8).
8. **Watch CI** — `gh run watch <run-id> --exit-status`. Red → read the log,
   fix, push, watch again (3-attempt rule). Green → report PR URL, summary,
   what the reviewer should look at first.

## Stopping at a checkpoint

The branch already exists (step 1, before the spec); commit + push on it —
a local-only checkpoint isn't resumable and `main`'s tree must stay clean.
Update `Stopped at:` in that commit. Report branch, spec path, ticked steps,
and the exact resume command.

## Output

Full run: PR URL, spec path, test count (new/total), CI status, plan
deviations, open questions. Checkpoint run: the stopping report instead.
The human merges and deploys — there is no deploy pipeline; a human builds and releases the app by hand — remind them, don't do it.
