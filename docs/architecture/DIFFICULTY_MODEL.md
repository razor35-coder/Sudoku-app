# Difficulty Model (engine v3)

Status: engineVersion 3 · Owner: Sudoku Engine Engineer · Validated by: QA (algorithmic only) · 2026-12-11

## Özet (TR)
- Seviyeler artık tek bir ölçüte dayanmıyor. Her seviye **üç bağımsız eksenle** tanımlanıyor:
  1. gerekli teknik (en yüksek kademe, hidden single sayısı, tier 3 adım sayısı),
  2. teknik ağırlıklı zorluk puanı bandı,
  3. ipucu (given) yoğunluğu bandı.
- Bütün eşikler ölçüme dayanıyor ve aşağıda listeleniyor. Tablolar nihai ölçek koşusundan otomatik üretildi.
- **Bu modelin oyuncu deneyimiyle örtüştüğü ölçülmedi.** Özellikle Expert ve Master, gerçek oyuncularla kalibrasyon gerektiriyor; buradaki hiçbir sonuç oyuncu algısı hakkında doğrulanmış bulgu değil.

## 1. Principle
The difficulty of a puzzle is measured on its **easiest logical solving path**: the grader always applies the easiest available technique, in a fixed order across 18 techniques and 4 tiers. From that path we derive three independent factors:

| Factor | Meaning | Measure |
|---|---|---|
| **Required technique** | What the solver must know | Highest tier used; number of hidden-single steps; number of tier-3 steps |
| **Effort** | How much work, weighted by technique | Technique-weighted score = Σ weight(technique) over the path |
| **Density** | How sparse the starting grid looks | Given count (= 81 − empty cells) |

Empty cells are never used alone. In tier 0, every step places one digit, so *logical steps = empty cells*. The score separates puzzles with the same density by how often a harder single (hidden single) is required: score = 4 × naked/full-house steps + 14 × hidden-single steps.

## 2. Techniques, tiers, weights

| Tier | Techniques (weight) |
|---|---|
| 0 Singles | Full House (4), Naked Single (4), Hidden Single (14) |
| 1 Intersections & pairs | Pointing (50), Claiming (50), Naked Pair (60), Hidden Pair (70) |
| 2 Triples, quads, X-Wing | Naked Triple (80), X-Wing (100), Hidden Triple (100), Naked Quad (120), Hidden Quad (150) |
| 3 Patterns, wings, big fish | Skyscraper (130), 2-String Kite (150), XY-Wing (160), Swordfish (160), XYZ-Wing (180), Jellyfish (200) |

The weights are internal. They order effort; they are not calibrated against human solve times and are not claimed to equal any third-party scale.

## 3. Level rules — all thresholds

| Level | Required technique | Score band | Given band (target) | Dig tier cap |
|---|---|---|---|---|
| Beginner | tier 0, **0** hidden singles (naked single / full house only) | **< 175** | **≥ 40** (40–46) | 0 |
| Easy | tier 0, **≥ 1** hidden single | **< 300** | **≤ 39** (32–39) | 0 |
| Medium | tier 0, **≥ 5** hidden singles | **≥ 300** | **≤ 31** (minimal) | 0 |
| Hard | max tier **1 or 2** | — (reported) | minimal | 2 |
| Expert | max tier **3**, < 2 tier-3 steps | **< 1000** | minimal | 3 |
| Master | max tier **3** and (**≥ 2 tier-3 steps** or score **≥ 1000**) | — | minimal | 3 |

- Score bands of the singles-only levels do not overlap: Beginner < 175 ≤ Easy < 300 ≤ Medium.
- Order of evaluation in `classify`: Medium → Easy → Beginner (tier 0), Hard, Master, Expert.
- A tier-0 puzzle that satisfies no row returns `null`, and the generator retries with the next attempt. A puzzle the technique set cannot solve always returns `null`: this is the **no-guess guarantee**.
- Constants live in `lib/src/engine/difficulty.dart`, mirrored in `qa_reference/sudoku_ref.py`.

