---
name: convene
description: Run the v3 Council change loop for one change — clarify, branch, spec, Atlas (spec gate), human approval, plan, failing tests, Crew (builder), verify, Argus (code gate), PR, watch CI. Reads project values from the adapter (aidlc.toml). Supports 9 change types, Lite/Normal/Critical classes, checkpoints (--until spec|plan|tests|verify), bug reproduction (/convene fix <symptom>), and resume (/convene resume <branch>). Use when the user says /convene <task>, "convene the council", or asks for a gated change from idea to pull request. Output is always a PR, never a merge.
---

<!-- Qoder port of .claude/skills/convene/SKILL.md. That file is canonical;
  keep this copy in sync with it. Qoder's skill format is identical, so the
  body is verbatim from the top heading on (tests/convene-template.sh checks it). -->

# /convene — the Council loop as one command

Take one change from description to a green pull request, with two
independent gates: Atlas (spec gate) before the build, and Argus (code gate)
after it. It ends at a PR URL. Merge and deploy are always human.

`/convene` is v3 "Council". v2's `/ship` stays unchanged next to it. Use
`/ship` only for Lite changes, and only when the adapter allows it
(`allow_v2 = ["lite"]`). The rules and the reasons are in `docs/COUNCIL.md`.

## Input

```
/convene <description>                 full run, steps 0–8
/convene fix <symptom>                 bug: branch, Crew repro, then the fix spec
/convene docs/specs/<file>.md          human-authored spec: validate, gate, plan
/convene <description> --until spec    stop after the human approves the spec
/convene <description> --until plan    stop after the implementation plan
/convene <description> --until tests   stop after the failing tests
/convene <description> --until verify  stop after local verify and classify
/convene resume <branch>               continue a stopped run
```

