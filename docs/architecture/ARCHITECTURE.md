# Architecture — Classic Sudoku (Flutter, local-first)

Status: Phase 0 baseline (engine v2) · Owner: Software Architect · Approved by: Project Director · 2026-12-11

## Özet (TR)
- Monorepo: saf Dart `packages/sudoku_core` (motor + oyun alanı) ve Flutter `app/` (UI, kalıcılık, reklam, IAP).
- Motor Flutter'dan bağımsızdır, `dart test` ile test edilir ve arka plan isolate'inde çalışır.
- Tamamen yerel: sunucu yok, hesap yok. Kayıtlar sürümlü JSON dosyalarında, ayarlar shared_preferences'ta tutulur.
- Reklam ve satın alma arayüzlerin arkasında durur. Premium kullanıcıda reklam katmanı hiç yüklenmez.
- Bulmaca üretimi deterministiktir: `(seed, seviye, motor sürümü)` her zaman aynı bulmacayı verir.

## 1. Fixed product decisions (from directive)
Global classic Sudoku · Android + iOS · minimum initial investment · full-featured · premium minimalist visual identity · Claude Code development · Flutter/Dart local-first · Free + optional Premium + ads. Changes require a documented justification and approval (see `docs/process/DECISIONS.md`).

## 2. Repository layout

```
sudoku/
├─ CLAUDE.md                     # rules for Claude Code agents
├─ docs/
│  ├─ research/                  # Phase 0 research (6 docs)
│  ├─ architecture/              # this file, DIFFICULTY_MODEL.md
│  └─ process/                   # AGENTS, ROADMAP, ACCEPTANCE_CRITERIA, DECISIONS
├─ .claude/agents/               # Claude Code sub-agent definitions (9 roles)
├─ packages/
│  └─ sudoku_core/               # PURE DART — no Flutter imports allowed
│     ├─ lib/src/engine/         # geometry, rng, solver, techniques, grader,
│     │                          # difficulty, generator, puzzle
│     ├─ lib/src/game/           # GameSession (notes, undo/redo, timer, save)
│     ├─ test/                   # unit, property, golden-vector tests
│     └─ tool/generate_packs.dart# offline packs + benchmark CLI
├─ qa_reference/                 # Python oracle used by QA (parity + validation)
└─ app/                          # Flutter app (Phase 2+)
   ├─ lib/
   │  ├─ main.dart / bootstrap.dart
   │  ├─ app/                    # router, theme, l10n wiring
   │  ├─ features/
   │  │  ├─ home/  game/  difficulty_select/  completion/
   │  │  ├─ statistics/  settings/  premium/
   │  ├─ services/
   │  │  ├─ puzzle_service.dart  # isolate generation + prefetch + pack fallback
   │  │  ├─ save_repository.dart # versioned JSON files, atomic writes
   │  │  ├─ ads/                 # AdsService interface + AdMob impl + NoAds impl
   │  │  └─ purchases/           # PurchaseService interface + in_app_purchase impl
   │  └─ l10n/                   # ARB files
   └─ assets/puzzles/            # fallback packs produced by tool/generate_packs.dart
```

**Rule:** `sudoku_core` must never import `package:flutter`. This keeps the engine testable in plain Dart CI, reusable in isolates, and ownership clean (Sudoku Engine Engineer owns it exclusively).

## 3. Layering

| Layer | Contents | Depends on |
|---|---|---|
| Presentation | Widgets, CustomPainter board, animations, haptics | Application |
| Application | Riverpod Notifiers (GameController, SettingsController, StatsController, EntitlementController) | Domain, Services |
| Domain | `sudoku_core`: Puzzle, GameSession, Generator, grader | — |
| Services | PuzzleService, SaveRepository, AdsService, PurchaseService, Clock | Domain, plugins |

State management: **Riverpod** (engineering choice — compile-safe DI, testable overrides, no BuildContext coupling). `GameSession.revision` lets the controller rebuild cheaply.

## 4. Puzzle pipeline

1. **On-device generation** in a background isolate (`Isolate.run`) using `Generator.generate(seed, difficulty)`; seed = 32-bit from `Random.secure()`.
2. **Prefetch:** after a game starts, the next puzzle for the same level is generated in the background and cached, so "New game" is instant.
3. **Fallback packs:** if generation throws `GenerationFailure` or exceeds the UI budget (see §8), the service serves an unplayed puzzle from `assets/puzzles/<level>.json` (generated offline by `tool/generate_packs.dart`, every entry re-validated).
4. **Daily challenge (later phase):** seed = `deriveSeed(yyyymmdd, level)` → identical worldwide without a server.
5. **Identity:** `Puzzle.id` = 64-bit content hash of givens (stable across versions); `displayId` like `H-3FA92C1D`; `engineVersion` stored to reproduce from seed.

