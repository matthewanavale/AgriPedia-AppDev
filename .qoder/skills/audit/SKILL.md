---
name: audit
description: Run an independent v3 Council audit of an area — brief, one Argus (code gate) per lens in audit mode, Atlas (spec gate) verify mode, an append-only record in docs/audit/, and triage into separate /convene runs. Reads project values from the adapter (aidlc.toml). Use when the user says /audit <scope>, /audit recheck <NNN>, or asks for an independent security, accessibility, UX, data-safety, ops-safety, correctness, or docs audit. Output is an audit record, never a code change.
---

<!-- Qoder port of .claude/skills/audit/SKILL.md. That file is canonical;
  keep this copy in sync with it. Qoder's skill format is identical, so the
  body is verbatim from the top heading on (tests/convene-template.sh checks it). -->

# /audit — independent Council audit

An audit gives findings, not code. The session that talks with the human
does not audit: it shares the human's context, which is the bias the audit
must avoid. This session is Sage (advisor). It only writes the brief and
triages the results. Fresh agents do the audit: Argus (code gate) finds,
and Atlas (spec gate) verifies.

v3.0 has no audit dispatch: `/audit` never starts a fix. Triage gives a
list of separate `/convene` runs. The human starts them one at a time.

## Input

```
/audit <scope> [--lens security,a11y,ux] [--standard "OWASP ASVS, CIS Docker"]
/audit recheck <NNN>
```

- `<scope>`: paths or an area name, for example `server/routes/` or "the
  login flow".
- `--lens`: the Argus lenses. Default: the lenses of the surfaces that the
  scope touches (from the adapter).
- `--standard`: named standards that the auditors use as extra rubric items.
- `recheck <NNN>`: audit the scope of `docs/audit/NNN-*.md` again. The new
  record links the one it supersedes.

## Project values come from the adapter

Read the adapter at the repository root: `aidlc.kit.toml` if it exists (the
kit's own adapter), otherwise `aidlc.toml`. This file is `<adapter>` below.
If neither exists, stop and tell the user to set it up with
`docs/MIGRATING-V2-V3.md`. Use:

- `[surfaces.*]`: which lenses apply to the scope.
- `[models] argus_critical`, `argus_advisory`, `atlas`: the model for each
  agent.
- `[cost] agent_timeout_minutes`: the time limit for each agent.

## Rules

- **Never send free text to an auditor.** Argus and Atlas get the named run
  values only. Everything they need is in the brief.
- **Never change code** in an audit run. The only file that the run writes
  is the audit record (and the brief inside it).
- **Records are append-only.** Never edit or overwrite an earlier record. A
  recheck is a new file.
- **Every finding has evidence** (`path:line`). A finding without evidence
  is dropped.
- **Never skip an agent silently.** On a crash, a timeout, or a malformed
  report, retry once with the same run values. On a second failure, stop
  and report to the human.

## Starting an agent: subagent or fresh session

1. If the tool supports subagents, start a **fresh subagent** from the
   agent's prompt file. Never use a fork of this session.
2. If the tool has no subagents, use the **fresh session fallback**: the
   human opens a new session, loads the prompt file from `.claude/agents/`
   as its instructions, and pastes the run values. The human pastes the
   report back.

## Writing standard — ASD-STE100 (Simplified Technical English)

The brief, the triage notes, and the final report use ASD-STE100. Use one
word for one meaning, and simple, common words. Procedural sentences: max
20 words. Descriptive sentences: max 25 words. Use the active voice, simple
tenses, and the imperative for instructions. Put warnings before the
related instruction. STE does not apply to code, paths, commands, agent
reports, and text the user wrote.

## Procedure

### 1. Brief

1. Ask the human only these questions: the scope, the lenses or standards,
   and the depth (quick scan or full review). Give no opinion on the code.
2. Find the next number: the highest `NNN` in `docs/audit/` plus one.
3. Create the branch `docs/audit-<NNN>-<area>`.
4. Copy `docs/audit/_TEMPLATE.md` to `docs/audit/<NNN>-<area>-<title>.md`.
   Fill the "Brief" section: scope (paths), lenses, standards, depth, and,
   for a recheck, the record that it supersedes. Commit it.

### 2. Argus (code gate), audit mode — one per lens

Start one Argus per lens, in parallel, from `.claude/agents/council-argus.md`.
Give each one these run values only:

```
MODE: audit
LENS: <lens>
RUBRIC_PATH: docs/rubrics/<lens>.md
REPORT_TEMPLATE: docs/reviews/_ARGUS-TEMPLATE.md
AUDIT_SCOPE: <paths from the brief>
AUDIT_BRIEF: docs/audit/<NNN>-<area>-<title>.md (section "Brief")
REPO_ROOT: <repository root>
ADAPTER_PATH: <adapter>
SPEC_PATH: none
DIFF_PATH: none
CI_RESULTS: none
UI_EVIDENCE_DIR: none
PREVIOUS_REPORT: none
```

Each finding has an ID, a severity, evidence, the files, and a proposed
type.

### 3. Atlas (spec gate), verify mode

Put all Argus findings in the record's "Findings" table (status
`UNVERIFIED`). Then start one Atlas from `.claude/agents/council-atlas.md`
with these run values only:

```
MODE: verify
SPEC_PATH: docs/audit/<NNN>-<area>-<title>.md
REPO_ROOT: <repository root>
ADAPTER_PATH: <adapter>
REPORT_TEMPLATE: docs/reviews/_ATLAS-TEMPLATE.md
```

Atlas marks each finding `CONFIRMED`, `FALSE_POSITIVE` (with the reason),
or `NEEDS_HUMAN`, and lists findings that change the same files. Two
independent agents must agree before a finding costs work.

### 4. Record

1. Copy the Atlas status into the "Findings" table. Keep false positives,
   with the reason. They are part of the record.
2. Paste the Argus and Atlas reports into the "Agent reports" section, as
   written.
3. The CI check fails a branch with no spec, at every class. So add a
   short Lite `docs` spec, `docs/specs/docs-audit-<NNN>-<area>.md`, from
   `docs/specs/_TEMPLATE-v3.md` (`class: Lite`, `surfaces: [docs]`). Save
   each Argus report from step 2 as
   `docs/reviews/docs-audit-<NNN>-<area>-argus-<lens>.md`, as written.
4. Commit the record, the spec, and the report files. Open a docs pull
   request. No other file goes into the pull request.

### 5. Triage

1. Show the human the `CONFIRMED` and `NEEDS_HUMAN` findings, sorted by
   severity. Name every finding: its ID, a one-line plain-words summary,
   and the record path. Never show a bare finding ID.
2. The human decides, for each one: fix now, fix later, or accept the risk.
3. Group the "fix now" findings that change the same files into one item.
4. Write the "Triage" section: a numbered list of separate `/convene` runs.
   Each item gives the type, the finding IDs, the files, and the command to
   start it, for example `/convene fix <finding summary>`.
5. The human starts each `/convene` run, one at a time. Each fix spec cites
   the finding IDs and the record, so the evidence goes into the spec.

## Output

The record path, the pull request URL, the count of findings by status and
severity, and the triage list. Never start a `/convene` run from `/audit`.
