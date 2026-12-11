# Phase 0 Acceptance Report (resubmission after source-code audit)

Project Director · 2026-12-11 (audit round 2) · Scope: Sudoku core only. No UI or Flutter work. Phase 1 has not been started.

## Özet (TR)
- **Karar: FINAL ACCEPTED VERİLMEDİ.** Gerçek Dart SDK ile tamamen yeşil bir CI koşusu gerçekleşmedi.
- Bu oturumda iki yol da kapalı: Dart adresleri (`storage.googleapis.com`, `pub.dev`) politika gereği engelli ve bağlı bir GitHub hesabı yok. Sabitlenmiş CI workflow'u hazır, ama hiç çalışmadı.
- Python referansında yapılan tüm algoritmik doğrulamalar **PASS**. Dart ile ilgili maddelerin tamamı **UNVERIFIED**.
- Kaynak kod denetiminin bütün maddeleri kodda düzeltildi ve testleri yazıldı: Puzzle bütünlüğü, katı ayrıştırma, sürüm politikası, zaman bütçesinin solver ve grader içine yayılması, sıkılaştırılmış oturum geri yükleme. Bu testler Dart testi olduğu için çalıştırılmadı; durumları UNVERIFIED.
- Zaman bütçesi aşımı Python referansında gerçekten ölçüldü: 1.347 zaman aşımında en fazla 3,4 ms. Bu madde PASS (yalnızca Python referansı için).

## 1. Status legend
**PASS** = gerçekten çalıştırıldı ve geçti · **FAIL** = çalıştırıldı ve başarısız oldu · **UNVERIFIED** = gerçekten çalıştırılamadı · **NOT APPLICABLE** = bu projede uygulanmıyor.

## 2. Final engine and scale results (engine v3)
<!-- BEGIN:final_numbers -->
| Item | Value |
|---|---|
| Final engine version | 3 |
| Total generator attempts | 184,758 |
| Accepted puzzles | 55,300 |
| Rejected attempts (did not meet the requested level) | 129,458 |
| Validation failures | 0 |
| Duplicate puzzles | 0 |
| Puzzle-ID collisions | 0 |
| Independent solver | 55,300 puzzles checked, 0 not unique |
| Verdict | PASS |
| Run | Python oracle (CPython 3.13.18), 2026-12-11T17:55:56Z, wall 2074 s |
<!-- END:final_numbers -->

<!-- BEGIN:summary -->
- Generated: **184,758 attempts → 55,300 puzzles** (Python oracle (CPython 3.13.18), 2026-12-11T17:55:56Z).
- Failures: **0**; ID collisions: **0**; duplicate puzzles: **0**; verdict **PASS**.
- Hint audit: 1,385 puzzles played to completion with hints only (with injected wrong entries/notes); hints by kind: fullHouse 28,485, nakedSingle 26,427, hiddenSingle 9,983, incorrectNotes 3,669, incorrectEntry 3,559, lockedPointing 205, lockedClaiming 16, skyscraper 12, nakedPair 11, hiddenPair 4, nakedTriple 1, hiddenTriple 1.
- Control group (unconstrained minimal symmetric puzzles, n=3,000): 13.77 % need techniques beyond the set (would require backtracking); distribution {'tier0': 1995, 'tier3': 277, 'backtracking': 413, 'tier1': 306, 'tier2': 9}.
- Peak RSS per worker process: 20.8 MB; wall time 2074 s on 2 cores.
<!-- END:summary -->

## 3. Scale-run history (why there are three earlier attempt counts)

| Run | Engine | Conditions | Attempts | Accepted puzzles | Outcome | Superseded because |
|---|---|---|---|---|---|---|
| 1 | v1 (tier + given bands; linear attempt seeding) | full plan, 2 workers | 112,528 | 55,300 | 0 failures; duplicates were not yet a failure criterion | Beginner/Easy/Medium separated by given count only → CAL-001 |
| 2 | v2 (+ hidden-single requirements; linear attempt seeding) | full plan | 167,030 | 55,300 | 0 failures, **1 duplicate puzzle** | Duplicate → REG-001 (shifted attempt streams); fixed |
| 3 | v2 rules + xoshiro128** attempt RNG (intermediate, not versioned separately) | full plan; duplicates now fail the verdict | 166,073 | 55,300 | PASS: 0 failures, 0 duplicates, 0 ID collisions | Owner instruction: tier-0 levels must not rely on hidden singles alone → v3 |
| **4 (final)** | **v3** (three-factor tier-0 levels: technique + score band + givens band) | full plan, same seed formula | see §2 | see §2 | see §2 | — |

