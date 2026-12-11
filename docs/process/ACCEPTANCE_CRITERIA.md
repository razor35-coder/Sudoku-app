# Acceptance Criteria — Gameplay & Engine (v1)

Owner: Product Manager · Verified by: QA · 2026-12-11

Legend: **[D]** covered by domain tests in `packages/sudoku_core/test` · **[A]** to be covered by app widget/integration tests (Phase 2).

## Özet (TR)
Her özellik için Given/When/Then ölçütleri tanımlıdır. Motor ve oyun alanı ölçütlerinin çoğu bugünden testlerle kapsanıyor. Arayüz ölçütleri 2. fazda uygulama testleriyle kapsanacak.

## A. Puzzle engine
| ID | Criterion | Test |
|---|---|---|
| E1 | Every generated puzzle has exactly one solution (checked by the engine solver and an independent oracle solver). | [D] generator properties; oracle QA |
| E2 | Every generated puzzle is solvable by the technique set without guessing. | [D] |
| E3 | `classify(grade(p)) == requested level` for all six levels; Beginner 40–46, Easy 32–39, Medium ≤ 31 givens. | [D] |
| E4 | Givens are 180° rotationally symmetric. | [D] |
| E5 | Same (seed, level, engineVersion) → identical puzzle; golden vectors match the oracle bit-for-bit. | [D] |
| E6 | Puzzle ID = stable 16-hex content hash; JSON round-trip preserves identity; tampered ID rejected. | [D] |
| E7 | Each technique is sound (never removes/places against the solution) and is exercised by a fixture. | [D] |
| E8 | Generation metrics (attempts, time, solver nodes, grade calls) are recorded; failure after budget raises `GenerationFailure`. | [D] |
| E9 | Generation runs off the UI isolate; p95 within ARCHITECTURE §8 or fallback pack is served. | [A] |

## B. Gameplay
| ID | Given / When / Then | Test |
|---|---|---|
| G1 | 9×9 grid renders givens distinctly from entries; givens cannot be edited, noted or erased. | [D] + [A] |
| G2 | When I tap a cell it becomes selected; row, column, box are highlighted (setting). | [D] relatedCells + [A] |
| G3 | When I tap a digit in value mode, it is placed in the selected cell; tapping the same digit again clears it. | [D] |
| G4 | In notes mode, tapping a digit toggles a pencil mark; notes are impossible on filled cells. | [D] |
| G5 | Auto-notes fills every empty cell with candidates consistent with current entries in one undoable step. | [D] |
| G6 | Placing a digit removes that digit from notes of peers (setting on by default); undo restores them. | [D] |
| G7 | Undo/redo revert/reapply any action exactly; a new action clears redo; history ≤ 500 steps. | [D] |
| G8 | Erase clears value and notes of a non-given cell; no-op otherwise. | [D] |
| G9 | Wrong entry increments the mistake counter and is marked; at the limit (default 3, configurable/off) the game ends as failed. | [D] |
| G10 | Duplicates in a row/column/box are highlighted on all involved cells. | [D] conflicts() |
| G11 | Selecting a filled cell highlights all cells with the same digit; digit pad shows remaining count and hides completed digits. | [D] + [A] |
| G12 | Timer counts only active play; pauses on Pause button and automatically when the app goes to background; board is hidden while paused. | [D] + [A] |
| G13 | Game state persists across app kill/restart, including notes, mistakes, elapsed time and undo history; resumes paused. | [D] + [A] |
| G14 | Completing the grid stops the timer and shows the completion screen (time, mistakes, level, best time, puzzle ID); no further edits. | [D] + [A] |
| G15 | Six difficulty levels selectable; each level keeps its own in-progress game. | [A] |

## C. Non-functional (Phase 2+)
| ID | Criterion |
|---|---|
| N1 | Board input → frame within 8 ms on a mid-range device; no dropped frames on note-heavy boards. |
| N2 | Fully offline; no network needed except ads/IAP. |
| N3 | WCAG AA contrast; screen reader reads cell position, value/notes and state. |
| N4 | No ads during a puzzle, on launch or on exit; Premium shows no ads and does not initialise the ad SDK. |