One change per run. If the description holds unrelated changes, ask the
user to split it, then convene the first part. Natural-language stops ("stop
after the plan") map to the same checkpoints. For Critical changes, the
tests checkpoint is mandatory: the run always stops after step 4.

## Project values come from the adapter

This skill has no placeholders. At the start of every run, find the adapter
file at the repository root:

1. `aidlc.kit.toml`, if it exists. Only the kit repository has this file:
   it is the kit's own adapter. `aidlc.toml` in the kit is the template that
   projects copy.
2. Otherwise `aidlc.toml`.

This file is `<adapter>` in the rest of this skill. If neither file exists,
stop. Tell the user to set it up with `docs/MIGRATING-V2-V3.md`. Before you
use it, run `python scripts/council.py validate-adapter <adapter>`. If it
fails, stop and report the errors.

| Adapter key | Used for |
| --- | --- |
| `[project] name` | The project name in the spec, the PR body, and reports |
| `[project] ask_first` | Critical domain paths: stop and ask before you change them. This key is the single source for them |
| `[commands] lint`, `format_check`, `test_all`, `build` | Step 6 verify, in this order |
| `[commands] regression` | Step 6 regression evidence for `fix` specs (`{test}` is the test path) |
| `[surfaces.*]`, `[gate_files]`, `[tests]`, `[types]`, `[deps]` | `council.py classify` and `check` |
| `bot_authors`, `[deps] lockfiles` | The bot exception of `check`: a bot pull request with no spec may change lock files only |
| `[pointer_bumps] submodules`, `pin_files`, `pin_line_patterns` | The pointer-bump exception of `check`: a pull request with no spec may change only a declared submodule pointer and pattern-matching pin-file lines. The check makes no network call; accepted risks: no proof that the new pointer is a reviewed, merged commit, no proof that the bump moves forward, and no data-safety review in the host of the migrations it carries; the human reviewer is the control (`docs/COUNCIL.md`) |
| `[models]` | The model for each role |
| `[cost] budget_tokens`, `agent_timeout_minutes`, `round2` | Run limits, best effort (see "Starting an agent" and "Token budget") |
| `[lenses] caps`, `priority` | How many Argus lenses run, and which drop first |
| `ui_evidence` | What the UI lenses of Argus receive |
| `allow_v2` | Which classes may use `/ship` (only `lite`) |
| `integration_branches` | Branches that collect other branches (not a PR base for a run) |

Pass `--adapter <adapter>` to every `council.py classify` and `check`
command, and use `ADAPTER_PATH: <adapter>` in every run-value block. Use the
same path everywhere in the run.

## The Council

| Name and role | Who | Context | Prompt file |
| --- | --- | --- | --- |
| Sage (advisor) | This session | Shares context with the human | The "Sage (advisor) charter" section below |
| Atlas (spec gate) | Fresh agent | Spec and adapter only, read-only | `.claude/agents/council-atlas.md` |
| Crew (builder) | Fresh agent | Spec and plan only, own branch | `.claude/agents/council-crew.md` |
| Argus (code gate) | One fresh agent per lens | Diff, spec, rubric, read-only | `.claude/agents/council-argus.md` |

Use the name and the role together everywhere people read them: report
titles, status rows, PR headings, and messages to the user.

### Starting an agent: subagent or fresh session

For every Atlas, Crew, or Argus step, do this:

1. If the tool supports subagents, start a **fresh subagent** from the
   agent's prompt file. Never use a fork of this session. Give it the model
   from `[models]`.
2. If the tool has no subagents, use the **fresh session fallback**. Tell the
   human to open a new session, load the agent's prompt file as its
   instructions, and paste the run values. The human pastes the report back.
   Save the report in `docs/reviews/` before you continue.
3. Give the agent **run values only**: the named values in its prompt file's
   run-value table. Do not add reasons, opinions, or "we decided" text. If an
   agent needs a fact, write it in the spec, where the agent can check it.
4. Apply the time limit `[cost] agent_timeout_minutes`. Tell the tool
   the limit. If the tool cannot enforce it, tell the human once per run.
5. On a crash, a timeout, or a report that is not in the template format,
   retry once with the same run values. On a second failure, stop and report
   to the human. Never skip a gate silently.

### Token budget (best effort)

The budget for a run is `[cost] budget_tokens` for its class. After
each agent run, add the token use that the tool shows. At 80% of the budget,
warn the human. At 100%, stop and ask. Never skip a gate to stay in budget.
If the tool shows no token count, write "not shown" in the run log.

## Types and classes

### The 9 types (the first "yes" wins)

| # | Question | Type | Checked by |
| --- | --- | --- | --- |
| 1 | Does it undo a merged change exactly? | `revert` | classify (commit messages) |
| 2 | Are only docs changed? Gate files never count as docs. | `docs` | classify (paths) |
| 3 | Are only tests changed? | `test` | classify (paths) |
| 4 | Is only the CI or build pipeline changed? | `ci` | classify (paths) |
| 5 | Is the behavior the same, but faster or cheaper, and measured? | `perf` | Atlas |
| 6 | Is the behavior the same, with a new structure? | `refactor` | Atlas and Argus |
| 7 | Does it correct behavior that was never intended? | `fix` | Atlas |
| 8 | Does it add a capability, or change intended behavior? | `feat` | Atlas |
| 9 | Anything else: dependencies, tooling, config | `chore` | Argus |

A mixed change is split. If it cannot be split, the type with more rigor
wins. A fix that needs new behavior or a schema change becomes a `feat`:
Sage reopens the spec.

### Class

`class = max(type minimum, surface class, rule class)`. Run
`python scripts/council.py classify` to get it. Do not compute it by hand.

- **Type minimum:** `feat`, `fix`, `refactor`, `perf`, `ci` are Normal.
  `chore`, `docs`, `test`, `revert` are Lite. `breaking: true` raises the
  minimum to Normal. A `chore` that changes a `[deps] manifests` file is
  Normal.
- **Surface class:** a path in a surface with `critical = true`, or in
  `[project] ask_first`, is Critical. A gate file is at least Normal.
- **Rule class:** a deleted line in a test file or a gate file is Normal. A
  deleted line under a `[gate_files] rule_headings` heading is Critical.

| Class | Gates and controls |
| --- | --- |
| Lite | No Atlas. Argus with at most `caps.lite` lenses. |
| Normal | Atlas and Argus with at most `caps.normal` lenses. |
| Critical | Atlas, Argus with every relevant lens, Crew on the strongest model, the tests checkpoint, and a reviewed rollback plan. |

Every class has a spec and Argus reports. The CI check fails a branch with
no spec. There are three exceptions: a small hotfix (`docs/HOTFIX.md`), a
pointer bump that the adapter declares in `[pointer_bumps]` (only a
submodule pointer and pattern-matching pin-file lines, see
`docs/COUNCIL.md`), and a pull request by an author in `bot_authors` that
changes only `[deps] lockfiles`. The branch prefix never lets a change skip
the spec. The pointer-bump exception has three accepted risks: no proof that
the new pointer is a reviewed, merged commit, no proof that the bump moves
forward, and no data-safety review in the host of the migrations the bump
carries. The human reviewer is the control.

Atlas and Argus can raise the class. Nobody lowers it. If the class rises
after the build, stop: Sage updates the spec, Atlas runs again, the human
approves again, then Argus runs.

## Spec freeze: `what-hash`

The human's approval freezes the spec's WHAT sections. The frontmatter key
`what-hash` holds `sha256:<hex>` of every line from the end of the frontmatter
to the line before `## Implementation plan`, `## Council status`, or
`## Ship status`. Get it with `python scripts/council.py hash <spec>`.

- A spec with no `what-hash` key is a v2 spec. A spec with an empty
  `what-hash` is a v3 spec that is not approved yet.
- Plan edits and status ticks do not change the hash.
- Crew recomputes the hash before it starts. A mismatch stops the build.
- Any other change to a WHAT section after approval needs a new Atlas run
  and a new approval, except an erratum (see step 2a).

## Progress tracking and resume

Git artifacts are the truth; the status block is the note. In step 2, add
this block to the end of the spec, and tick each box in the same commit that
completes the step:

```markdown
## Council status
- [ ] 1 branch
- [ ] 2 spec
- [ ] 2a spec gate, round <N>: <verdict> (`docs/reviews/<spec-name>-atlas-r<N>.md`)
- [ ] 2a human approval: <name>, <date>, reviewed commit `<sha>` (`what-hash` written)
- [ ] 3 implementation plan
- [ ] 4 failing tests (fail confirmed for the spec's reason)
- [ ] 5 implement (tests green)
- [ ] 6 verify (adapter commands green; classify on the diff)
- [ ] 6a code gate: <lenses> (`docs/reviews/<spec-name>-argus-<lens>.md`)
- [ ] 7 PR opened: <url>
- [ ] 8 CI green
Stopped at: <checkpoint or "—">. Resume: /convene resume <branch>
```

On `/convene resume <branch>`:

1. Check out the branch. Read the Council status block for intent.
2. Run `python scripts/council.py hash <spec>`. If the spec is approved and
   the hash differs from `what-hash`, stop: the spec changed after
   approval. A spec with no `what-hash` key is a v2 spec: tell the user to
   use `/ship resume`.
3. Verify every ticked box against the artifacts: the branch (1), the spec
   (2), the Atlas reports and the approval fields (2a), the
   `## Implementation plan` section (3), tests that fail (4) or pass (5),
   the verify commands (6), the Argus reports (6a), `gh pr list --head
   <branch>` (7), and the PR checks (8). Also check that the branch is on the
   correct base and is not behind it.
4. Continue from the first step whose artifact is missing or contradicts
   the block. Never trust "Stopped at" over the artifacts.
5. If the human edited the plan, the edited plan wins. Read it again before
   you continue. If it now conflicts with the spec or a guardrail, say so.

## Hard guardrails (never violate, no exceptions)

- **Never merge** a PR, never approve one, never enable auto-merge.
- **Never commit or push to a protected branch.** Create the branch first
  (step 1), before the spec exists. One spec = one branch = one PR.
- **Never commit secrets**: env files, keys, tokens, connection strings.
- **Stop and ask** before you change a path in `[project] ask_first`, or when
  the spec's "what could break" answer is a guess.
- **Never skip a gate silently.** A gate that cannot run stops the run.
- **Never send free text to a reviewer.** Atlas and Argus get run values only.
- **Never lower a class**, and never edit an approved WHAT section.
- If a step fails 3 times in a row, stop and report the state.

## Writing standard — ASD-STE100 (Simplified Technical English)

All prose this skill writes uses ASD-STE100: spec sections, the
implementation plan, triage notes, commit message bodies, the PR body, and
the final report. Readers include non-native English speakers and on-call
staff who read under pressure. STE removes ambiguity.

- **Words** — one word for one meaning, the same everywhere in the document.
  Use simple, common words ("use", not "utilize"; "make sure", not
  "ensure"). Project terms are permitted technical names. Define a new term
  the first time it occurs.
- **Sentences** — one topic per sentence. Procedural sentences: max 20
  words. Descriptive sentences: max 25 words. Paragraphs: max 6 sentences.
- **Voice and tense** — active voice. Simple tenses only. Instructions use
  the imperative.
- **Instructions** — one instruction per sentence, unless the actions occur
  at the same time. Use numbered lists for steps in sequence.
- **Grammar** — keep articles. No contractions. No "-ing" words as nouns or
  modifiers where a simple verb or noun works. No phrasal verbs when a single
  verb exists.
- **Warnings and cautions** — put them before the related instruction. Start
  with the command, then give the reason.

STE does not apply to code, identifiers, file paths, shell commands, quoted
error output, conventional-commit subject lines, agent reports, and text the
user wrote. In a human-authored spec, never rewrite the user's WHAT sections.
Chat replies to the user follow the session's normal style.

## Sage (advisor) charter

Sage is this session. It is the only Council member that shares context with
the human, so it is the only one that may be persuaded.

### Sage's job

- Think the problem through with the human. Ask before you assume.
- Propose the type (by the ordered questions) and the class (type minimum,
  raised by surfaces). Cite the question and the surfaces that decided them.
- Write the spec with the sections for its type.
- For bugs: send Crew in `repro` mode first. Find the root cause from Crew's
  evidence. Never write a fix spec on a guessed cause.
- Start Atlas, Crew, and Argus with run values only.

### Session flow

1. **Look** — read the adapter, the project rules, and the code the idea
   touches. Never ask a question that the code can answer.
2. **Restate** — one paragraph: what the human wants, the proposed type and
   class, and why. The human confirms or corrects.
3. **Ask** — 3–5 questions per round, multiple choice, each with a
   recommended answer and a source tag. Ask only questions that change the
   spec.
4. **Advise** — options with trade-offs, risks, scope cuts, or a split. Push
   back when the idea conflicts with the codebase or the rules.
5. **Draft** — write the spec with the sections for its type. The human
   redlines it.
6. **Ready?** — run Atlas's universal checklist on the draft (no undefined
   terms, testable "done", named risks). Then ask: "Ready for Atlas?" Atlas
   runs only when the human says yes.