The accepted-puzzle count is the same in every run, because the plan fixes the number of puzzles per level. The attempt totals differ because each engine needs a different number of attempts to hit the requested level; the extra Easy attempts come from the hidden-single and score requirements. Only run 4 represents the delivered engine.

## 3a. Calibration (final run)
<!-- BEGIN:calibration -->
| Level | Puzzles | Attempts | Empty cells avg (min–max) | Logical steps avg | Tier-3 steps avg | Score avg (min–max) | Logical solve ms avg | Requiring backtracking |
|---|---|---|---|---|---|---|---|---|
| Beginner | 16,700 | 16,921 | 38.39 (35–41) | 38.39 | 0 | 153.6 (140–164) | 0.57 | 0.0 % |
| Easy | 16,700 | 76,497 | 47.18 (42–49) | 47.18 | 0 | 236.8 (178–298) | 0.84 | 0.0 % |
| Medium | 16,700 | 29,833 | 53.52 (50–59) | 53.52 | 0 | 357.8 (300–554) | 1.3 | 0.0 % |
| Hard | 2,700 | 19,132 | 53.61 (47–58) | 56.69 | 0 | 505.7 (264–1092) | 2.06 | 0.0 % |
| Expert | 1,350 | 16,149 | 53.26 (47–57) | 57.11 | 1 | 657.0 (364–998) | 3.36 | 0.0 % |
| Master | 1,150 | 26,226 | 53.23 (47–59) | 60.5 | 2.47 | 993.5 (504–2212) | 6.5 | 0.0 % |
<!-- END:calibration -->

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

Distributions, technique frequencies and assumptions that must be validated with players: DIFFICULTY_MODEL.md §5–6. **Expert and Master require calibration with real players; no player experience has been measured.**

## 4. Acceptance items (audit round 2)

### 4.1 Owner source-code audit findings
| # | Item | Status | Evidence / reason |
|---|---|---|---|
| A1.1 | Puzzle: exactly 81 givens/solution cells, values 0–9 | UNVERIFIED | Implemented (`Puzzle.integrityProblem`, constructor + `fromJson`); Dart tests written; not executed |
| A1.2 | Solution is a complete valid Sudoku | UNVERIFIED | `isCompleteValidSolution`; tests (swapped/duplicate/incomplete solutions) not executed |
| A1.3 | Every given matches the solution | UNVERIFIED | Implemented + tests; not executed |
| A1.4 | Stored ID == computed ID | UNVERIFIED | Implemented + tests (missing / mismatched / recomputed after tampering); not executed |
| A1.5 | Difficulty, score, hardest, seed, version validated | UNVERIFIED | Types and ranges, plus a re-grade that must reproduce difficulty, score and hardest; not executed |
| A1.6 | Unsupported engine versions handled explicitly | UNVERIFIED | `supportedEngineVersions = {3}`, `UnsupportedEngineVersion`; tests for 0, 1, 2, 4, 99, missing, string; not executed |
| A1.7 | Malformed-save and tampering tests | UNVERIFIED | `integrity_test.dart` (written, not executed) |
| A2.1 | Strict parser for serialized data | UNVERIFIED | `parseGridStrict` used for puzzles, sessions, tests; the old `parseGrid` was removed |
| A2.2 | Permissive parsing limited to user imports | UNVERIFIED | `parseGridLenient` (still rejects unknown characters) |
| A2.3 | Parser regression tests | UNVERIFIED | Written, not executed |
| A3.1 | Flutter/Dart pairing confirmed | PASS | Flutter 3.50.2 ships Dart 3.14.2 (release notes / changelog coverage, 2026-12) |
| A3.2 | Dart 3.14.2 pinned | PASS (file review) | Workflow pins 3.14.2 and aborts on mismatch; not run |
| A3.3 | All Dart sources formatted and committed | **UNVERIFIED — expected FAIL in CI** | No Dart SDK here; static review confirms the source is not in the tall formatter style |
| A3.4 | Lockfile added and committed | **UNVERIFIED — missing** | `pubspec.lock` cannot be resolved without pub.dev; CI deliberately fails until it is committed |
| A3.5 | Clean-checkout reproducible resolution | UNVERIFIED | `--enforce-lockfile` and `git diff --exit-code` in CI; not run |
| A4.1 | Time limit not described as a hard deadline | PASS | Docs and code comments state "cooperative budget, not a hard deadline" |
| A4.2 | Cancellation propagated into solver and grader | UNVERIFIED (Dart) / PASS (oracle) | Dart: `Solver.cancel`, `grade(cancel:)`. Oracle mirror executed |
| A4.3 | Maximum overrun documented and tested | PASS (oracle) / UNVERIFIED (Dart) | Oracle measured: 1,347 timeouts, **max 3.377 ms** (`reports/budget_report.json`); Dart test bound 100 ms not executed |
| A5.x | Required new tests (invalid solutions, contradicting givens, invalid metadata, corrupted grids, unsupported versions, negative/out-of-range counters and durations, corrupted undo/redo, time-budget overrun) | UNVERIFIED | All written in `integrity_test.dart` (+ session tests); not executed |
| A6.1 | `dart pub get` | UNVERIFIED | Blocked: pub.dev HTTP 403 (policy) |
| A6.2 | `dart format --output=none --set-exit-if-changed` | UNVERIFIED | No SDK |
| A6.3 | `dart analyze --fatal-infos --fatal-warnings` | UNVERIFIED | No SDK; 4 independent static reviews, latest: no compile/lint errors found |
| A6.4 | `dart test` | UNVERIFIED | No SDK |
| A6.5 | Benchmark smoke test | UNVERIFIED | No SDK |
| A6.6 | Pack generation smoke test | UNVERIFIED | No SDK |
| A6.7 | CI from a clean checkout, workflow URL | UNVERIFIED | No GitHub account connected; no run exists, no URL |

