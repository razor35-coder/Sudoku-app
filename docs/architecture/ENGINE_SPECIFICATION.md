# Engine Specification — `sudoku_core` (engineVersion 3)

Owner: Sudoku Engine Engineer · Reviewed by: Software Architect, QA · 2026-12-11

## Özet (TR)
- `sudoku_core` saf bir Dart paketidir. İçinde çözücü, üretici, teknik tabanlı derecelendirme, 6 seviye, ipucu motoru, girdi doğrulayıcı ve oyun oturumu bulunur.
- Tüm çıktılar deterministiktir: aynı `(seed, seviye, engineVersion)` her platformda aynı bulmacayı verir. Python referans kodu (oracle) bunu bit düzeyinde doğrular.
- Koruma mekanizmaları: çözücüde düğüm (node) bütçesi, üreticide deneme ve süre bütçesi, bozuk kayıt dosyalarının reddi.
- Bilinen sınırlamalar §10'da listelenmiştir.

## 1. Public API (`package:sudoku_core/sudoku_core.dart`)

| Component | Key API | Notes |
|---|---|---|
| Geometry | `units`, `peers`, `rowOf/colOf/boxOf`, `popcount`, `digitsOf`, `sees` | Cells 0..80 row-major; candidate masks: bit d-1 = digit d |
| RNG | `Rng(seed, [salt])`, `Rng.forAttempt(seed, attempt)`, `nextUint32`, `nextInt(n)`, `shuffle`, `deriveSeed`, `fmix32` | xoshiro128**, explicit 32-bit math; attempt streams injective in (seed, attempt) |
| Solver | `countSolutions(grid, {limit, nodeLimit})`, `solve`, `hasUniqueSolution`, `randomSolution(rng)`, `nodes` | Bitmask + MRV; `SolverBudgetExceeded` on budget |
| Validator | `PuzzleValidator({nodeLimit}).validate(grid)` → `ValidationResult` | statuses: wrongLength, badValue, conflict (+cells), unsolvable, multiple, budgetExceeded, unique (+solution) |
| Techniques | `Technique` enum (tier, score), `SolveStep` (placement / eliminations / pattern / unit) | 18 techniques, 4 tiers |
| Grader | `grade(givens, {maxTier, solution})` → `Grade`; `nextStep(board)` | Easiest-first; with `solution`, every step is verified (`GraderInvariantError`) |
| Difficulty | `Difficulty` (6 levels), `classify(grade, givens)` | Thresholds in DIFFICULTY_MODEL.md |
| Generator | `Generator({maxAttempts, timeLimit, monitor}).generate(seed, difficulty)` | `GenerationFailure` with metrics; `GenerationMonitor` hook; cooperative budget |
| Budget | `CancellationCheck`, `OperationCancelled`, `solverCancelPollInterval`; `Solver.cancel`, `grade(cancel:)`, `nextStep(cancel:)` | see §3 |
| Puzzle | `Puzzle` (+ `id`, `displayId`, JSON), `Puzzle.integrityProblem`, `puzzleIdFor`, `parseGridStrict`, `parseGridLenient`, `formatGrid`, `isCompleteValidSolution`, `engineVersion`, `supportedEngineVersions`, `UnsupportedEngineVersion` | ID = 2×FNV-1a-32 of givens |
| Hints | `HintEngine().next(solution, values, notes)` → `Hint?`; `explainStep` | kinds: incorrectEntry, incorrectNotes, placement, elimination, reveal |
| Game | `GameSession`, `GameSettings`, `GameSnapshot`, `GameCommand`, `EntryResult` | notes, auto-notes, undo/redo, erase, mistakes, timer, hints, persistence |

## 2. Solver
- State: `rows/cols/boxes` 9-bit used-digit masks + grid copy.
- Cell choice (MRV): scan 0..80, first strictly smaller candidate count wins; stop early at count 1; dead end at 0.
- Digit order: ascending (counting/solving); shuffled by RNG (random full grids).
- `countSolutions(limit: 2)` stops at the second solution → uniqueness test.
- `nodeLimit` (per call) bounds work on hostile input; the default validator budget is 200,000 nodes.

## 3. Generator
1. Attempt `a` uses `Rng.forAttempt(seed, a)` (state words = fmix32 of seed and of attempt separately, so distinct pairs never share a stream — REG-001): random full grid → (levels with bounds) target givens drawn → 41 symmetric positions shuffled.
2. Each removal of a symmetric pair (`i`, `80−i`) is kept only if the puzzle stays **unique** and the grader still **solves** it within the level's tier cap.
3. Final grade → `classify` must equal the requested level; else next attempt.
4. Budgets: `maxAttempts` (default 400) and optional `timeLimit`. The time limit is a **cooperative budget, not a hard deadline**. It is polled between attempts and removals, inside the solver every 256 nodes, and inside the grader before every technique finder. The maximum overrun is one uninterruptible unit (one finder call or 256 solver nodes) plus building the failure; the measured oracle maximum is 3.4 ms (PERFORMANCE_REPORT §3). Expiry → `GenerationFailure` (`metrics.timedOut`). A call that finishes in time is never affected, so determinism holds.
5. Metrics per call: attempts, elapsed, solver nodes, grade calls, success, timedOut. `InMemoryGenerationMonitor.summary()` gives count/failures/timeouts/mean attempts/p50/p95/max per level.

