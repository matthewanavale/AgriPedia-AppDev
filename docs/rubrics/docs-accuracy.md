# Rubric: docs-accuracy (Argus lens `docs-accuracy`)

**Lens type:** advisory. Report the true severity; the human decides.
**Source:** the repository itself `[code]`, and ASD-STE100 for agent prose
`[std: ASD-STE100]`.

| ID | Item | Check |
| --- | --- | --- |
| R1 | Commands exist | Every command, script, and subcommand in the changed docs exists, with the flags shown. |
| R2 | Paths exist | Every file and directory path in the changed docs exists, or the doc says which step creates it. |
| R3 | Links resolve | Every relative link resolves (`python scripts/council.py links <files>`). |
| R4 | Matches the code | Described behavior matches the code and the config: defaults, limits, names, and the order of steps. |
| R5 | One source | A rule that is in two files says the same thing in both (for example `CLAUDE.md` and `AGENTS.md`, or a skill and its ports). |
| R6 | No stale status | Status lines ("planned", "not active", "draft") match the real state. |
| R7 | Writing standard | Agent-written prose follows ASD-STE100: short sentences, active voice, one word for one meaning. |
| R8 | Placeholders | Template placeholders are listed where the project fills them. A file that must have no placeholders has none. |
