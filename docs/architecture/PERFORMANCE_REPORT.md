# Performance Report — Sudoku Core (Phase 0, engine v3)

Owner: QA & Test Engineer · 2026-12-11

## Özet (TR)
- Aşağıdaki **ölçülmüş** tüm sayılar Python referans uygulamasından (CPython, 2 çekirdek) geliyor. Dart motoru henüz hiç çalıştırılmadı: bu ortamda Dart SDK yok.
- Dart'ın sayıları CI'daki benchmark adımında (`--bench`) ve gerçek cihazlarda ölçülecek. Dart AOT'nin CPython'dan hızlı olması beklense de bu bir **varsayım**.
- Bellek kullanımı küçük: Python worker başına tepe RSS 20,9 MB.

## 1. What was measured, where

| Measurement | Implementation | Environment | Status |
|---|---|---|---|
| Generation time per level, attempts, exact/logical solve time | Python oracle (same algorithm) | CPython 3, Linux, 2 vCPU, 8 GB | **Measured** (scale run) |
| Peak memory | Python oracle | same | **Measured** (`ru_maxrss` per worker) |
| Dart generation time / p95 / peak RSS | Dart (`tool/generate_packs.dart --bench`) | GitHub Actions ubuntu-24.04, Dart 3.14.0 (pinned) | **UNVERIFIED — never executed**; the CI step fails the build on a budget breach |
| On-device (low-end Android, iPhone) | Flutter app, isolate | devices | Phase 2 |

## 2. Python oracle results (scale run)
<!-- BEGIN:summary -->
- Generated: **184,758 attempts → 55,300 puzzles** (Python oracle (CPython 3.13.18), 2026-12-11T17:55:56Z).
- Failures: **0**; ID collisions: **0**; duplicate puzzles: **0**; verdict **PASS**.
- Hint audit: 1,385 puzzles played to completion with hints only (with injected wrong entries/notes); hints by kind: fullHouse 28,485, nakedSingle 26,427, hiddenSingle 9,983, incorrectNotes 3,669, incorrectEntry 3,559, lockedPointing 205, lockedClaiming 16, skyscraper 12, nakedPair 11, hiddenPair 4, nakedTriple 1, hiddenTriple 1.
- Control group (unconstrained minimal symmetric puzzles, n=3,000): 13.77 % need techniques beyond the set (would require backtracking); distribution {'tier0': 1995, 'tier3': 277, 'backtracking': 413, 'tier1': 306, 'tier2': 9}.
- Peak RSS per worker process: 20.8 MB; wall time 2074 s on 2 cores.
<!-- END:summary -->

<!-- BEGIN:performance -->
| Level | Attempts/puzzle avg (max) | Generation ms avg | p95 | max | Exact solve ms avg | Logical solve ms avg |
|---|---|---|---|---|---|---|
| Beginner | 1.01 (3) | 8.1 | 11.6 | 38.7 | 0.118 | 0.57 |
| Easy | 4.58 (52) | 53.1 | 144.2 | 579.3 | 0.255 | 0.84 |
| Medium | 1.79 (15) | 48.4 | 109.7 | 320.7 | 0.789 | 1.3 |
| Hard | 7.09 (64) | 202.9 | 580.8 | 1780.4 | 1.015 | 2.06 |
| Expert | 11.96 (88) | 353.5 | 992.2 | 2710.8 | 0.914 | 3.36 |
| Master | 22.81 (167) | 679.2 | 1870.5 | 4849.7 | 0.995 | 6.5 |
<!-- END:performance -->

Notes:
- "Generation ms" includes all attempts for one puzzle (grid creation, uniqueness checks and grading at every removal).
- Hard, Expert and Master cost more because only a fraction of attempts reach the required tier (see attempts/puzzle).
- The 30 s per-puzzle wall-clock guard never fired (0 timeouts).

## 3. Generation time budget — cooperative, measured overrun
`Generator.timeLimit` is **not a hard real-time deadline**. It is a cooperative budget, polled at these points:
- before every attempt and every clue removal;
- inside the solver, every 256 search nodes (`solverCancelPollInterval`);
- inside the grader, before every technique finder.

On expiry, an `OperationCancelled` unwinds the call and the generator throws `GenerationFailure(timedOut: true)`. The worst-case overrun is therefore one uninterruptible unit: one technique-finder call, or up to 256 solver nodes, plus building the failure. A run that finishes in time is never affected, so its output stays bit-identical.

Measured on the oracle (`qa_reference/qa_budget.py` → `reports/budget_report.json`):

<!-- BEGIN:budget -->
Limits tested: [1, 2, 5, 10, 25, 50, 100] ms, 40 calls per level and limit (Python oracle (CPython), solver poll every 256 nodes, grader poll per finder).

| Level | Timed out | Finished in time | Overrun mean ms | p99 ms | max ms |
|---|---|---|---|---|---|
| Beginner | 134 | 146 | 0.051 | 0.503 | 0.572 |
| Easy | 205 | 75 | 0.066 | 0.567 | 1.255 |
| Medium | 206 | 74 | 0.066 | 0.686 | 0.775 |
| Hard | 265 | 15 | 0.117 | 0.999 | 3.377 |
| Expert | 266 | 14 | 0.099 | 0.875 | 1.206 |
| Master | 271 | 9 | 0.104 | 1.02 | 1.213 |

**Maximum overrun over all timed-out calls: 3.377 ms.**
<!-- END:budget -->

Dart: `integrity_test.dart` asserts an overrun below 100 ms in CI (a generous bound for JIT warm-up). The real Dart figure is **UNVERIFIED** until CI runs.

## 3b. Budgets and enforcement

| Budget | Value | Enforced by |
|---|---|---|
| Dart CI smoke: p95 per level | ≤ 5,000 ms (VM/JIT on a CI runner) | `--max-p95-ms 5000` → exit 1 |
| Generation per call | `timeLimit` (app: 1.5 s for Hard–Master, 300 ms for Beginner–Medium; see ARCHITECTURE §8) | `GenerationFailure(timedOut)` → bundled pack fallback |
| Solver on hostile input | 200,000 nodes (validator) | `SolverBudgetExceeded` → `budgetExceeded` |
| Device targets | p95 < 300 ms (Beginner–Medium), p95 < 1.5 s (Hard–Master) | Phase 2 device benchmark |

## 4. Memory
- Engine data: fixed arrays (81 values, 81 candidate masks, 27 units, 9-entry masks). Grading allocates short-lived lists of steps (≈ 40–70 steps per puzzle).
- Python worker peak RSS: see §2 summary. Dart peak RSS is printed by the bench (`peakRssMb`) and will be recorded after the first CI run.

## 5. Platform note
The RNG and the multiply-high step rely on 64-bit integers (Dart VM and AOT). Web (dart2js) is **not** a target; on the web, determinism with the oracle would not hold.

## 6. Risks
1. Dart performance is unmeasured. If Dart AOT is slower than expected on low-end devices, the pack fallback and background prefetch cover it. The generation `timeLimit` guarantees that the UI never waits beyond the budget.
2. The Master tail is long (Python max ≈ 4.9 s, p95 ≈ 1.9 s; see table). Prefetching the next Master puzzle while one is being played hides this.