## 4. Techniques and grader
See DIFFICULTY_MODEL.md §2 for the 18 techniques, tiers and scores. The grader always applies the first applicable finder in fixed order (singles → … → Jellyfish). Scan orders are part of the determinism contract.

## 5. Difficulty
Six levels from the measured technique profile (tier, tier-3 step count, score) plus given-count bands only for singles-only levels. Empty-cell count alone never decides a level; full rules: DIFFICULTY_MODEL.md §3.

## 5b. Puzzle integrity, parsing and versions
- **Constructor** (`ArgumentError` on violation): exactly 81 givens and 81 solution cells; givens in 0..9; the solution is a complete valid Sudoku; every given equals its solution cell; score ≥ 0; seed in 0..2³²−1; version ∈ `supportedEngineVersions`.
- **`Puzzle.fromJson`** (`FormatException` on violation; all fields required, typed):
  1. version present and an int; unsupported → `UnsupportedEngineVersion`;
  2. strict grids (`parseGridStrict`);
  3. known difficulty code and technique name;
  4. the constructor checks above;
  5. stored ID == computed ID;
  6. with `verify` (default): uniqueness (200k-node budget) and a full re-grade that must reproduce the stored difficulty, score and hardest technique, so any tampered metadata or grid is detected.
- **Version policy:** `supportedEngineVersions = {3}`. Versions 1 and 2 were never released, so no migration exists for them. Newer versions (from a newer app) are rejected explicitly, never guessed.
- **Parsing:**
  - `parseGridStrict` is used for all serialized data (puzzles, sessions, packs, tests). It takes exactly 81 characters of `1`–`9` and `.`; anything else is rejected, never normalized.
  - `parseGridLenient` is only for user-facing imports. It accepts `.`, `0` and `_` as empty, ignores whitespace and the `|`, `+`, `-` separators, and rejects any other character and any cell count other than 81.

## 6. Hint engine
Hints are computed from the **current values** (and notes, if given), never from the solving history:
1. **incorrectEntry** — lowest-index cell whose value ≠ solution (givens can never be wrong).
2. **incorrectNotes** — lowest-index empty cell whose non-empty notes exclude the solution digit.
3. **placement** — the easiest single (cell, digit, technique, unit, explanation).
4. **elimination** — the easiest elimination step (eliminated candidates, pattern), plus the first placement it leads to (`leadsTo`, `stepsToPlacement`).
5. **reveal** — when no technique leads to a placement from the current values (never for generated puzzles, possible for imported ones). This guarantees that every hint makes progress and that hints never loop.

Explanations are plain English built from structured fields (technique, unit, cells, digits) so the app can localise them with ARB keys. Every hint is checked in tests against the solution, the current candidate board and an independent refutation (placing an eliminated digit must make the puzzle unsolvable).

## 7. Game session
- **Commands:** setValue, toggleNote, erase, autoNotes, clearNotes. Each records before/after (value, notes) for **every** affected cell (a placement records the notes it auto-removes from peers) and the selection before/after.
- **Undo/redo** restore values, notes and selection exactly. A new command clears redo. History ≤ 500.
- **Counters (decision D-08, approved by the owner on 2026-12-11):** `mistakes` and `hintsUsed` are records of actions taken during the game, not part of the board state.
  - Undo and redo restore **cell values, cell notes and the selected cell** exactly.
  - Undo **never decreases** either counter. A wrong entry followed by undo leaves `mistakes` unchanged; a hint followed by undo leaves `hintsUsed` unchanged.
  - Undo and redo **never increase** either counter. Redoing a wrong entry does not count a new mistake, because only `enterValue` counts mistakes and only `requestHint` counts hints.
  - Save → reopen restores both counters and the full board. The session reopens paused.
  - Tests: `game_session_test.dart` › *counter semantics (decision D-08)* (4 tests) and the 25-seed fuzz group.
