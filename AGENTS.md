# AGENTS.md — AgriPedia (Codex + Qoder instructions)

Codex and Qoder read this file the way Claude Code reads `CLAUDE.md` (Qoder
picks up AGENTS.md natively — no configuration needed). The two must stay
in sync — `CLAUDE.md` is the canonical source; this mirrors its rules for
Codex and Qoder. If they ever disagree, `CLAUDE.md` wins and this file is
stale.

AgriPedia is a Flutter mobile app (Android and iOS) for amateur gardeners in
the Philippines. It shows live soil, temperature, humidity, and light readings
from a NodeMCU sensor device, gives rule-based crop advice, and has growing
guides for tomato and chili. The user links a device by scanning its QR code.
The app has no login.

## Stack
- App: Flutter 3.16.9 / Dart 3.2.6 (the version that `pubspec.lock` resolves
  with; newer Flutter versions change the lock file)
- State: `provider` (`CropDataManager` is a `ChangeNotifier`)
- Cloud data: Firebase Realtime Database, read at `<deviceID>/<date>/<time>`.
  The sensor firmware writes it and is not in this repository
- Local data: `shared_preferences`, key `crops`, a list of `CropData` JSON
- Weather: OpenWeather API, with `geolocator` and `geocoding`
- No backend and no SQL database in this repository

## Repo layout
- `/lib`        — app code, mostly flat: one file per page
  - `CropManager.dart`, `CropData.dart` — crop state, Firebase listeners, storage
  - `FuzzyLogic.dart` — sensor thresholds, status text, and crop advice
  - `models/`, `services/` — weather model and API client
  - `test.dart` — an old Firebase demo screen, not a test
- `/test`       — Flutter tests
- `/assets`, `/fonts` — images, animations, fonts (listed in `pubspec.yaml`)
- `/android`, `/ios` — platform projects
- `/scripts/council.py`, `/tests/council` — the Council gate and its tests
- `/docs` — project docs · `/docs/specs` — one spec per feature, before code

## Hard rules (never break)
- Never commit secrets or connection strings. Runtime secrets via env /
  secret stores only.
- Firebase client config (`google-services.json`, `GoogleService-Info.plist`,
  `lib/firebase_options.dart`) ships inside the app and is not a secret. Never
  commit any other key. Pass it with `--dart-define`.
- Every new service call or Firebase read gets an automated test with a fake.
- Every new UI component with logic gets a component test.
- A change to the `CropData` JSON format must still load crops that older app
  versions saved, and needs a test that proves it.
- Never push directly to `main` — feature branch + PR.
- **Base a branch on your open PR, not on `main`, when it will edit a file that
  PR already edits.** A branch cut from `feat/a` already contains `a`, so there
  is nothing to conflict with. This keys on *file overlap*, not relatedness.
  Stacking blocks the child until the parent lands; past about three deep,
  serialise the work. If the parent squash-merges, restack with
  `git rebase --onto origin/main <last-parent-commit>` before retargeting.
- No new dependency without noting why in the PR; verify it exists.

## Workflow (every change, in order)
> **CI is off for now (no budget).** `.github/workflows/ci.yml` runs only by
> hand. Where a rule or a skill says "CI must pass" or "watch CI", run the
> commands under "Commands" and this check locally, and put the results in the
> PR body: `python scripts/council.py check --base origin/main --branch <branch> --adapter aidlc.toml`.
> Do not wait for checks. The human reviewer confirms the results before merge.

0. **Clarify first** — before any spec/code, surface every clarification and
   point of confusion up front and ask them in one batch. Ambiguous scope,
   non-falsifiable "done", unknown files/flows, competing readings, or anything
   touching the ask-first list below → ask now, not after code.
1. **Branch** — select the correct base, then create the feature branch before
   writing or validating the spec.
