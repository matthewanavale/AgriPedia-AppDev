# Hotfix procedure (v3 Council)

Use this procedure only when production is down or degraded and a revert
cannot restore service. A hotfix has fewer gates than a normal change, never
zero. The full rules are in `docs/COUNCIL.md`.

## 1. Revert first

1. Find the change that caused the incident.
2. Revert it with `git revert <sha>` on a `revert/<name>` branch, and open a
   normal pull request. A revert is the smallest change that is known to
   work. It is not a hotfix. It still needs a short `revert` spec
   (`docs/specs/revert-<name>.md`, usually Lite) and an Argus report: the
   CI check fails a branch with no spec.
3. If the revert restores service, stop here. Fix the bug later with
   `/convene fix <symptom>`.

Continue only if a revert cannot restore service, for example when the
defect was always there or a revert would lose data.

## 2. Is it small enough?

A hotfix is a `fix` on a `hotfix/<kebab-name>` branch. `hotfix/` is a
branch prefix, not a type. It must be small:

- At most **3 files** and **50 changed lines**, outside test files. Files
  under `docs/reviews/` are not counted.
- **No binary file.** The size limit cannot count a binary change, so a
  binary file needs the normal flow.
- **No schema change**, and no path in the adapter's `data` surface.

If the change is bigger, it is not a hotfix. Revert, and use the normal
`/convene` flow.

## 3. Which gates stay

| Gate | In a hotfix |
| --- | --- |
| Atlas (spec gate) | Skipped now. Runs within 24 hours on the follow-up spec |
| Tests checkpoint | Skipped |
| Regression test | **Required**: it fails before the fix and passes after it. Without a spec, CI does not check it: the reviewer does (a PR template item), and the follow-up spec names it in `regression-test` |
| Argus (code gate) | **Kept** at every class, for the lenses of the touched surfaces. The `security` lens always runs |
| Crew (builder) on the strongest model | **Kept** when the change touches a critical surface |
| CI and the `council` check | **Kept** |
| Human approval of the merge | **Kept**. No exceptions |

## 4. Build and open the pull request

1. Create the branch from the production branch:
   `git checkout -b hotfix/<kebab-name> origin/main`.
2. Write the regression test first. Confirm that it fails.
3. Make the smallest fix. Confirm that the regression test passes. Run the
   adapter's `[commands]`.
4. Run `python scripts/council.py classify --diff origin/main`. Run Argus
   (code gate) for the lenses that it lists, plus `security`. Save each
   report as `docs/reviews/hotfix-<kebab-name>-argus-<lens>.md`.
5. Open the pull request against the production branch. Put a line that
   starts with `Incident:` in the PR body, with the incident ID or a short
   description.

## 5. What the CI check needs

`council.py check` handles a `hotfix/*` branch in one of two ways:

- **No spec** (`docs/specs/fix-<kebab-name>.md` does not exist): the check
  passes only if all of these are true:
  - the PR body has a line that starts with `Incident:`;
  - the diff is within the size limit in section 2;
  - no binary file is changed outside test files;
  - no path is in the `data` surface;
  - at least one `docs/reviews/hotfix-<kebab-name>-argus-*.md` exists, at
    every class.
- **With a spec**: the normal rules apply, except that only Argus reports
  are required, not Atlas reports.

Put the `Incident:` line in the PR body before you open the PR. The
template `ci.yml` uses the default pull-request triggers, which do not
include `edited`. If you add the line later, re-run the `council` job. (The
kit's own `kit.yml` also runs on `edited`.)

## 6. Within 24 hours

1. Write the follow-up spec after the fact: `docs/specs/fix-<kebab-name>.md`
   from `docs/specs/_TEMPLATE-v3.md`, with the root cause and evidence.
2. Run Atlas (spec gate) on it, and get the human's approval.
3. Write the incident note: what happened, the impact, the timeline, and the
   follow-up actions.
4. Back-merge the production branch into the integration branch the same
   day, so that the fix is not lost at the next release.