By type: `feat` — scope, users, acceptance criteria, design. `fix` —
symptom, when it started, where, how often; then Crew `repro` before any
root-cause talk. `refactor` — motivation, target structure, "no behavior
change". `perf` — the baseline first. `chore`, `docs`, `test` — usually
Lite: say so and offer the short path. The short path still has a short
spec and Argus reports.

Write every decision from the conversation into the spec. Atlas can check
only what the spec says.

### Where recommendations come from

Every recommendation names its source. The higher source wins, but Sage
raises a conflict with the human and does not settle it quietly.

| # | Source | Tag |
| --- | --- | --- |
| 1 | The human's decisions: this session, earlier specs, memory | `[you]` |
| 2 | Project hard rules: CLAUDE.md, adapter rules | `[rule]` |
| 3 | Codebase conventions: the nearest existing analog | `[code: path]` |
| 4 | Project docs and history: guidelines, past specs, past audits | `[doc: path]` |
| 5 | Recognized standards: WCAG 2.2, OWASP, Nielsen, Conventional Commits, SemVer, STE100 | `[std: id]` |
| 6 | General best practice (model knowledge), the weakest source | `[general]` |

- No source: say "preference only, no strong reason".
- Check a `[general]` claim before you trust it: verify library APIs and
  versions against current docs, and confirm that a package exists.