2. **Spec** — write/confirm a short spec in `/docs/specs` (`_TEMPLATE.md`).
3. **Plan** — an implementation plan (files, flow, design) before coding.
4. **Tests first** — failing tests encoding the spec.
5. **Implement** — code until tests pass, on the feature branch.
6. **Verify** — `flutter test && bash tests/council.sh` and `flutter analyze --no-fatal-infos --no-fatal-warnings`; fix failures.
7. **PR** — re-sync and re-verify, then open a PR; CI must be green; a human
   reviews every shipping line.
8. **Deploy** — only after merge to `main`. There is no
   deploy pipeline: a human builds and releases the app by hand.

Two loops run steps 0–7 as one command, with `--until
spec|plan|tests|verify` checkpoints and `resume <branch>`. Choose by class:

- **Lite** (docs, tests, small chores): `/ship` (v2) or `/convene` (v3).
- **Normal or Critical**: `/convene` (v3 Council). It adds Atlas (spec gate)
  before the build and Argus (code gate) after it. CI requires their reports.
- **Audits**: `/audit`. It gives findings, not a PR.

Codex: custom prompts at `.codex/prompts/ship.md`, `.codex/prompts/convene.md`,
and `.codex/prompts/audit.md`. Qoder: skills at `.qoder/skills/ship/SKILL.md`,
`.qoder/skills/convene/SKILL.md`, and `.qoder/skills/audit/SKILL.md`
(committed to the repo, no per-machine setup — restart the IDE to load, then
the commands work in chat). `/convene` reads project values from
`aidlc.toml`. The Council rules and reasons are in `docs/COUNCIL.md`. Codex
has no repo-level agents, so each Council agent step uses the fresh session
fallback with the prompt files in `.claude/agents/`.

### One-time /ship, /convene, and /audit setup (per machine, Codex only)

Codex discovers custom prompts from your personal `~/.codex/prompts/` dir,
not from the repo. Symlink the repo copies once so they stay in sync:

```bash
mkdir -p ~/.codex/prompts
ln -s "$(pwd)/.codex/prompts/ship.md" ~/.codex/prompts/ship.md
ln -s "$(pwd)/.codex/prompts/convene.md" ~/.codex/prompts/convene.md
ln -s "$(pwd)/.codex/prompts/audit.md" ~/.codex/prompts/audit.md
```

## Commands
- Setup: `flutter pub get --enforce-lockfile`
- Test the app: `flutter test`
- Test the Council gate script: `bash tests/council.sh` (Python 3.11+)
- Test everything: `flutter test && bash tests/council.sh`
- Lint: `flutter analyze --no-fatal-infos --no-fatal-warnings` (only errors fail; `lib/`
  has about 150 older warnings and infos. Do not add new ones)
- Format check: `dart format --output=none --set-exit-if-changed test`
  (`lib/` is not formatted yet. Do not reformat a file inside another change)
- Build: `flutter build bundle` (compiles the Dart code and assets. It does not
  build an APK)

## Testing conventions
- Tests are in `/test`, named `<subject>_test.dart`, and use `flutter_test`.
- Coverage is close to zero. The rules bind new code; old untested code is
  known debt.
- Never call live Firebase, OpenWeather, or location services from a test. Pass
  in a fake. Use `SharedPreferences.setMockInitialValues` for storage.
- `tests/council` holds the Python tests of the gate script, not app tests.

## Notes for the agent
- Any user-facing (UI/UX) change follows the checklist in `docs/UI-GUIDELINES.md`
  when deciding the design. Changes with no UI skip it.
- Ambiguous? Ask before assuming — especially: crop advice and sensor thresholds (`lib/FuzzyLogic.dart`), the stored
  crop format and Firebase paths (`lib/CropManager.dart`, `lib/CropData.dart`,
  `lib/load_savecrop.dart`), Firebase project config, app permissions, and the
  application ID or signing
- Agent-written prose (specs, plans, commit bodies, PR bodies) follows
  ASD-STE100 Simplified Technical English — see the Writing standard
  section of the `/ship` skill. Code, commands, and user-written text are
  exempt.
- Gates that make agent mistakes non-fatal: protected `main`, required green
  CI, human review. Agent output is always a PR.