## 4. How the thresholds were chosen (evidence, all measured)
1. **Hidden-single gradient.** Under v1 levels (600 puzzles per level), the share of puzzles that needed at least one hidden single was 1.2 % for Beginner, 24.8 % for Easy and 89.8 % for Medium. The mean number needed was 0.05 / 1.57 / 10.12.
2. **Score separation.** Under v2 levels (1,500 puzzles per level), the scores ranged:

   | Level | min | p10 | p50 | p90 | max |
   |---|---|---|---|---|---|
   | Beginner | 140 | 144 | 152 | 164 | 164 |
   | Easy | 178 | 202 | 242 | 316 | 406 |
   | Medium | 254 | 274 | 332 | 410 | 564 |

   Easy and Medium overlapped. The cut at 300 removes the overlap; it sits between Easy's p50 and p90 and between Medium's p10 and p50. The cut at 175 lies between Beginner's maximum (164) and Easy's minimum (178).
3. **Tier 2 is rarely the hardest technique.** In the unconstrained control group (see the summary in §5), very few puzzles had tier 2 as their hardest technique. That is why tiers 1 and 2 together form Hard.
4. **Tier-3 split.** Expert and Master differ by repetition (at least 2 tier-3 steps) or effort (score ≥ 1000). These values are **heuristics** and have not been calibrated with players.

## 5. Measured calibration (final scale run, engine v3)
Source: `qa_reference/reports/scale_report.json`. Seeds are `derive_seed(0x5EED0000 + level, k)`. The run used the Python oracle, which implements the same algorithm as the Dart engine.

<!-- BEGIN:summary -->
- Generated: **184,758 attempts → 55,300 puzzles** (Python oracle (CPython 3.13.18), 2026-12-11T17:55:56Z).
- Failures: **0**; ID collisions: **0**; duplicate puzzles: **0**; verdict **PASS**.
- Hint audit: 1,385 puzzles played to completion with hints only (with injected wrong entries/notes); hints by kind: fullHouse 28,485, nakedSingle 26,427, hiddenSingle 9,983, incorrectNotes 3,669, incorrectEntry 3,559, lockedPointing 205, lockedClaiming 16, skyscraper 12, nakedPair 11, hiddenPair 4, nakedTriple 1, hiddenTriple 1.
- Control group (unconstrained minimal symmetric puzzles, n=3,000): 13.77 % need techniques beyond the set (would require backtracking); distribution {'tier0': 1995, 'tier3': 277, 'backtracking': 413, 'tier1': 306, 'tier2': 9}.
- Peak RSS per worker process: 20.8 MB; wall time 2074 s on 2 cores.
<!-- END:summary -->

### 5.1 Per level (means and ranges)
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