- **Mistakes:** a wrong value counts once per entry; limit (default 3) → `failed`; `countMistakes: false` or `mistakeLimit: null` relax it.
- **Timer:** accumulated time + time since resume (injectable `Clock`); paused, completed and failed states freeze it. A save always stores a playing game as **paused**, so time while the app is closed never counts.
- **Completion:** checked after every placement and redo; it stops the timer and makes the session read-only.
- **Invalid input:** digits outside 1..9 and cells outside 0..80 throw `RangeError`. Edits to givens, notes on filled cells and actions while not playing are ignored and return `ignored` or `false`.
- **Persistence:** `toJson`/`fromJson` (schema 1) covers puzzle, settings, values, notes, counters, elapsed time, status, selection, input mode, and undo/redo stacks. Restore is strict: every key is required, typed and validated, and **nothing is silently normalized**. Any violation throws `FormatException`. Rejected:
  - schema missing, < 1 or newer than supported;
  - puzzle failing `Puzzle.fromJson` (including the re-grade);
  - settings with missing keys or `mistakeLimit` < 1;
  - values not in strict format, or contradicting the givens;
  - notes that are not 81 ints in 0..511, or notes on a filled cell;
  - negative `mistakes` / `hintsUsed`, or `elapsedMs` < 0 or > 3650 days;
  - an unknown `inputMode`, or a selection outside 0..80;
  - a status inconsistent with the board and counters: `completed` on an unsolved board, `failed` below the limit, playing/paused on a solved board or at the limit;
  - history entries with wrong types, unknown kinds, cells out of range or on givens, out-of-range values or notes, or out-of-range selections;
  - an undo stack longer than 500 entries;
  - **history that does not chain**: undoing every undo entry and redoing every redo entry must match the board cell by cell.

## 8. Engine version history
| Version | Change | Status |
|---|---|---|
| 1 | Initial: levels by tier + given bands; linear `seed + attempt·G` attempt seeding | superseded (never released) |
| 2 | Tier-0 levels require hidden-single counts | superseded (never released) |
| 3 | Tier-0 levels add non-overlapping score bands (three factors); attempt RNG = xoshiro128** with injective (seed, attempt) state — fixes REG-001 | **current** |

## 9. Determinism contract
`(seed, difficulty, engineVersion)` → identical puzzle on every platform. Hints are a pure function of (solution, values, notes). Golden vectors (18 puzzles, PRNG vectors incl. an attempt stream, 7 hint play-through traces) are generated by the oracle and asserted in Dart. Any output-changing change must bump `engineVersion` and regenerate the vectors.

## 10. Performance & memory
See PERFORMANCE_REPORT.md. The engine allocates only small fixed arrays (81/27/9 entries). Generation can run in a background isolate (`Isolate.run`); a Solver is not shared between isolates.

## 11. Defects found by validation (fixed)
| ID | Defect | Found by | Fix |
|---|---|---|---|
| REG-001 | Linear `seed + attempt·G` mixing let two puzzle seeds differing by G share attempt streams → duplicate puzzle (easy k=11582/13714) | 100k scale run (`duplicate_puzzles = 1`) | xoshiro128** with injective per-attempt state; non-linear `deriveSeed`; duplicates now fail the scale verdict; Dart + Python regression tests |
| QA-1…4 | Phase-0 test-fixture/test defects (unsolvable fixtures, fuzz bookkeeping) | Independent static reviews | Fixed; see PHASE0_ACCEPTANCE_REPORT |
| AUD-1 | `Puzzle.fromJson` trusted grids and metadata | Owner source audit | Full integrity validation, version policy, re-grade tamper detection |
| AUD-2 | `parseGrid` silently ignored invalid characters | Owner source audit | Strict parser for serialized data; lenient parser restricted to imports and still rejecting unknown characters |
| AUD-4 | Time limit not enforced inside solver/grader; described as a deadline | Owner source audit | Cooperative cancellation inside solver and grader; documented as a budget; overrun measured |
| AUD-5 | Session restore accepted negative counters, inconsistent status and unchained history | Owner source audit | Strict restore (§7) with tests |

## 12. Known limitations
1. **Dart not yet executed:** see PHASE0_ACCEPTANCE_REPORT (UNVERIFIED items). Evidence so far is the oracle plus four independent static reviews. The pinned CI (`.github/workflows/sudoku_core.yml`, Dart 3.14.2) is the required execution gate. The source has not been passed through `dart format`, and `pubspec.lock` has not been generated, so CI will fail until both are committed from a machine with Dart 3.14.2.
2. **Technique set** excludes chains, coloring, ALS and uniqueness techniques. Puzzles needing them are rejected, which caps the hardest content and narrows the Expert/Master spread.
3. **Expert vs Master** separation is score/step-based and has not been validated against human solve times (closed-test task).
4. **Hint reveal** can occur for imported puzzles that need techniques outside the set. The explanation then says that no standard technique applies.
5. **Puzzle ID** hashes the givens only; equivalent puzzles (rotations, relabelings) get different IDs. Only identical givens are de-duplicated.
6. **Counters** are monotonic under undo/redo by approved decision D-08 (§7).
7. **Hidden Quad / Jellyfish** almost never appear in generated puzzles (measured); they are covered by constructed-board tests.
8. **Generation time** on low-end devices has not been measured; the pack fallback (ARCHITECTURE §4) covers budget breaches.
9. **Web (dart2js):** not a target; the RNG relies on 64-bit ints, so determinism with the oracle would not hold on the web.
