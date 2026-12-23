# Branch protection setup (GitHub ruleset) — do this BEFORE the first agent PR

The workflow's safety comes from these gates, not from trusting the agent.
GitHub → repo → Settings → Rules → Rulesets → New branch ruleset:

## Ruleset config

- **Target:** default branch (`main`), ruleset **Active**.
- **Restrict deletions** — on.
- **Block force pushes** — on.
- **Require a pull request before merging** — on.
  - Required approvals: **1** (human review of every shipping line).
  - Agent/app reviews must NOT satisfy this — only human approvals count.
    This includes the Council agents: Atlas (spec gate) and Argus (code
    gate) reports are evidence for the reviewer, never approvals.
  - **Require review from Code Owners** — on (API:
    `require_code_owner_review: true`). `.github/CODEOWNERS` names an owner
    for `.github/workflows/**`, `scripts/council.py`, the adapters,
    `RULESET.md`, and `.github/CODEOWNERS` itself. GitHub runs a workflow
    file from the pull request, so a pull request that edits a workflow can
    change the check that judges it; code-owner review is the control.
- **Require status checks to pass** — on.
  - Add the CI `test` job as required (semgrep/gitleaks stay non-blocking
    until their baseline is triaged).
  - Projects that use v3 Council (`/convene`): also add the CI `council`
    job as required. It runs `scripts/council.py check` from the base
    branch with `aidlc.toml`.
  - Require branches to be up to date before merging: recommended.

Projects with an integration branch (for example `staging`) add a ruleset
for it with the same settings, including **Require review from Code
Owners**, and add that branch to `on.pull_request.branches` in
`.github/workflows/ci.yml`, so the `council` job runs on its pull requests.

## Solo-maintainer note

GitHub won't let a PR author approve their own PR. A solo maintainer adds
themselves to the ruleset **bypass list** (Repository admin role) and merges
via bypass — the point of the required-approval rule is gating the AGENT,
which has no bypass. Remove the bypass when a second human joins.

Code-owner review has the same limit: the code owner is the pull request
author, who cannot approve. In a solo setup, the only control on a
workflow edit is the reviewer reading the changed-file list. The CI line
`WORKFLOW CHANGED — reviewer must clear` points at it, but the same pull
request can remove that line (`docs/COUNCIL.md`).

## What this guarantees

- Agent output can only ever be a PR — direct pushes to `main` are blocked
  at the server regardless of what the agent does locally.
- Red CI cannot merge, no matter who authored the change.
- Every shipping line passes a human eye (or an explicit human bypass).

## Also recommended

- A pre-commit secret-scan hook locally (backstop, not the gate — gitleaks
  in CI is the gate).
- Keep deploy credentials (SSH keys, cloud creds) OFF the machines where
  agents run, or the "human holds deploy" rule is fiction.