### 5.2 Distributions (p10 / p50 / p90)
<!-- BEGIN:distribution -->
| Level | Metric | mean | p10 | p50 | p90 | min | max |
|---|---|---|---|---|---|---|---|
| Beginner | Logical solving steps | 38.4 | 36 | 38 | 41 | 35 | 41 |
| Beginner | Technique-weighted score | 153.6 | 144 | 152 | 164 | 140 | 164 |
| Beginner | Empty cells | 38.4 | 36 | 38 | 41 | 35 | 41 |
| Beginner | Hidden singles required | 0 | 0 | 0 | 0 | 0 | 0 |
| Beginner | Tier-1 steps | 0 | 0 | 0 | 0 | 0 | 0 |
| Beginner | Tier-2 steps | 0 | 0 | 0 | 0 | 0 | 0 |
| Beginner | Tier-3 steps | 0 | 0 | 0 | 0 | 0 | 0 |
| Beginner | Logical solve ms (oracle) | 0.57 | 0.47 | 0.54 | 0.69 | 0.36 | 10.27 |
| Beginner | Generation ms (oracle) | 8.1 | 6.4 | 7.7 | 10.0 | 5.1 | 38.7 |
| Easy | Logical solving steps | 47.2 | 44 | 48 | 49 | 42 | 49 |
| Easy | Technique-weighted score | 236.8 | 200 | 234 | 282 | 178 | 298 |
| Easy | Empty cells | 47.2 | 44 | 48 | 49 | 42 | 49 |
| Easy | Hidden singles required | 4.8 | 1 | 4 | 9 | 1 | 13 |
| Easy | Tier-1 steps | 0 | 0 | 0 | 0 | 0 | 0 |
| Easy | Tier-2 steps | 0 | 0 | 0 | 0 | 0 | 0 |
| Easy | Tier-3 steps | 0 | 0 | 0 | 0 | 0 | 0 |
| Easy | Logical solve ms (oracle) | 0.84 | 0.69 | 0.8 | 1.01 | 0.56 | 6.35 |
| Easy | Generation ms (oracle) | 53.1 | 12.3 | 38.6 | 112.0 | 8.5 | 579.3 |
| Medium | Logical solving steps | 53.5 | 51 | 53 | 55 | 50 | 59 |
| Medium | Technique-weighted score | 357.8 | 310 | 352 | 418 | 300 | 554 |
| Medium | Empty cells | 53.5 | 51 | 53 | 55 | 50 | 59 |
| Medium | Hidden singles required | 14.4 | 10 | 14 | 20 | 7 | 33 |
| Medium | Tier-1 steps | 0 | 0 | 0 | 0 | 0 | 0 |
| Medium | Tier-2 steps | 0 | 0 | 0 | 0 | 0 | 0 |
| Medium | Tier-3 steps | 0 | 0 | 0 | 0 | 0 | 0 |
| Medium | Logical solve ms (oracle) | 1.3 | 1.04 | 1.24 | 1.59 | 0.84 | 6.5 |
| Medium | Generation ms (oracle) | 48.4 | 22.3 | 39.1 | 88.7 | 15.9 | 320.7 |
| Hard | Logical solving steps | 56.7 | 54 | 56 | 61 | 48 | 69 |
| Hard | Technique-weighted score | 505.7 | 372 | 484 | 662 | 264 | 1092 |
| Hard | Empty cells | 53.6 | 51 | 53 | 55 | 47 | 58 |
| Hard | Hidden singles required | 13.0 | 7 | 13 | 19 | 1 | 31 |
| Hard | Tier-1 steps | 3.03 | 1 | 3 | 6 | 0 | 14 |
| Hard | Tier-2 steps | 0.05 | 0 | 0 | 0 | 0 | 2 |
| Hard | Tier-3 steps | 0 | 0 | 0 | 0 | 0 | 0 |
| Hard | Logical solve ms (oracle) | 2.06 | 1.36 | 1.86 | 2.97 | 0.88 | 11.28 |
| Hard | Generation ms (oracle) | 202.9 | 36.2 | 148.2 | 442.3 | 19.0 | 1780.4 |
| Expert | Logical solving steps | 57.1 | 54 | 57 | 61 | 48 | 67 |
| Expert | Technique-weighted score | 657.0 | 492 | 642 | 850 | 364 | 998 |
| Expert | Empty cells | 53.3 | 51 | 53 | 55 | 47 | 57 |
| Expert | Hidden singles required | 14.2 | 8 | 14 | 21 | 0 | 32 |
| Expert | Tier-1 steps | 2.63 | 0 | 2 | 6 | 0 | 10 |
| Expert | Tier-2 steps | 0.22 | 0 | 0 | 1 | 0 | 4 |
| Expert | Tier-3 steps | 1 | 1 | 1 | 1 | 1 | 1 |
| Expert | Logical solve ms (oracle) | 3.36 | 2.13 | 3.14 | 4.86 | 1.5 | 10.63 |
| Expert | Generation ms (oracle) | 353.5 | 58.6 | 256.5 | 775.3 | 20.3 | 2710.8 |
| Master | Logical solving steps | 60.5 | 56 | 60 | 66 | 51 | 76 |
| Master | Technique-weighted score | 993.5 | 722 | 962 | 1298 | 504 | 2212 |
| Master | Empty cells | 53.2 | 51 | 53 | 55 | 47 | 59 |
| Master | Hidden singles required | 14.4 | 8 | 14 | 21 | 1 | 31 |
| Master | Tier-1 steps | 4.4 | 1 | 4 | 9 | 0 | 17 |
| Master | Tier-2 steps | 0.39 | 0 | 0 | 1 | 0 | 4 |
| Master | Tier-3 steps | 2.47 | 2 | 2 | 4 | 1 | 8 |
| Master | Logical solve ms (oracle) | 6.5 | 3.71 | 5.99 | 9.87 | 1.93 | 23.68 |
| Master | Generation ms (oracle) | 679.2 | 99.3 | 480.9 | 1514.3 | 30.4 | 4849.7 |
<!-- END:distribution -->

