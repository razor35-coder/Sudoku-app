# Decision Log

| # | Date | Decision | Status | Justification |
|---|---|---|---|---|
| P-01…P-08 | 2026-12-11 | Fixed product decisions from the Master Directive (global classic Sudoku; Android+iOS; minimum investment; full-featured; premium minimalist; Claude Code; Flutter/Dart local-first; Free + Premium + ads) | Locked | Directive §1 — change requires documented justification + approval |
| D-01 | 2026-12-11 | Monorepo with pure-Dart `sudoku_core` + Flutter `app` | Approved | ARCHITECTURE ADR-001 |
| D-02 | 2026-12-11 | Six levels calibrated from measured technique distributions (Hard = tier 1–2) | Approved | DIFFICULTY_MODEL §4 data |
| D-03 | 2026-12-11 | On-device generation + validated fallback packs; no backend | Approved | Zero running cost; offline |
| D-04 | 2026-12-11 | Premium as one-time non-consumable first; subscriptions not planned for v1 | Proposed → needs owner approval | Competitor complaint pattern (MONETIZATION_RESEARCH); simpler compliance |
| D-05 | 2026-12-11 | Target audience adults (not "designed for children") to avoid Families-policy ad constraints | Proposed → verify policy before store setup | MONETIZATION_RESEARCH (assumption flagged) |
| D-06 | 2026-12-11 | Python oracle kept in repo as permanent QA asset | Approved | Cross-language golden tests, independent validation |
| D-07 | 2026-12-11 | Engine v2 (superseded by D-11): every level has a technique requirement (Beginner: no hidden single; Easy: ≥ 1 hidden single; Medium: ≥ 5 hidden singles; Hard: tier 1–2; Expert/Master: tier 3). Given bands are secondary | Approved by Director, pending owner review | Gate directive forbids count-only classification; measured hidden-single gradient (1.2 % / 24.8 % / 89.8 %) |
| D-08 | 2026-12-11 | Undo/redo restore cell values, cell notes and the selected cell; mistake and hint counters are never reverted and undo/redo never increment them. Counters are records of actions, not board state | **Approved by owner (2026-12-11)** | Prevents bypassing the mistake limit; tested in `game_session_test.dart` › counter semantics |
| D-09 | 2026-12-11 | Hints never loop: if logic cannot reach a placement from the current values, the hint reveals one cell | Approved | Values-only hints would otherwise repeat the same elimination |
| D-10 | 2026-12-11 | No developer accounts, no spending; app name/IDs configurable via `config/app_identity.json` | Approved (directive) | Gate directive §8 |
| D-11 | 2026-12-11 | Engine v3: singles-only levels use three factors — required technique (hidden-single count), technique-weighted score band (Beginner < 175 ≤ Easy < 300 ≤ Medium), givens band. Attempt RNG = xoshiro128** with injective state (REG-001) | Approved by Director, owner acceptance pending | Owner instruction: not hidden singles alone; non-overlapping score bands measured on 1,500 puzzles/level |
| D-12 | 2026-12-11 | Serialized data is parsed strictly and verified on load: puzzle integrity, ID, version policy, and a re-grade that must reproduce the metadata; session restore never normalizes corrupted data | Approved (owner audit) | AUD-1/2/5 |
| D-13 | 2026-12-11 | Toolchain pinned to Dart 3.14.2 (Flutter 3.50.2); `pubspec.lock` committed and enforced in CI | Approved (owner audit) | AUD-3 |
| D-14 | 2026-12-11 | The generation time limit is a cooperative budget (solver polls every 256 nodes, grader polls per finder), not a hard deadline; the overrun is measured | Approved (owner audit) | AUD-4 |
| OPEN-01 | — | App name, brand, bundle ID / application ID | **Needs owner decision** | Required before `flutter create` and store accounts |
| OPEN-02 | — | Developer account type (personal vs organization) | **Needs owner decision** | Personal: 12×14 closed test; organization: D-U-N-S + verification |
