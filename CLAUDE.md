# CLAUDE.md — Sudoku Project Rules

You are working on a premium classic Sudoku app (Android + iOS, Flutter, local-first, Free + Premium + ads). Read `docs/process/AGENTS.md` (roles, ownership) and `docs/architecture/ARCHITECTURE.md` before any change.

## Fixed decisions (do not change without a documented justification + Director approval in docs/process/DECISIONS.md)
Global classic Sudoku · Android & iOS · minimum initial investment · full-featured · premium minimalist identity · Claude Code · Flutter/Dart local-first · Free with optional Premium and advertising.

## Hard rules
- `packages/sudoku_core` is pure Dart: never import `package:flutter` there.
- Single writer per path (ownership table in AGENTS.md). Parallel agents only on disjoint paths.
- Engine output is deterministic. Any change affecting generated puzzles (PRNG use, scan order, techniques, scores, level rules) must bump `engineVersion` in `lib/src/engine/puzzle.dart` and regenerate golden vectors with `qa_reference/golden.py` + `fixtures.py` (QA-owned).
- No ads during a puzzle, on app launch or on exit. Interstitials only at the completion → next transition, frequency-capped. Premium never initialises the ad SDK.
- No hard-coded user-facing strings in the app; use ARB.
- No placeholders, TODO stubs or fake data in delivered code. No invented metrics in docs.
- Never commit secrets, keystores, or real ad unit IDs for debug builds.

## Commands
```bash
# Engine / domain (pure Dart)
cd packages/sudoku_core
dart pub get && dart analyze && dart test
dart run tool/generate_packs.dart --bench 50 --max-p95-ms 5000   # performance + memory
dart run tool/generate_packs.dart --count 200 --out ../../app/assets/puzzles

# QA oracle (Python 3.10+)
cd qa_reference
python3 qa_validate.py 30      # independent validation -> qa_report.json
python3 qa_scale.py            # >=100k attempts, calibration, hint audit -> reports/
python3 golden.py && python3 fixtures.py && python3 emit_dart_fixtures.py   # regenerate vectors
```

CI: `.github/workflows/sudoku_core.yml` runs format, analyze, tests, bench smoke and oracle parity on every push; nightly scale validation.

## Definition of done
Analyzer clean · tests green · acceptance criteria in `docs/process/ACCEPTANCE_CRITERIA.md` met · QA sign-off · report with evidence.