### 5.3 Hardest required technique
<!-- BEGIN:hardest -->
| Level | Hardest technique required (share of puzzles) |
|---|---|
| Beginner | Naked Single 77.92 %, Full House 22.08 % |
| Easy | Hidden Single 100.0 % |
| Medium | Hidden Single 100.0 % |
| Hard | Pointing 64.89 %, Naked Pair 21.3 %, Hidden Pair 6.93 %, X-Wing 2.59 %, Claiming 2.48 %, Naked Triple 1.48 %, Hidden Triple 0.3 %, Naked Quad 0.04 % |
| Expert | Skyscraper 66.22 %, XY-Wing 27.78 %, 2-String Kite 3.85 %, XYZ-Wing 2.07 %, Swordfish 0.07 % |
| Master | XY-Wing 56.0 %, Skyscraper 25.57 %, XYZ-Wing 8.96 %, 2-String Kite 8.09 %, Swordfish 1.3 %, Jellyfish 0.09 % |
<!-- END:hardest -->

### 5.4 Technique frequency (share of puzzles whose easiest path uses the technique)
<!-- BEGIN:techniques -->
| Technique | Beginner | Easy | Medium | Hard | Expert | Master |
|---|---|---|---|---|---|---|
| Full House | 100.0 % | 100.0 % | 100.0 % | 100.0 % | 100.0 % | 100.0 % |
| Naked Single | 100.0 % | 100.0 % | 100.0 % | 100.0 % | 100.0 % | 100.0 % |
| Hidden Single | — | 100.0 % | 100.0 % | 100.0 % | 99.93 % | 100.0 % |
| Pointing | — | — | — | 93.44 % | 67.11 % | 84.61 % |
| Claiming | — | — | — | 27.48 % | 33.33 % | 49.3 % |
| Naked Pair | — | — | — | 26.0 % | 36.96 % | 51.39 % |
| Hidden Pair | — | — | — | 8.04 % | 17.78 % | 29.74 % |
| Naked Triple | — | — | — | 1.78 % | 4.22 % | 8.09 % |
| X-Wing | — | — | — | 2.59 % | 15.48 % | 25.91 % |
| Hidden Triple | — | — | — | 0.33 % | 1.26 % | 1.22 % |
| Naked Quad | — | — | — | 0.04 % | 0.07 % | 0.09 % |
| Hidden Quad | — | — | — | — | — | — |
| Skyscraper | — | — | — | — | 66.22 % | 63.22 % |
| 2-String Kite | — | — | — | — | 3.85 % | 40.7 % |
| XY-Wing | — | — | — | — | 27.78 % | 62.0 % |
| Swordfish | — | — | — | — | 0.07 % | 2.52 % |
| XYZ-Wing | — | — | — | — | 2.07 % | 8.96 % |
| Jellyfish | — | — | — | — | — | 0.09 % |
<!-- END:techniques -->

"Solving time" in these tables is the time the oracle takes to solve logically, a machine measure. **It says nothing about how long a human needs.**

## 6. Assumptions that must be validated with players (not yet measured)

| Level | Assumption | How to validate (closed test, ≥ 12 testers) |
|---|---|---|
| Beginner | Players new to Sudoku finish without hints; a puzzle that needs only naked singles feels "easy to start" | Completion rate, hint use, median time; target: completion ≥ 90 % without hints (internal goal) |
| Easy | The first hidden singles are a gentle step up from Beginner | Median time Easy > Beginner; hint use per puzzle |
| Medium | Many hidden singles plus a sparse grid feel clearly harder than Easy | Median time Medium ≥ 1.3 × Easy (internal goal); abandonment rate |
| Hard | Intersections and pairs are the right "first technique" barrier | Share of players who use hints on the first tier-1 step |
| **Expert** | **Needing one tier-3 pattern is perceptibly harder than Hard — UNVERIFIED** | **Required: median time, abandonment and hint use per level; recalibrate thresholds** |
| **Master** | **≥ 2 tier-3 steps or score ≥ 1000 is perceptibly harder than Expert — UNVERIFIED** | **Required: same as Expert; the separation is a heuristic until measured** |
| All | Technique weights reflect relative human effort | Regress solve time on the technique counts; refit the weights (needs an engine version bump) |

**Expert and Master require calibration with real players.** Until that is done, their labels state an algorithmic property ("needs these techniques"), not a measured player experience.

## 7. Known limitations
1. The technique set has no chains, coloring, ALS or uniqueness techniques. Puzzles that need them are rejected, which caps how hard Master can get.
2. Empty-cell density is nearly identical from Medium to Master (about 53 empty cells). These levels differ by technique, not by density.
3. Imported puzzles may get `null` (beyond the technique set) and must be shown as "Unrated".
4. Any threshold change alters generated puzzles and requires bumping `engineVersion` and regenerating the golden vectors.