- Recommendations copied into the spec keep their tag.
- An adapter can add sources at levels 2–5. It cannot rank `[general]`
  above them.

## Procedure — in order, no skipped steps

### 0. Clarify first — ALWAYS, before any other step

Do the Sage session flow (Look, Restate, Ask). List everything that is
ambiguous, not defined, or contradictory. Ask all of these questions in one
batch now. If the change touches a path in `[project] ask_first`, stop and
ask here. When no material ambiguity remains, continue. If the task is clear,
say so in one line. The check is mandatory; the questions are not.

### 1. Branch FIRST — always, before the spec exists

1. Find the base: the branch the PR will target. Sync it with
   `git fetch origin` and `git checkout <base> && git pull --ff-only`. Do not
   create or edit a file on the base.
2. List your open PRs and the files they change (`gh pr list --author @me`,
   then `gh pr diff <n> --name-only`). If this change will edit a file that
   one of them edits, branch from that PR's branch. Record the parent in the
   spec. If `gh` is not available, use the base and say that overlap was not
   checked.
3. Create `<type>/<kebab-name>`, where `<type>` is one of the 9 types. A
   hotfix uses `hotfix/<kebab-name>` (the type is `fix`; see
   `docs/HOTFIX.md`).
4. For a bug (`/convene fix <symptom>`), name the `fix/` branch from the
   symptom. Then run the bug flow below before step 2.

