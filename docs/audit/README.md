# docs/audit — audit records

One file per audit: `NNN-area-title.md`, for example
`001-api-auth-review.md`. Start each record from
[`_TEMPLATE.md`](_TEMPLATE.md). The `/audit` command
(`.claude/skills/audit/SKILL.md`) writes them.

## Rules

- **Append-only.** Never edit or overwrite a past record. A record is the
  evidence of what was found on a given commit.
- **A recheck is a new file.** `/audit recheck <NNN>` writes a new record
  with the next number. Its "Supersedes" line links the record it replaces.
- **Numbers increase.** Use the highest `NNN` in this folder plus one, with
  three digits.
- **Two agents agree before work starts.** Argus (code gate) finds; Atlas
  (spec gate) marks each finding `CONFIRMED`, `FALSE_POSITIVE`, or
  `NEEDS_HUMAN`. False positives stay in the record, with the reason.
- **Fixes are separate runs.** The "Triage" section lists one `/convene` run
  for each group of findings that change the same files. The human starts
  them one at a time. Each fix spec cites the finding IDs and this record.
- **Records are docs.** A pull request that adds only a record is Lite. It
  needs no spec.

The folder listing is the index: the numbers give the order.
