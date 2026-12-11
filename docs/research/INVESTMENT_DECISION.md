# Investment Decision — Minimum-Cash Launch Plan

Status: Phase 0 decision record · Owner: Project Director · Date: 2026-12-11

## Özet (TR)

- **Karar: GO**, aşama kapılarıyla.
- Zorunlu nakit maliyet: Google Play kaydı için tek seferlik 25 ABD doları [S44], Apple için yıllık 99 ABD doları [S41]. Bunun dışındaki her şey ücretsiz (Flutter, AdMob, yerel veri; sunucu yok).
- iOS derlemesi için Mac gerekir. Kullanıcının bir Mac'e erişimi olduğu ya da bulut Mac CI kullanacağı varsayılıyor; fiyatlar doğrulanmadı.
- Dört kapı: (1) motor doğrulandı, (2) Android kapalı test (12 kişi × 14 gün), (3) Android yayın, (4) iOS yayın.
- Gelir, indirme ve dönüşüm tahmini yapılmadı. KPI'lar ölçülecek.

---

## 1. Decision

**GO**, staged, with explicit kill/continue criteria at each gate.

### Why (evidence + reasoning)
- **Demand exists:** the category leader shows a very large audience (~95M Android installs [S1]; ~1.8M US App Store ratings [S3]). Adults 50+ play puzzles heavily on phones [S51].
- **Addressable pain:** recurring ad, pricing and difficulty complaints (COMPETITOR_MATRIX.md §2).
- **Downside is capped:** mandatory cash is about $124 in year 1 (§2). The main investment is the director's time plus Claude Code.
- **Not a reason:** market-size reports. They conflict and are excluded (MARKET_RESEARCH.md §2).

## 2. Cost plan

### Verified mandatory costs
| Item | Cost | Frequency | Source |
|---|---|---|---|
| Google Play developer registration | US$25 | one-time | [S44] (secondary — confirm at sign-up) |
| Apple Developer Program | 99 USD | per year | [S41] |

### $0 components (by design)
Flutter/Dart (open source); AdMob SDK; `in_app_purchase`; local-first storage (no backend, no hosting); no paid analytics; GitHub for source control; no paid assets (we draw UI with Flutter, use open-licensed fonts only — verify each font licence).

### Assumptions / open items (no prices invented)
| Need | Options | Status |
|---|---|---|
| macOS for iOS builds and signing | (a) director's own or borrowed Mac; (b) cloud Mac CI with a free tier; (c) rented cloud Mac | **To decide before Gate 4**; verify current free-tier minutes and pricing at that time |
| Physical iOS test device | Own device or tester devices through TestFlight | To decide |
| Organisation vs personal Play account | Organisation reportedly skips the 12×14 closed test but needs D-U-N-S and verification [S40] | Default: **personal account** (cheapest, fastest to open); accept the 14-day test |
| Domain / privacy-policy hosting | A free static host (e.g. GitHub Pages) | Required by both stores; $0 assumed |

## 3. Stage gates

| Gate | Pass criteria | Evidence |
|---|---|---|
| **G1 — Engine validated** | 100% of generated puzzles have a unique solution in a ≥ 10k sample. Each level's puzzles are solvable by the grader without guessing. Median generation time per on-device level within internal budget (Beginner–Hard p95 ≤ 1 s on a mid-range device — internal goal). Dart unit tests pass in CI. | QA report, CI log |
| **G2 — Android closed test** | 12+ testers opted in for 14 continuous days [S39]; crash-free sessions ≥ 99.5% (internal goal); no P0/P1 bugs; ad-policy checklist passed | Play Console, QA sign-off |
| **G3 — Android production** | Production access granted; store listing in 12 locales; consent flow verified in EEA; fees re-verified [S43] | Play Console |
| **G4 — iOS release** | TestFlight round; App Review passed; ATT/UMP order verified [S32][S33] | App Store Connect |

**Kill / pivot criteria (internal):** if D7 retention after 30 days in production is far below what is needed to justify further investment (threshold set after the closed-test baseline), freeze feature work and re-evaluate positioning. No paid user acquisition is planned at any stage.

## 4. Risks

| # | Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|---|
| R1 | Crowded market dominated by Easybrain (~95M installs [S1]) | High | High | Differentiate on trust (no mid-puzzle ads), fair one-time price, accessibility, explainable difficulty; niche ASO keywords ("sudoku no ads during game", "large numbers") |
| R2 | Discovery / ASO: low organic visibility | High | High | 12-locale listings; store listing experiments; ratings prompt after a 3rd completed puzzle (never mid-game) |
| R3 | Ad policy violation leading to ad serving disabled [S37b] | Medium | High | Rules A1–A8 (MONETIZATION_RESEARCH.md) centralised in one `AdsService`; QA policy checklist; no ads on load/exit [S36] |
| R4 | Difficulty mis-rating (players feel levels are inconsistent) [S20][S48] | Medium | High | Technique-based grader; empirical calibration; QA statistical report; per-level feedback in closed test |
| R5 | Closed-test friction (12×14 days; testers dropping) [S39][S40b] | Medium | Medium | Recruit 16–20 testers (buffer); ship the best build on day 1 |
| R6 | Expert/Master generation too slow on device | Medium | Medium | Pre-generated validated packs plus idle-time top-up in an isolate |
| R7 | Fee structure changes in 2026 [S43] | Medium | Low | Re-verify at G3; pricing in store tiers |
| R8 | Dart engine untested in Phase 0 (no SDK in environment) | Medium | High | Python reference port validated the algorithm; Dart tests are mandatory in CI before G1 closes |
| R9 | No receipt server → IAP tampering | Low | Low | Accept at MVP; revisit with revenue |

## 5. KPIs (values to be measured — no invented targets)

| KPI | Definition | Source | Target |
|---|---|---|---|
| D1 / D7 / D30 retention | Share of installers returning | Play Console / App Store Connect | **To be measured**; baseline from closed test |
| Puzzles completed per DAU | Completed games / DAU | Local counters (aggregate only, opt-in) or store engagement | To be measured |
| Crash-free sessions | 1 − crashing sessions / sessions | Play Console vitals / Xcode Organizer | Internal goal ≥ 99.5% |
| ANR rate | Android vitals | Play Console | Internal goal: below Play "bad behaviour" threshold |
| Ad ARPDAU, eCPM, fill | Ad revenue / DAU | AdMob | To be measured |
| Remove-Ads conversion | Purchasers / installers (cohort) | Store consoles | To be measured |
| Avg rating | Store rating | Store consoles | Internal goal ≥ 4.5★ |

## 6. Approval
- Phase 0 recommendation: **GO to Phase 1 (engine and core gameplay)**.
- Changes to the fixed product decisions (Flutter, local-first, free plus ads plus premium): **none proposed**.

---

## Sources (accessed 2026-12-11)

| ID | Title | URL | Publisher | Date of info |
|---|---|---|---|---|
| S1 | Sudoku.com - Classic Sudoku | https://appgoblin.info/apps/com.easybrain.sudoku.android | AppGoblin | 2026-01-09 |
| S3 | Sudoku.com (US) | https://apps.apple.com/us/app/-/id1193508329 | Apple | 2026 |
| S20 | ⋆Sudoku Reviews | https://justuseapp.com/en/app/418044512/sudoku/reviews | JustUseApp | 2026-03-25 |
| S32 | Flutter IDFA / ATT | https://developers.google.com/admob/flutter/privacy/idfa | Google | 2026 |
| S33 | Flutter EU consent | https://developers.google.cn/admob/flutter/eu-consent?hl=hi | Google | 2026 |
| S36 | Disallowed interstitial implementations | https://support.google.com/admob/answer/6201362?hl=en | AdMob | 2026 |
| S37b | Interstitial ad guidance | https://support.google.com/admob/answer/6066980?authuser=47 | AdMob | 2026 |
| S39 | App testing requirements | https://support.google.com/googleplay/android-developer/answer/14151465?hl=en | Google Play | 2026 |
| S40 | Closed testing requirement 2026 | https://extendsclass.com/blog/?p=2302 | ExtendsClass (secondary) | 2026 |
| S40b | Internal vs closed vs open testing | https://www.indiehackers.com/post/google-play-internal-vs-closed-vs-open-testing-guide-ffe63a3057 | Indie Hackers (secondary) | 2026 |
| S41 | Membership Details | https://developer.apple.com/programs/whats-included/?product=WM | Apple | 2026 |
| S43 | Service fees | https://support.google.com/googleplay/android-developer/answer/112622?hl=en | Google Play | 2026 |
| S44 | App testing requirements summary (US$25 fee) | https://echai.ventures/startingup/r/app-testing-requirements-for-new-personal-developer-accounts--t5-su-growth-r057 | eChai (secondary) | 2026 |
| S48 | Sudoku difficulty across websites | https://arxiv.org/html/2507.21137v1 | arXiv | 2025-07 |
| S51 | 2020 Gaming Trends of Older Americans | https://www.aarp.org/research/topics/technology/info-2019/2020-gaming-trends-older-americans/ | AARP | 2019 survey |