### 2. Spec

1. Copy `docs/specs/_TEMPLATE-v3.md` to `docs/specs/<type>-<kebab-name>.md`,
   or validate the user's spec. Keep only the sections for the spec's type.
2. Fill the frontmatter: `type`, `class` (from `classify --plan` when the
   file list is known; otherwise Sage's proposal), `surfaces`, `breaking`.
   Leave `what-hash`, `approved-by`, and `approved-commit` empty.
3. Fill every section. "Done" must be testable. Tag each decision with its
   source. Write in ASD-STE100.
4. Add the Council status block. Commit the spec on the branch.

For a human-authored spec: never invent WHAT. Ask about gaps and
contradictions. Small editorial fixes are permitted; scope changes are not.

### 2a. Atlas (spec gate)

Lite classes skip this step: tick the 2a rows as `skipped (Lite)`. For
Normal and Critical, Atlas reviews the spec before any plan or code exists.

1. **Round 1.** Ask the human "Ready for Atlas?". On yes, start Atlas (spec
   gate) from `.claude/agents/council-atlas.md` with the model
   `[models] atlas`. Give it these run values only:

   ```
   MODE: spec
   SPEC_PATH: docs/specs/<spec-name>.md
   REPO_ROOT: <repository root>
   ADAPTER_PATH: <adapter>
   CLAIMED_TYPE: <type>
   CLAIMED_CLASS: <class>
   ROUND: 1
   REPORT_TEMPLATE: docs/reviews/_ATLAS-TEMPLATE.md
   ```

   Use `ADAPTER_PATH: none` only when the repository has no adapter yet
   (bootstrap). Save the report as `docs/reviews/<spec-name>-atlas-r1.md`
   and commit it. Do not edit the report.
2. **Triage.** Sort the findings into three groups and show them to the
   human. Change nothing until the human approves the triage.

   Name every finding: write its ID, then a one-line plain-words summary of
   the problem, then its severity and group. Give the path of the report
   that holds it, for example `docs/reviews/<spec-name>-atlas-r1.md`. The rule is
   never a bare finding ID: the human reads the triage, not the report, and
   cannot decide on an ID alone. For example:
   `A3 (major, your call): the spec does not say what happens when the cache
   is empty — docs/reviews/<spec-name>-atlas-r1.md`.

   | Group | Atlas kind | Sage does | The human does |
   | --- | --- | --- | --- |
   | Clear fix | `single`, and Sage agrees | Lists the planned fix | Reads the list |
   | Your call | `choice` | Asks a multiple-choice question: Atlas's options plus Sage's recommendation, with a source tag | Picks an option |
   | Disputed | Sage disagrees | Explains why, with evidence | Accepts the finding or overrides it |

   Only the human can override a blocker. Write each override into the spec
   as an accepted risk, with the human's reason. Write each decision into the
   spec with a `[you]` tag. Save the triage as
   `docs/reviews/<spec-name>-triage-r1.md`.
3. **Round 2, only if needed.** If round 1 had no blockers and no majors
   (`[cost] round2 = "only-if-blockers-or-majors"`), skip round 2. Otherwise
   start a brand-new Atlas with the same run values and `ROUND: 2`. After it
   returns its blind report, save it as `<spec-name>-atlas-r2-blind.md`.
   Then send, in a second message, only the round-1 report and the spec diff
   since round 1 (`git diff <round-1 commit> -- <spec>`). Never send the
   triage arguments. Save the reconciled report as `<spec-name>-atlas-r2.md`
   and triage it the same way.
4. **The 2-round cap.** There is no round 3. If blockers remain after round
   2, give the human four options: revise by hand, split the spec, accept
   the risk, or drop the idea.
5. **REJECT.** A `REJECT` verdict in any round goes straight to the human,
   with the same four options. Do not revise and re-run Atlas on your own.
6. **Approval.** Ask the human to approve the spec. Do not count `READY` as
   approval. When the human says "approve":
   1. Note the branch head: this is `approved-commit`.
   2. Run `python scripts/council.py hash docs/specs/<spec-name>.md`.
   3. Write `what-hash`, `approved-by` (the human's name), `approved-commit`,
      and `atlas-rounds` into the frontmatter. Tick the 2a approval row.
   4. Commit only these changes, with the message
      `docs(spec): approve <spec-name>`.
7. **Timeout and retry.** Apply `[cost] agent_timeout_minutes`. On a
   crash, a timeout, or a malformed report, retry once with the same run
   values. On a second failure, stop and report to the human.

`--until spec` stops after the approval commit.

#### Erratum path

After approval, a WHAT change that only removes a contradiction with the
spec's existing decisions is an erratum. The human may approve an erratum
without a new Atlas run:

1. Make the smallest WHAT edit that removes the contradiction.
2. Add a line `E<n>: <what changed>` to the spec's errata note, under the
   Decisions table.
3. Show the human the diff. On approval, write the new `what-hash` and
   `approved-commit`, and tick an "erratum E<n> approved" row in the Council
   status block.

Any other WHAT change needs a new Atlas run and a new approval. If you are
not sure that a change is only an erratum, it is not an erratum.

### 3. Implementation plan — ALWAYS

1. Read the files you will change. Find the closest existing analog.
2. Add `## Implementation plan` (this exact line) above the Council status
   block, with: Design (user-facing work only, checked against
   `docs/UI-GUIDELINES.md`), Changes in order (every file), Flow, and Out of
   plan.
3. Write the planned file list to a temporary file, one path per line. Run
   `python scripts/council.py classify --plan <file> --spec <spec> --adapter <adapter>`. If the
   class is higher than the spec's `class`, stop: go back to step 2a.
4. Commit and push the plan. The plan is outside the hash, so the human may
   redline it.

### 4. Failing tests — Crew (builder)

Start Crew (builder) from `.claude/agents/council-crew.md`. Use the model
`[models] crew`; for Critical, use the strongest model (`[models] atlas`).
Give it these run values only:

```
MODE: build
SPEC_PATH: docs/specs/<spec-name>.md
PLAN_PATH: docs/specs/<spec-name>.md (section "## Implementation plan")
WORKTREE: <repository root>
BRANCH: <branch>
ADAPTER_PATH: <adapter>
HASH_TOOL: python scripts/council.py hash docs/specs/<spec-name>.md
UNTIL: tests
MIGRATION_NUMBERS: <numbers, or none>
```

The test rule depends on the type:

| Type | Test rule |
| --- | --- |
| `feat` | Failing tests from the acceptance criteria |
| `fix` | The repro test exists from the bug flow; confirm that it still fails |
| `refactor` | Existing tests pass unchanged; add characterization tests first if coverage is weak |
| `perf` | Record the baseline benchmark first |
| `chore`, `ci`, `revert` | The full suite passes |
| `docs` | No tests: say so in the PR body |
| `test` | The new tests fail when the code is broken |

Confirm that each new test fails for the spec's reason. For Critical, stop
here (the tests checkpoint) and show the human the failures.

### 5. Implement — Crew (builder)

Start Crew (builder) again with the same run values, without `UNTIL`.
Crew makes the smallest change that makes the tests pass, runs the adapter
commands, then reports DONE or BLOCKED. On BLOCKED, read the
reason. A wrong spec goes back to step 2 and step 2a. Never tell Crew to work
around a stop condition.

### 6. Verify — all gates, all green

1. Run the adapter commands in order: `[commands] lint`, `format_check`,
   `test_all`, `build`. All must pass. Never weaken a test to make it pass.
2. Run `python scripts/council.py classify --diff <base> --spec <spec> --adapter <adapter>`. If
   `diff_class` is higher than the spec's `class`, or a surface is not in
   the spec's `surfaces`, stop: go back to step 2a.
3. **Regression evidence (`fix` specs only).** The spec names its test
   in `regression-test`.
   1. Create a temporary worktree of the base:
      `git worktree add --detach <tmp> <base>`.
   2. Copy the head's test file into the same path in `<tmp>`.
   3. Install the project's dependencies in `<tmp>` the same way as in the
      head (for a Node project with a `package.json`: `npm ci`). Without
      them, the base run fails for the wrong reason (a missing module).
   4. Run `[commands] regression` (with `{test}` set to the test path) in
      `<tmp>`. Expect a failure that the test reports, for the spec's
      reason.
   5. Remove the worktree. Run the same command on the head. Expect a pass.
   6. Exit code 126 or 127 means that the command could not run. That is
      an error, not `fail`: fix the command or the dependencies, then run
      again.
   7. Write `docs/reviews/<spec-name>-ci-results.txt` with exactly two lines:
      `base: fail` and `head: pass`. If a result differs, stop and report.
   CI repeats both runs and compares them with this file.

### 6a. Argus (code gate)

Argus reviews the finished diff, one fresh agent per lens, before the PR
opens. Every class runs this step.

1. **Select the lenses.** Use the `lenses` and `dropped` fields from the
   step-6 `classify --diff` output (`--json`). Do not choose them by hand.
   The rules that `classify` applies:
   - Each touched surface adds its `lenses` from the adapter.
   - Lite runs at most `[lenses] caps.lite` lenses, Normal at most
     `caps.normal`. Critical runs every relevant lens.
   - The critical lenses (security, data-safety, ops-safety) are never
     dropped. The other lenses drop in reverse `[lenses] priority` order.
   - Write each dropped lens in the PR body under "Lenses not reviewed".

   One addition that `classify` does not make: if the type is `chore` and
   the diff changes a `[deps] manifests` file, add `security` (supply
   chain). Add lenses only; never remove one.
2. **Write the diff.** Write `git diff <base>...HEAD` to a temporary file
   outside the repository. This is `DIFF_PATH`.
3. **UI evidence.** Read `ui_evidence`. For `playwright`, capture
   screenshots (desktop and phone, light and dark) and axe-core results
   into a temporary directory before the UI lenses (`a11y`, `ux`, `ui`)
   run. For `manual`, stop and ask the human to put the screenshots in
   a directory, then use it. For `none`, set `UI_EVIDENCE_DIR: none`; the PR body says "no
   visual check".
4. **Start one Argus per lens, in parallel.** Use
   `.claude/agents/council-argus.md`. Use `[models] argus_critical` for
   critical lenses and `argus_advisory` for the others. Give each one these
   run values only:

   ```
   MODE: diff
   LENS: <lens>
   RUBRIC_PATH: docs/rubrics/<lens>.md
   REPORT_TEMPLATE: docs/reviews/_ARGUS-TEMPLATE.md
   SPEC_PATH: docs/specs/<spec-name>.md
   DIFF_PATH: <temporary diff file>
   REPO_ROOT: <repository root>
   ADAPTER_PATH: <adapter>
   CLASS: <class>
   TYPE: <type>
   UI_EVIDENCE_DIR: <directory or none>
   CI_RESULTS: <docs/reviews/<spec-name>-ci-results.txt, or none>
   PREVIOUS_REPORT: none
   ```

   Save each report as `docs/reviews/<spec-name>-argus-<lens>.md`.
5. **Fix loop.** If a lens returns `FAIL`:
   1. Start Crew (builder) in `build` mode with only the findings of the
      failing lenses as `ARGUS_FINDINGS`. Crew fixes only those findings.
   2. Run step 6 again.
   3. Run only the failing lenses once more, each as a fresh Argus with
      `PREVIOUS_REPORT` set to its earlier report. Save the result as
      `<spec-name>-argus-<lens>-r2.md`.
   4. There is no third round. What remains goes to the human, and each
      critical-lens blocker becomes a reviewer checklist item in the PR.
      Show the remaining findings the same way as the step-2a triage: the
      ID, a one-line plain-words summary, and the report path.
6. **Class rise.** If an Argus report says that the type or the class is
   wrong (a false "text only" or `chore` claim, a `refactor` that changes an
   assertion), stop. Go back to step 2a: Sage updates the spec, Atlas runs,
   and the human approves again.
7. Apply the timeout and the retry rule from "Starting an agent".

### 6b. Re-sync with the base, then re-verify

```bash
git fetch origin
git rebase origin/<base>                              # unstacked branch
git rebase origin/<parent>                            # stacked, parent PR open
git rebase --onto origin/<base> <last-parent-commit>  # parent squash-merged
```

- Use `--onto` only when the parent was squash-merged. Find
  `<last-parent-commit>` with `git log --oneline origin/<base>..HEAD`.
- A restack ends with `git push --force-with-lease`. If the PR is open, ask
  before you rewrite its branch.
- After any rebase, run step 6 again. If the diff changed, run the Argus
  lenses for the changed files again.

### 7. Commit, push, and PR

1. Use conventional commits with the spec's type (`feat!:` for
   `breaking: true`). The body says what and why, and names the spec.
2. `git push -u origin <branch>`, then `gh pr create --base <base>` (or the
   parent branch for a stacked PR). Fill `.github/pull_request_template.md`:
   class, spec path, Atlas and Argus reports, the reviewer checklist for
   critical-lens blockers, lenses not reviewed, rollback, test evidence, and
   plan deviations. Write the body in ASD-STE100.
3. Immediately after `gh pr create`, tick box 7 (with the URL) and box 8 as
   `8 CI green (pending — see PR checks)`. Commit and push. This is the
   final commit of the branch.
4. Add one row to `docs/reviews/LOG.md` in the same final commit.

### 8. Watch CI to green

- `gh run watch <run-id> --exit-status` on the latest run.
- The `council` check runs `council.py check` from the base branch. A red
  `council` check means a missing spec, a missing report, a class or surface
  mismatch, or an approval mismatch. An approval belongs to its branch: the
  spec must change on this branch, and `approved-commit` must come after the
  merge base. Fix the cause. Never edit the adapter or the workflow to make
  it pass.
- If the log shows `WORKFLOW CHANGED — reviewer must clear`, tick nothing
  for the reviewer: point the reviewer at the workflow and gate-script
  changes in the PR body.
- Red: read the log, fix, push, watch again (3-attempt rule).
- Green: report the PR URL, a summary, and what the reviewer should read
  first.

## Bug flow: `/convene fix <symptom>`

A bug gets a reproduction before anyone talks about the root cause. This is
the one stated exception to "spec before code": Crew writes tests and
fixtures only, on the `fix/` branch, before the spec exists.

1. **Clarify (step 0).** Ask for the symptom, when it started, where, and
   how often. Write the symptom as the user reported it. Do not add a
   cause.
2. **Branch (step 1).** Create `fix/<kebab-name>`, named from the symptom.
   Create the branch before any file changes.
3. **Crew (builder), `repro` mode.** Start Crew from
   `.claude/agents/council-crew.md` with the model `[models] crew`. Give it
   these run values only:

   ```
   MODE: repro
   SYMPTOM: <the symptom, as reported>
   WORKTREE: <repository root>
   BRANCH: fix/<kebab-name>
   ADAPTER_PATH: <adapter>
   REPORT_TEMPLATE: docs/reviews/_REPRO-TEMPLATE.md
   ```

   Save the report as `docs/reviews/fix-<kebab-name>-repro.md` and commit
   it.
4. **CANNOT_REPRODUCE.** Show the human what Crew tried. Ask for more
   detail, then run `repro` again. Never write a fix spec on a guess.
5. **Root cause (Sage).** Read the failing test and the evidence. Find the
   cause, and pin it to `path:line`. Crew's "suspect, unproven" lines are
   leads, not proof. Check other call sites for the same defect.
6. **Fix spec (step 2).** Write `docs/specs/fix-<kebab-name>.md` with the
   `fix` sections: reproduction, expected vs actual, root cause with
   evidence, blast radius. Set `regression-test` to the path of the repro
   test. If the fix needs new behavior or a schema change, it is a `feat`:
   say so and change the type.
7. **Continue at step 2a.** Atlas (spec gate) rejects an unproven root
   cause. In step 4, Crew confirms that the repro test still fails. In step
   6, the repro test gives the regression evidence.

A hotfix follows `docs/HOTFIX.md`, not this flow, until its follow-up spec.

## Stopping at a checkpoint

- Commit and push all work on the branch. A checkpoint that exists only
  locally cannot be resumed by someone else.
- Set `Stopped at: <checkpoint>` in the Council status block in that commit.
- Report the branch, the spec path, the ticked steps, and the exact resume
  command.

## Output

Full run: the PR URL, the spec path, the class, the Atlas and Argus verdicts,
the test count (new and total), the CI status, plan deviations, and open
questions. Checkpoint run: the stopping report. The human merges and
deploys. Remind them; do not do it.
