# Rubric: data-safety (Argus lens `data-safety`)

**Lens type:** critical. Each blocker is a checklist item that the human
reviewer clears before approving. A lens cap never drops this lens.
**Source:** the project's schema and migration rules `[rule]`.

| ID | Item | Check |
| --- | --- | --- |
| D1 | New migration only | A schema change is a new numbered migration. No migration that is already on the base branch is edited. |
| D2 | Data loss | No `DROP`, `TRUNCATE`, column removal, type narrowing, or `DELETE` without an export or backup step and a human decision in the spec. |
| D3 | Live data | A migration on a large or live table has a plan for locks, run time, and batches. |
| D4 | Rollback | The spec's rollback plan works for this migration. A down migration that deletes data says so. |
| D5 | Reverted migration | A `revert` that undoes a migration is reviewed as a data change, not as a simple revert. |
| D6 | Parameterized queries | Queries use parameters. No string concatenation with input. |
| D7 | Defaults and nulls | New columns have safe defaults for existing rows. The code reads old rows without a null error. |
| D8 | Backfill | A backfill gives the same result when it runs again, and it can restart after a failure. |
| D9 | Personal data | New personal data has a reason, an owner, and a retention rule. |