### 4.2 Carried over from the previous round
| # | Item | Status | Evidence |
|---|---|---|---|
| C1 | Counter semantics D-08 (approved) implemented and documented | PASS (docs) / UNVERIFIED (Dart tests) | ENGINE_SPECIFICATION §7; tests not executed |
| C2 | ≥ 100,000 attempts, independent solver, determinism, IDs, classification, no backtracking, hint audit (oracle, engine v3) | PASS | §2; `reports/scale_report.json`. The audit changes leave engine output bit-identical (golden vectors re-verified on the oracle) |
| C3 | Oracle independent validation (30 per level) | PASS | Re-run after the audit changes |
| C4 | Expert/Master player calibration | UNVERIFIED | Closed test required; not claimed |
| C5 | Web (dart2js) determinism | NOT APPLICABLE | Targets are Android/iOS |
| C6 | No accounts, no spending; identity configurable | PASS | `config/app_identity.example.json` |

**No item is FAIL, because no Dart command could be executed. Every item that depends on Dart execution is UNVERIFIED. A3.3 and A3.4 are known to need a commit before CI can pass.**

## 5. Defects found and fixed
| ID | Defect | Found by | Status |
|---|---|---|---|
| AUD-1 | `Puzzle.fromJson` trusted grids and metadata | Owner audit | Fixed (integrity, version policy, re-grade) |
| AUD-2 | `parseGrid` silently ignored characters | Owner audit | Fixed (strict and lenient parsers) |
| AUD-4 | Time limit not enforced inside solver/grader | Owner audit | Fixed (cooperative cancellation; overrun measured) |
| AUD-5 | Restore accepted negative counters, inconsistent status, unchained history | Owner audit | Fixed (strict restore, history chain check) |
| QA-7…10 | Status consistency one-sided; history could restore notes on a value; `hardest` key optional; seed reproduction claim | Static review #4 | Fixed; seed documented as range-checked only |
| REG-001, CAL-001, HINT-001, QA-1…6 | Earlier rounds | — | Fixed (see the previous rounds) |

## 6. What is needed to reach FINAL ACCEPTED
Either of these unblocks the gate:
- **A.** Connect GitHub to claude.ai and name an empty repository.
- **B.** Allow `storage.googleapis.com` and `pub.dev` under Settings → Capabilities.

The steps are then:
1. With Dart 3.14.2: run `dart pub get` and commit `pubspec.lock`; run `dart format .` and commit; then fix anything `dart analyze --fatal-infos --fatal-warnings` or `dart test` reports.
2. Push and run `sudoku_core.yml` on a clean checkout. Every job must be green.
3. Record the workflow URL, Dart test counts, bench p50/p95/max and peak RSS, and the measured Dart budget overrun in this report.
4. Phase 1 starts only after the owner's explicit approval.

## 7. Remaining technical risks
| Risk | Mitigation |
|---|---|
| Dart divergence not caught by static reviews | Golden vectors and hint traces fail loudly in CI |
| Analyzer infos / format churn on the first run | One format and lint pass before the gate |
| Re-grade on every puzzle load costs time on low-end devices | Measure in Phase 2; `verify:` can be limited to untrusted sources if needed (would need a documented decision) |
| Expert/Master perception | Closed-test calibration |
