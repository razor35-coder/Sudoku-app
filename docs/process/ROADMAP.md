# Roadmap & Stage Gates

Owner: Project Director · 2026-12-11

## Özet (TR)
- 0. Faz (araştırma, mimari, motor ve bağımsız doğrulama) tamamlandı. Kapı 1'in Dart tarafı, `dart test` yeşil olana kadar koşullu durumda.
- Sonraki faz Flutter uygulaması: tasarım sistemi, oyun ekranı, kalıcılık. Ardından reklam ve satın alma, sonra mağaza süreci.
- Her kapının ölçülebilir geçiş kriterleri vardır.

| Phase | Scope | Agents | Gate / exit criteria |
|---|---|---|---|
| **0 — Foundation** (not FINAL ACCEPTED; waiting for Dart CI) | Research, architecture, agent org, engine v3 + hints + validator + game domain, oracle, ≥100k-attempt validation, CI, technical docs | All | **Gate 1 — Engine validated.** Oracle scale validation PASS ✅. Dart execution ⏳ — blocked here (no SDK, hosts denied); closes on the first green CI run (PHASE0_ACCEPTANCE_REPORT §8). **Phase 1 starts only after explicit approval.** |
| **1 — Product definition & design** | PRD, acceptance criteria refinement, design system (tokens, light/dark, board states), app icon concept, ARB key list | PM, Designer, Architect | Design spec covers every board state; WCAG AA contrast verified; PRD signed |
| **2 — Core app (no monetization)** | Flutter shell, board CustomPainter, number pad, notes/auto-notes, undo/redo, erase, highlights, timer + auto-pause, completion screen, save/resume, settings, statistics, 6 levels, isolate generation + prefetch + packs | Flutter Eng, Engine Eng, QA | All gameplay acceptance criteria pass on Android + iOS simulators; frame time budget met; zero blocker/critical bugs |
| **3 — Monetization** | UMP/ATT consent, AdsService (completion interstitial w/ caps, optional rewarded hint), Premium non-consumable + restore | Monetization Eng, QA | Policy checklist 100 %; sandbox purchase/restore on both stores; Premium = no ad SDK init |
| **4 — Localization & polish** | 12-locale proposal (EN first; then TR, ES, PT-BR, DE, FR, IT, RU, JA, KO, ZH-Hans, AR/RTL), accessibility pass, animations, haptics, store screenshots | Designer, Flutter Eng, Analyst | Pseudo-locale + RTL screenshots clean; accessibility audit passed |
| **5 — Android release** | CI, signing, targetSdk 36, data-safety form, closed test **12 testers × 14 consecutive days** (new personal account), production | Release Eng, QA | **Gate 2** closed test done; crash-free ≥ 99.5 %; **Gate 3** production approval |
| **6 — iOS release** | Apple Developer Program, privacy manifest/labels, ATT copy, TestFlight, review | Release Eng | **Gate 4** App Store approval |
| **7 — Growth (post-launch)** | Daily challenge (seeded, offline), hints UI (engine already exposes steps), achievements, ASO iterations, difficulty recalibration from solve-time data | All | KPI review (to be measured, see INVESTMENT_DECISION) |

## Immediate next actions (to close Phase 0)
1. Push the repo to GitHub; run `sudoku_core` workflow (also `workflow_dispatch` → `format-patch`, apply the patch). Record results in PHASE0_ACCEPTANCE_REPORT.md.
2. Owner decisions: D-08, OPEN-01, OPEN-02.

## After approval (Phase 1)
2. Product Manager: `docs/process/PRD.md` from personas + acceptance criteria.
3. Designer: `design/DESIGN_SYSTEM.md` + theme tokens.
4. Architect: create `app/` with `flutter create --org <reverse-domain> --platforms android,ios app` once the bundle id/brand name is chosen (decision needed: app name + bundle id).
