# Test Strategy — Sudoku Core (Phase 0)

Owner: QA & Test Engineer · 2026-12-11

## Özet (TR)
- İki bağımsız uygulama var: Dart motor (ürün) ve Python oracle (referans). Altın vektörler, ikisinin bit düzeyinde aynı çıktıyı verdiğini kanıtlar.
- Tek çözüm kontrolü için ayrıca, farklı algoritmayla yazılmış bağımsız bir çözücü kullanılır.
- Ölçek testi en az 100.000 üretim denemesi içerir. Tüm seed'ler türetilebilir; hatalı vakalar `failing_seeds.json` dosyasında saklanır.
- CI her push'ta format, analiz, test ve benchmark çalıştırır; her gece ölçek doğrulaması yapar. Hiçbir başarısızlık yok sayılmaz.

## 1. Test pyramid

| Layer | Where | Runs | What it proves |
|---|---|---|---|
| Unit (Dart) | `packages/sudoku_core/test/engine_test.dart` | every push | geometry, RNG vectors, solver (unique/none/multiple/17-clue/malformed), grader, technique fixtures, IDs, JSON |
| Validator & budgets (Dart) | `test/validator_test.dart` | every push | all 7 validation statuses, conflict cells, unsolvable-without-duplicates, node budget, generator time limit |
| Property (Dart) | `test/generator_test.dart` | every push | 12 seeds × 6 levels: unique, solution matches, symmetric, no-guess, classify == level, bounds, determinism, distinct IDs, perf budget, failure metrics |
| Regression / parity (Dart) | golden vectors in `test/fixtures.g.dart` | every push | 18 puzzles + PRNG vectors + 7 hint traces bit-identical to the oracle |
| Hint audit (Dart) | `test/hint_test.dart` | every push | every hint valid vs solution, current candidates and independent refutation; trace parity; each technique explained; reveal path (AI Escargot) |
| Integrity (Dart) | `test/integrity_test.dart` | every push | strict vs lenient parsing; Puzzle constructor integrity (counts, ranges, invalid/incomplete solutions, contradicting givens, metadata, versions); `Puzzle.fromJson` tampering (version policy, metadata, IDs, corrupted grids, given removal caught by re-grade); session restore (counters, durations, status consistency, settings, notes, corrupted and unchained undo/redo history); time-budget overrun bound and direct cancellation |
| Session (Dart) | `test/game_session_test.dart` | every push | all gameplay rules; counter semantics D-08 (wrong entry→undo, hint→undo, undo→redo exact snapshot, save→reopen); 25-seed fuzz (300 random actions each) with undo-all/redo-all/persistence invariants |
| Independent validation (Python) | `qa_reference/qa_validate.py` | every push | 30 puzzles/level vs independent set-based solver |
| Scale validation (Python) | `qa_reference/qa_scale.py` | nightly 5 %; full on demand | ≥ 100,000 attempts; calibration statistics; ID collisions; hint audit; control group |
| Budget overrun (Python) | `qa_reference/qa_budget.py` | every push | 1,680 limited generations; max overrun must be < 50 ms |
| Benchmark smoke (Dart) | `tool/generate_packs.dart --bench 5 --max-p95-ms 5000` | every push | no failed/timed-out generation; p95 budget; peak RSS |

## 2. Independence
- **Oracle:** `qa_reference/sudoku_ref.py` is a separate implementation of the same specification. It is used for parity, not as proof of correctness.
- **Independent solver:** `independent_count` in `qa_validate.py` is set-based, scans cells in reverse, tries digits in descending order and has no shared code. It is the uniqueness oracle.
- **Independent refutation of eliminations:** an elimination (cell, d) is accepted only if the board with d placed has **no** solution. This check uses only exact search and none of the technique code.

## 3. Reproducibility
- Scale seeds: `derive_seed(0x5EED0000 + level_index, k)`; control group: `derive_seed(0xC0117201, k)`; hint-audit randomness: `random.Random(seed)`.
- Every failure is written to `qa_reference/reports/failing_seeds.json` as `{level, k, seed, errors}` and uploaded as a CI artifact.
- Fixture search is bounded by a seed count (9,000), not by wall-clock time, so the fixtures are the same on every machine.

## 4. Reproducible CI
- Dart SDK pinned to **3.14.2** (shipped with Flutter 3.50.2). The job aborts if `dart --version` differs. Python is pinned to 3.12; runners to `ubuntu-24.04`.
- Every run is a clean checkout. `pubspec.lock` must be committed: CI fails with an explicit error when it is missing, and always resolves with `--enforce-lockfile`. After the run, `git diff --exit-code` proves the run changed no tracked file.
- Artifacts are kept on every run, including failed ones (`if: always()`): Dart test JSON, bench output, the oracle validation report, scale reports and `failing_seeds.json`.
- Permanent regression cases: `qa_reference/reports/regression_cases.json` (REG-001), each linked to automated tests.

## 5. Failure policy
- CI has no `continue-on-error`; shell steps use `set -euo pipefail`; the bench exits 1 when generation fails, times out or breaches its budget.
- A golden-vector mismatch is a parity defect: fix the divergence, or bump `engineVersion` deliberately and regenerate the vectors (`golden.py → fixtures.py → emit_dart_fixtures.py`).
- A failing seed becomes a permanent regression test before the fix is merged.

## 6. Coverage of Phase 0 gate requirements

| Requirement | Evidence |
|---|---|
| ≥ 100,000 generated attempts | `reports/scale_report.json` → `total_attempts` |
| Unique-solution verification | engine `countSolutions` + independent solver on every puzzle |
| Independent solver comparison | independent uniqueness + engine solution == generator solution |
| Deterministic seed reproduction | 2 % regenerated in scale run; Dart determinism tests; golden vectors |
| Puzzle ID collision testing | scale run: same ID with different givens → failure; duplicate puzzles counted |
| Difficulty classification | every puzzle re-classified; distribution report |
| Invalid board rejection / edge cases | `validator_test.dart`; `validate_givens` in oracle |
| Generation timeout protection | Cooperative budget inside solver and grader; Dart tests (`Duration.zero`, overrun bound, direct cancellation); oracle overrun measurement (`qa_budget.py`) |
| Memory & performance | scale run RSS + timings; Dart bench p50/p95/max + peak RSS |
| Hint validity / per-technique | hint audit in scale run (simulated play with injected errors) + `hint_test.dart` |
| Session audit | `game_session_test.dart` incl. fuzz and D-08 counter tests |
