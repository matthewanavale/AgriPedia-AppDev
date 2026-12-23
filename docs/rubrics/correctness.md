# Rubric: correctness (Argus lens `correctness`)

**Lens type:** advisory. It is first in the priority order after the
critical lenses. Report the true severity; the human decides.
**Source:** the frozen spec and the project rules `[rule]`.

| ID | Item | Check |
| --- | --- | --- |
| K1 | Acceptance criteria | The diff meets each acceptance criterion in the spec, and a test checks it. |
| K2 | Tests can fail | Each new test fails when the code that it checks is broken. No test asserts a constant, the return value of its own mock, or nothing. |
| K3 | No weakened tests | No existing assertion is deleted, made weaker, or skipped. A `refactor` changes no assertion. |
| K4 | Edge cases | Empty input, maximum size, Unicode, time zones, concurrency, and retries behave as the spec says. |
| K5 | Error paths | Every external call (network, file, process, database) handles failure. No error is hidden. |
| K6 | Boundaries | Callers of changed functions still get what they expect. A changed contract (API shape, CLI flag, file format) is updated at every call site. |
| K7 | Imports and names | Every imported module, function, and file exists. No name is invented. |
| K8 | Scope | The diff changes only what the spec and the plan name. Other changes are findings. |
| K9 | Type claim | The spec's type matches the diff: no behavior change in a `refactor`, no new logic in a "text only" change or a `chore`. A false claim raises the class. |
| K10 | Regression evidence | `fix` only: `CI_RESULTS` has `base: fail` and `head: pass`. |
