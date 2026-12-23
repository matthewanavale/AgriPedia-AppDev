# Rubric: ux (Argus lens `ux`)

**Lens type:** advisory. Report the true severity; the human decides.
**Standard:** Nielsen's 10 usability heuristics `[std: Nielsen 10]`. The
mapping to the project checklist is in `docs/UI-GUIDELINES.md`.

**UI evidence:** the same rule as `docs/rubrics/a11y.md`. With
`ui_evidence = "none"`, review the code only and say so.

| ID | Heuristic | Check |
| --- | --- | --- |
| N1 | Visibility of system status | Loading, saving, and background work show their state. The user knows if an action worked. |
| N2 | Match between system and the real world | Labels use the user's words, not internal names or codes. |
| N3 | User control and freedom | The user can cancel a long operation, undo, or go back. Dialogs have a clear exit. |
| N4 | Consistency and standards | The same action has the same name, place, and look everywhere. Platform conventions apply. |
| N5 | Error prevention | Constraints, defaults, and confirmations stop errors before they occur. Destructive actions ask for confirmation. |
| N6 | Recognition rather than recall | Context stays visible. The user does not have to remember data from a different screen. |
| N7 | Flexibility and efficiency of use | Frequent users have shortcuts, bulk actions, or saved filters where the task needs them. |
| N8 | Aesthetic and minimalist design | Each screen shows what the task needs, and nothing that competes with it. |
| N9 | Help users recognize, diagnose, and recover from errors | Error messages say what failed and what to do next, in plain words. |
| N10 | Help and documentation | Unclear controls have inline hints. Help is near the task. |
| U1 | All four states | Loading, empty, error, and success states exist and are deliberate. |
