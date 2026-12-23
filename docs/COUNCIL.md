# Council (v3) — rules and reasons

This file holds the v3 "Council" rules and the reasons for them. The
procedure is the `/convene` skill (`.claude/skills/convene/SKILL.md`). The
full design is `docs/council/ROADMAP.md` in the
`aidlc-ship` kit repository. The rules
are here, not in `CLAUDE.md`, so that reviewer agents do not read the
reasons as context.

## v2 and v3 side by side

| Command | Version | Use it for |
| --- | --- | --- |
| `/ship` | v2 | Lite changes, when the adapter allows it (`allow_v2 = ["lite"]`) |
| `/convene` | v3 Council | Every class. Required for Normal and Critical |
| `/audit` | v3 Council | Independent audits that give findings, not a PR |

v2 does not change. The CI check (`scripts/council.py check`) reads the diff,
not the command that made it. Every change needs a spec, except a small
hotfix, a declared pointer bump, and a bot lock-file change (see "What it
checks" below). A v3 change needs
Argus reports at every class, and Atlas reports for Normal and Critical,
whichever command made it.

## Roles

| Name and role | Job | Context |
| --- | --- | --- |
| Sage (advisor) | Talks the change through with the human, writes the spec and the plan, triages findings | The main session |
| Atlas (spec gate) | Checks that the spec fits the codebase, has clear goals, and names its risks | Fresh agent, spec only, read-only |
| Crew (builder) | Reproduces bugs and builds the approved spec. Stops when the spec is wrong | Spec and plan only, own branch |
| Argus (code gate) | Reviews the finished diff through one lens per agent | Fresh agent per lens, read-only |

**The human** approves the spec, decides triage, clears critical-lens
findings, and merges. Agent reviews never count as approvals (`RULESET.md`).

The agent prompts have one source: `.claude/agents/council-*.md`. Codex and
Qoder use the same files through the fresh session fallback.

## Independence rules

- Each agent has a fixed prompt file in the repo. `/convene` fills only the
  named run values. Sage never adds free text to a reviewer's prompt.
- Reviewers are fresh agents, never forks, with read-only tools.
- Every finding cites `path:line` or a quoted spec phrase. A finding without
  evidence is dropped.
- Reviewers never edit. Atlas states what closes a finding; Sage revises;
  the human decides.
- Reports are append-only in `docs/reviews/`.

**Known limit (accepted).** Independence is partial. Agents still read
`CLAUDE.md`, and the spec is in Sage's words. `CLAUDE.md` holds rules, not
reasons, and the spec is checkable text. So this limit is documented, not
solved.

## Types and classes

The 9 types, in question order: `revert`, `docs`, `test`, `ci`, `perf`,
`refactor`, `fix`, `feat`, `chore`. The first "yes" wins. The behavior-
preserving questions come first, so a cache is `perf`, not `feat`.

`class = max(type minimum, surface class, rule class)`:

- `feat`, `fix`, `refactor`, `perf`, `ci` are at least Normal. `chore`,
  `docs`, `test`, `revert` are at least Lite. `breaking: true` and a
  dependency manifest change raise the minimum to Normal.
- A critical surface or an `ask_first` path makes the change Critical.
- A gate file is at least Normal. A deleted line under a rule heading in a
  gate file is Critical. A deleted line in a test file is Normal.

**Reason:** the type minimum sets rigor by intent; surfaces set it by risk.
Gate files define the gates, so a Lite path must never weaken them.

`council.py classify` reads paths only. It cannot tell `fix` from `feat`,
or check a "text only" claim. Atlas and Argus check those claims.

## Spec freeze

The human's approval freezes the WHAT sections: everything above
`## Implementation plan`, `## Council status`, or `## Ship status`. The
frontmatter stores `what-hash`, `approved-by`, and `approved-commit`.

- `approved-commit` is the branch head that the human reviewed, just before
  the commit that writes the approval fields.
- Plan edits and status ticks do not change the hash, so the human can
  still redline the plan.
- Crew stops when the hash does not match.
- **Reason:** Crew must build what the human approved, and the reviewer can
  check that the approved text is the merged text.

## Gates

### Atlas (spec gate) and triage

- Lite skips Atlas. Normal and Critical run it before the plan.
- Verdicts: `READY`, `REVISE`, `REJECT`. `READY` is not an approval.
- Sage sorts the findings into clear fix, your call, and disputed. The
  human decides. Only the human can override a blocker; the override goes
  into the spec as an accepted risk.
- Round 2 runs only when blockers or majors remain. It is a new Atlas: a
  blind pass first, then the round-1 report and the spec diff. It never
  sees Sage's triage arguments.
- Two rounds at most. Then the human chooses: revise by hand, split the
  spec, accept the risk, or drop the idea. A `REJECT` goes straight to the
  human with the same options.

### Errata after approval

A WHAT change after approval needs a new Atlas run and a new approval, with
one exception. A change that only removes a contradiction with the spec's
existing decisions is an **erratum**. The human may approve it without
Atlas. It is recorded as `E<n>` in the spec, with a new `what-hash` and
`approved-commit`.

**Reason:** an erratum makes the spec agree with what the human already
decided, so Atlas has nothing new to check. Any new decision is not an
erratum.

### Argus (code gate)

- One fresh Argus per lens, in parallel, on the finished diff. Argus runs
  at every class, Lite included, so it checks every `chore`, `revert`, and
  "text only" claim.
- Lens caps: Lite at most 2, Normal at most 4, Critical every relevant lens.
  Critical lenses (security, data-safety, ops-safety) are never dropped.
  Dropped lenses go into the PR body as "not reviewed".
- On `FAIL`, Crew fixes only the findings. The failing lenses run once more.
  What remains goes to the human. There is no third round.
- In v3 the human reviewer is the gate. Each blocker in a critical lens is a
  checklist item in the PR. Other lenses are advisory.

### Agent failure

One retry with the same run values. A second failure stops the run. A gate
is never skipped silently.

## The CI check

`scripts/council.py check` runs in CI on pull requests to the branches in
`on.pull_request.branches` of the workflow. It never runs on `push`: the
pull request is the gate. The template `ci.yml` lists `main` only. A project
with a staging flow adds its integration branch (for example `staging`)
there, or pull requests into that branch get no `council` run.

- **Base copy.** CI runs `council.py` and the adapter from the PR's base
  branch, so a PR cannot loosen the check by editing them. When the base has
  no `council.py` or no adapter, CI runs the head copy and prints
  `BOOTSTRAP: head council.py used — reviewer must clear`. Each repository
  does this once, before its first merge of `council.py`.
- **What it checks:**
  - Every change has a spec. A branch with no spec fails, with three
    exceptions: a small hotfix with an `Incident:` line and Argus reports
    (`docs/HOTFIX.md`), the pointer-bump exception below, and the bot
    exception below. The branch prefix never lets a change skip the spec: a
    `chore/`, `docs/`, or `revert/` branch can carry code.
  - Argus reports exist at every class. Atlas reports exist for Normal and
    Critical.
  - The spec's class and surfaces cover the diff, and the path-decidable
    type is right. For `revert`, commits that change only `docs/specs/**`
    and `docs/reviews/**` do not count.
  - For Normal and Critical, the approval fields match the hash.
    **An approval belongs to its branch:** the spec file must change on the
    branch, and `approved-commit` must come after the merge base. A new
    branch cannot reuse a merged spec and its old approval.
- **Pointer-bump exception.** A pull request with no spec passes rule 3
  if its diff is only a declared submodule pointer and, in declared pin
  files, only lines that match declared patterns. The adapter declares it
  in `[pointer_bumps]`:
  - `submodules`: exact repository-relative gitlink paths (not globs). An
    empty list, or no table, turns the exception off.
  - `pin_files`: exact paths of files that track the pin, for example a
    pinned migration count in a host test.
  - `pin_line_patterns`: Python regular expressions. Every added and every
    deleted line in a changed pin file must fully match one of them.

  `validate-adapter` rejects any other key in the table.

  All of these must be true: (a) `submodules` is not empty; (b) every
  changed path is a declared submodule or pin file; (c) at least one
  declared submodule changes; (d) each changed submodule path is a gitlink
  at the merge base and at `HEAD`; (e) every added and deleted pin-file
  line fully matches a pattern (a binary pin file fails). If a condition
  fails, rule 3 fails as before and the message names the first condition
  that failed. On a pass, the check prints `PASS rule 3: no spec; pointer
  bump of <paths> with pin lines only`. Paths in rule 3 messages are
  printed with control characters escaped. Every other CI job still runs.

  The check reads only the diff of the project repository. It makes no
  network call and reads no submodule content. The diff decides, not the
  branch name or the author. A pull request that has a spec is checked by
  the normal rules, and a `hotfix/` branch follows the hotfix rules. The
  check reads the adapter from the base branch, so a pull request cannot
  widen `[pointer_bumps]` for itself. `validate-adapter` rejects a
  submodule or pin file that is a gate file.

  Keep the patterns narrow: a loose pattern such as `.*` makes the pin
  file a free pass.

  **Kit sync order.** Before you merge a kit sync, run
  `python scripts/council.py validate-adapter <adapter>` with the NEW
  `council.py`. An unknown `[pointer_bumps]` key makes every later pull
  request fail the council check, and recovery needs an admin bypass.
  Rule 2 runs with the `council.py` and adapter of `main`. So promote the
  kit sync and the filled `[pointer_bumps]` table to `main` before the
  first no-spec bump reaches a release pull request. Otherwise the
  council check of that release is red and the reviewer clears it.

  **Accepted risks.** (1) The check does not prove that the new pointer is
  a reviewed, merged commit of the submodule repository. (2) It does not
  prove that the bump moves forward. The human reviewer is the control for
  both. By default, `/sync-compass` bumps to the submodule's `main` tip
  and lists the carried pull requests and migrations in the PR body. But
  `/sync-compass <sha>` accepts any existing commit, and a bot or
  hand-made bump does not use the skill. (3) A migration that a bump
  carries gets no data-safety review in the host repository. It was
  reviewed, as far as that repository's process goes, where it was
  written.

  Watchtower example:

  ```toml
  [pointer_bumps]
  submodules = ["modules/compass"]
  pin_files = ["server/src/db/compassMigrate.test.js"]
  pin_line_patterns = ['const PINNED_COMPASS_MIGRATION_COUNT = \d+;', '\s*"\d{3}_[a-z0-9_]+\.sql",?']
  ```
- **Bot exception.** A pull request with no spec passes if its author is in
  the adapter's `bot_authors` list and every changed path matches
  `[deps] lockfiles`. CI passes the author login; the branch name is never
  trusted. A bot change to a manifest, or to anything else, needs a spec.
- **Integration branches.** A pull request from a branch in
  `integration_branches` (from the same repository, not a fork) checks the
  specs in its range together. Only specs whose WHAT text changed in the
  range are checked. Each one needs its own reports and approval. The
  highest spec class must cover the range's class, and each critical
  surface and the `gate-files` surface that the range touches must be
  listed by at least one spec. A range with no such spec passes only when
  it is Lite. A valid pointer bump in the range is removed from the path
  list before the range is classified. The range is tested as one diff
  from the merge base to `HEAD`, on conditions (c), (d), and (e) of the
  pointer-bump exception for the declared submodule and pin-file paths
  (other paths may also change). So a range that is only a bump passes as
  Lite. If the bump is not valid, nothing is removed.
- **Accepted risk:** `check` does not read report verdicts and does not
  verify who approved. The human reviewer covers both.

### Who guards the gate

The base copy stops a pull request from loosening `council.py` or the
adapter. It does not stop a pull request that edits the workflow file:
GitHub runs the workflow file from the pull request itself on
`pull_request` events. Such a pull request can change the `council-check`
step and still get a green `council` check.

- **Code owners.** `.github/CODEOWNERS` names an owner for
  `.github/workflows/**`, `scripts/council.py`, the adapters, `RULESET.md`,
  and `.github/CODEOWNERS`. With **Require review from Code Owners** on
  (`RULESET.md`), the owner must approve a change to those files. This is
  the control in a team setup.
- **The reviewer.** The PR template has an item for a pull request that
  changes a workflow or the gate script. The reviewer reads every change to
  those files in the changed-file list.
- **The `WORKFLOW CHANGED` line.** CI prints `WORKFLOW CHANGED — reviewer
  must clear` in the log and job summary when the diff touches those
  files. This is a convenience, not a control: the same pull request can
  edit the step that prints it.
- **Accepted risk, solo setup.** In a solo setup the code owner is the pull
  request author, who cannot approve. Only the reviewer's reading of the
  changed-file list remains.
- `pull_request_target` is not used: it runs with secrets on code from
  forks.

## Guard rule

An adapter can add rigor. It cannot remove Atlas or Argus from Normal or
Critical changes: `allow_v2` may contain only `lite`. It cannot change
an agent prompt's rules, and it cannot rank `[general]` above project
sources. `python scripts/council.py validate-adapter aidlc.toml` checks the
schema.

## Cost

v3 uses more tokens than v2. It must show that the cost buys fewer defects.

- Token budget per run: Lite 200k, Normal 800k, Critical 1.5M. Warn at 80%,
  stop and ask at 100%. Never skip a gate to stay in budget. Best effort:
  each run reports the token use that the tool shows.
- Agent time limit: 15 minutes, one retry. Best effort: where the tool
  cannot enforce the limit, `/convene` tells the human.
- Every run adds a row to `docs/reviews/LOG.md`. After 20
  runs, a gate that rarely finds confirmed issues for a class is cut back,
  by a reviewed PR to the adapter.

## Tool portability

Checked on 2026-11-02 by Crew (builder) while building the v3 spec, from
the repository and from model knowledge (`[general]`). The two cells for
Claude Code come from this repository: the agent files load from
`.claude/agents/`. No other cell was checked against current tool docs.
Recheck each "Unverified" cell before you trust it, and update this table
with the date.

| Capability | Claude Code | Codex | Qoder |
| --- | --- | --- | --- |
| Repo-level agent definitions | Yes: `.claude/agents/*.md` | No: custom prompts are linked per machine (`AGENTS.md`) | Unverified |
| Tool limits per agent (`tools:`) | Yes | Unverified | Unverified |
| Model per agent (`model:`) | Yes | Unverified | Unverified |
| Fresh subagent (not a fork) | Yes | Unverified | Unverified |
| What `/convene` and `/audit` do | Start a fresh subagent | Fresh session fallback | Fresh session fallback |

**Fresh session fallback.** The human opens a new session in the tool,
loads the agent's prompt file from `.claude/agents/` as its instructions,
and pastes the run values that `/convene` prints. The human pastes the
report back, and `/convene` saves it in `docs/reviews/`. The fallback always
works, so an unverified cell never blocks a run. It costs human time.
