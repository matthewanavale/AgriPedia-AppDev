# Rubric: ops-safety (Argus lens `ops-safety`)

**Lens type:** critical. Each blocker is a checklist item that the human
reviewer clears before approving. A lens cap never drops this lens.
**Source:** the project's CI, deploy, and gate rules `[rule]`.

| ID | Item | Check |
| --- | --- | --- |
| O1 | Required checks | No required CI check is removed, skipped, made non-blocking, or given a condition that skips it in a copied project. |
| O2 | Gate files | A change to a gate file (rules, skills, agent prompts, rubrics, adapter, `council.py`, CI, PR template) does not make a rule weaker. A deleted rule line is Critical. |
| O3 | CI triggers | Triggers do not include untrusted events that get secrets (`pull_request_target`, `workflow_run`). |
| O4 | Untrusted input in CI | PR text, branch names, and issue text reach scripts only through `env:`. |
| O5 | Pinned actions and tools | Actions and tools use a fixed major version or a commit SHA, and that version exists. |
| O6 | Secrets and permissions | Jobs ask for the least `permissions:`. No secret goes into a log or an artifact. |
| O7 | Deploy safety | Deploy steps have a rollback path and a health check. A deploy job cannot run from a feature branch. |
| O8 | Failure behavior | A failed step fails the job. No `\|\| true`, `continue-on-error`, or `set +e` hides a real failure. |
| O9 | Portability | Scripts run on every platform that the project supports (for example Linux CI and Windows developers): line endings, paths, and shell features. |
| O10 | Fallback paths | A fallback path (for example the `BOOTSTRAP` line printed when the base branch has no `council.py` yet) applies only when its condition is true, and it is visible in the log. |
