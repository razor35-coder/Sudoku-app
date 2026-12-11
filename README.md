# Sudoku — Premium Classic Sudoku for Android & iOS

Flutter · Dart · local-first · Free + optional Premium + ads.

## Status — Phase 0 (Foundation): awaiting Dart CI execution (not FINAL ACCEPTED)
| Area | Location | State |
|---|---|---|
| Research (market, competitors, personas, monetization, technology, investment) | `docs/research/` | Done — sourced, dated, verified vs assumption |
| Architecture, difficulty model | `docs/architecture/` | Done |
| Agent organization (9 roles), roadmap, acceptance criteria, decisions | `docs/process/`, `.claude/agents/` | Done |
| Puzzle engine v3, hints, validator, game domain (pure Dart) | `packages/sudoku_core/` | Implemented + test suite; **not yet executed** (no Dart SDK here) — CI runs it |
| Independent QA oracle + scale validation | `qa_reference/` | PASS (≥ 100,000 attempts) — see `docs/process/PHASE0_ACCEPTANCE_REPORT.md` |
| CI | `.github/workflows/sudoku_core.yml` | format, analyze, test, bench smoke, oracle parity, nightly scale |
| Flutter app | `app/` | Implemented: menu, 6 levels, game screen, notes, undo/redo, hints (TR/EN), pause, autosave/continue, completion, daily + streak, statistics, settings, Premium. **Not yet compiled** (no Flutter SDK here) — `.github/workflows/app.yml` builds APK + iOS |

## Engine highlights
- Bitmask backtracking solver with MRV; uniqueness via early exit at two solutions.
- Generator: symmetric clue removal constrained by uniqueness **and** human-solvability (no guessing ever).
- Grader: 18 human techniques in 4 tiers (singles → intersections/pairs → triples/quads/X-Wing → Skyscraper, 2-String Kite, XY/XYZ-Wing, Swordfish, Jellyfish).
- Six levels: Beginner, Easy, Medium, Hard, Expert, Master — calibrated on measured distributions.
- Deterministic seeds (xoshiro128**, injective per-attempt streams), stable puzzle IDs, generation metrics + monitor, offline pack CLI.
- GameSession: selection, value/notes modes, auto-notes, auto-remove notes, undo/redo, erase, mistakes with limit, duplicate & same-number highlighting, remaining-digit counts, pause/resume timer, completion, full JSON persistence.

See `CLAUDE.md` for commands and rules.