## 5. Engine design (summary — details in DIFFICULTY_MODEL.md)
- **Solver:** bitmask row/col/box constraints, MRV cell choice, early exit at 2 solutions for uniqueness, node counter for monitoring.
- **Generator:** random full grid (randomized MRV DFS) → 180° symmetric clue removal; a removal is kept only if the puzzle stays unique **and** the logical grader still solves it within the level's tier cap → final grade → `classify` must equal the requested level, else next attempt (bounded).
- **Grader:** easiest-first application of 18 techniques in 4 tiers; every step is reusable as a hint (`SolveStep.pattern` highlights the cells).
- **No-guess guarantee:** puzzles the technique set cannot solve are never produced.
- **Determinism:** xoshiro128** PRNG with explicit 32-bit arithmetic; per-attempt streams are injective in (seed, attempt) (REG-001 fix); bit-identical with the Python oracle (golden-vector tests).

## 6. Persistence (local-first)
- `SaveRepository`: one JSON file per in-progress game (`saves/current_<level>.json`) + `stats.json` + `history.json` (completed puzzle ids for de-duplication).
- Atomic writes (write temp → rename). `schema` field on every file; migrations are explicit functions.
- Save triggers: every committed command (debounced 300 ms), app pause/background, completion.
- Settings: `shared_preferences` (theme, highlight options, auto-remove notes, mistake limit, timer visibility, sound/haptics, left-hand layout).
- `GameSession.toJson` stores a playing game as **paused**, so time spent outside the app is never counted.

## 7. Monetization architecture
- `AdsService` interface: `init()`, `maybeShowInterstitial(placement)`, `showRewarded(placement)`, `banner(placement)`. Implementations: `AdMobAdsService`, `NoAdsService` (Premium / tests / no consent).
- Placement rules are enforced in code (`AdPolicy`): interstitial only on the **completion → next screen** transition, never on launch/exit or mid-puzzle; min interval and per-session cap; no ads in the first N sessions; rewarded only on explicit user opt-in (e.g., extra hint).
- Consent: UMP (GDPR) and ATT on iOS before ad requests; ads keep working without IDFA.
- `PurchaseService` (`in_app_purchase`): non-consumable **Premium / Remove Ads**; restore purchases; entitlement cached locally; StoreKit 2 on iOS.
- Premium users: the ad SDK is not initialised at all.

## 8. Performance budgets (to verify on devices in Phase 2)
| Metric | Budget |
|---|---|
| Cold start to interactive home | < 1.5 s (mid-range Android) |
| Board frame time during input | < 8 ms (120 Hz-ready), no jank |
| Puzzle generation (isolate) | p95 < 300 ms Beginner–Medium; p95 < 1.5 s Hard–Master; else fallback pack |
| Save write | < 20 ms, off the critical path |
| App size | Android AAB download < 20 MB target |

Reference measurements (Python oracle, CPython) are in `docs/architecture/PERFORMANCE_REPORT.md`; Dart AOT is expected to be substantially faster but **must be measured** with `dart run tool/generate_packs.dart --bench 50` and on devices.

## 9. Localization & accessibility
- `flutter_localizations` + `intl` ARB; all strings externalised from day one; RTL-safe layouts (Arabic in launch list proposal).
- Digits are always Western Arabic numerals 1–9 inside the grid (game convention); UI text localised.
- Accessibility: WCAG AA contrast in both themes, dynamic type for non-grid text, colour-blind-safe highlight palette (never colour-only signals: mistakes also get an icon/underline), Semantics labels ("row 3, column 5, notes 2 and 7"), haptics optional, left-handed number-pad option.

## 10. Quality gates
- `sudoku_core`: `dart analyze` clean (strict casts/raw types), `dart test` green, golden vectors match oracle, coverage ≥ 90 % of engine lines.
- App: widget tests for board interactions, integration test for full game flow, golden screenshots for themes, crash-free sessions ≥ 99.5 % in closed test.
- Release: Play target API 36 (required for new apps since 31 Aug 2026), iOS privacy manifest, data-safety form, ads/IAP policy checklist (see `docs/process/ROADMAP.md`).

## 11. Architecture decision records (summary)
| ADR | Decision | Reason |
|---|---|---|
| 001 | Pure-Dart core package | Testability without Flutter, isolate-friendly, clear ownership |
| 002 | Technique-based grading, 18 techniques / 4 tiers | Human-meaningful levels; enables teaching hints; no-guess guarantee |
| 003 | Levels calibrated on measured distributions | Random minimal puzzles rarely need tier-2 techniques; see DIFFICULTY_MODEL §4 |
| 004 | On-device generation + validated fallback packs | Zero backend cost; offline; robust on low-end devices |
| 005 | xoshiro128** + explicit 32-bit math; `Rng.forAttempt(seed, attempt)` state = bijective mixes of seed and attempt | Portable determinism, cross-language golden tests, no shared attempt streams (REG-001) |
| 006 | Riverpod for app state | Testable DI, no context coupling |
| 007 | JSON files + shared_preferences, no database | Data is tiny; fewer dependencies; easy migrations |
| 008 | One-time Premium (non-consumable) first | Competitor complaints about aggressive ads/subscriptions; simplest compliant IAP |
