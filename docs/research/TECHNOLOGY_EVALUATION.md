# Technology Evaluation

Status: Phase 0 · Owner: Software Architect · Approver: Project Director · Research date: 2026-12-11

## Özet (TR)

- Flutter (son kararlı sürüm 3.50, Dart 3.14, 11 Kasım 2026) [S29] tek kod tabanıyla Android ve iOS için uygun. Karar değişmiyor.
- Ana paketler: `google_mobile_ads` 9.x (Flutter ≥3.38.1, minSdk 24) [S31] ve resmi `in_app_purchase` (iOS'ta varsayılan StoreKit 2) [S45]. Durum yönetimi için Riverpod (mühendislik tercihi). Kalıcılık için sürümlü JSON dosyası ve shared_preferences.
- Platform zorunlulukları: Google Play'de yeni uygulamalar API 36'yı hedeflemeli [S34]. Yeni kişisel hesaplar 12 test kullanıcısıyla 14 gün kapalı test yapmalı [S39].
- Motor: bit maskeli geri izleme + MRV çözücü, insan tekniklerine dayalı zorluk derecelendirme ve karma üretim (cihazda + önceden üretilmiş paketler).
- Not: Bu ortamda Dart SDK'ya erişilemedi. Motor algoritması Python referans portuyla doğrulandı. Dart testleri ilk Flutter ortamında koşulmalı.

---

## 1. Framework

### Verified
- The current Flutter stable is **3.50**, released 11 November 2026 together with Dart 3.14 [S29]. A 3.50.1 hotfix followed on 20 November 2026 [S30].
- Flutter ships about four stable releases a year: 3.41 (Feb), 3.44 (May), 3.47 (Aug) and 3.50 (Nov) in 2026 [S29][S29b].
- The Flutter 3.41 release introduced public branch-cutoff dates for planning [S29c].

### Comparison (engineering judgement — assumptions marked)

| Option | Pros | Cons | Verdict |
|---|---|---|---|
| **Flutter (Dart)** | One codebase for both stores; pixel-identical premium UI; Dart isolates for off-UI-thread generation; official ads and IAP plugins [S31][S45] | Larger binary than native (size **to be measured**); plugin lag after OS releases (assumption) | **Chosen** (fixed decision) |
| Native (Kotlin + Swift) | Best platform fidelity | Two codebases means about twice the cost — conflicts with minimum budget | Rejected |
| React Native / KMP / Unity | Viable | No advantage for a 2D grid game; Unity adds engine overhead for a non-game-engine UI (assumption) | Rejected |

**Pinning policy:** pin to Flutter 3.50.x stable in CI. Upgrade on each quarterly stable release after a regression run.

## 2. Packages

| Concern | Choice | Verified constraints | Notes |
|---|---|---|---|
| Ads | `google_mobile_ads` ^9.x | 9.x requires Flutter ≥ 3.38.1, Dart ≥ 3.10, iOS 13+, Android minSdk 24 / compileSdk 36 [S31] | Wrap behind an `AdsService` interface; the policy rules from MONETIZATION_RESEARCH.md are enforced in one class |
| Consent | UMP through `google_mobile_ads` ConsentInformation API | UMP also handles the ATT message [S33] | Initialize ads only after `canRequestAds` |
| IAP | `in_app_purchase` (official) | Android SDK 24+, iOS 13+; StoreKit 2 is the iOS default [S45] | `PurchaseService` interface; non-consumables only |
| State mgmt | **Riverpod** | — (engineering choice) | Testable without widgets, compile-safe providers, no BuildContext coupling for engine services |
| Persistence | Versioned JSON files (`path_provider`) for games and stats; `shared_preferences` for settings | — (engineering choice) | See §3 |
| i18n | `flutter_localizations` + `intl` with ARB files | — | 12 launch locales incl. RTL (MARKET_RESEARCH.md §6) |
| Testing | `flutter_test`, `test`, `integration_test` | — | Engine is pure Dart → runs on the plain `dart test` VM |

Minimum OS targets therefore become **Android minSdk 24, iOS 13** (driven by [S31][S45]). Android targetSdk **36** (see §4).

## 3. Persistence decision (local-first)

Options considered: sqlite (`sqflite`/`drift`), Hive-like key-value stores, plain JSON files.

**Decision: atomic versioned JSON files + shared_preferences.**
- The data is small and document-shaped: one active game per difficulty level (about 2–5 KB each, including the undo stack), a statistics aggregate, and an entitlements cache. No relational queries are needed.
- Atomic write (write to temp file, then rename) gives crash safety. A `schemaVersion` field plus migration functions handles upgrades.
- This means zero native dependencies beyond `path_provider` and less maintenance risk than third-party database packages (assumption).
- Revisit if game history (per-puzzle records) grows beyond about 10k entries, which would justify `drift`.

## 4. Store / platform requirements

### Verified
- From 31 August 2026, new apps and app updates on Google Play must target **Android 16 (API 36)** or higher. An extension to 1 November 2026 could be requested [S34].
- Personal Play developer accounts created after 13 November 2023 must run a **closed test with ≥ 12 testers opted in continuously for 14 days** before applying for production access [S39].
- Secondary sources state organisation accounts are exempt from this rule, but organisations need a D-U-N-S number and verification [S40]. *Treat as unverified until confirmed in Play Console.*
- Testers must opt in through the Play testing link. Drops below 12 can stall the clock (secondary source) [S40b].
- Apple Developer Program: 99 USD per year [S41]. Organisation enrolment requires a D-U-N-S number [S41b].

### Implication
- Gate 2 (closed test) takes at least 14 calendar days. It is on the critical path and must start with the best possible build [S40b].

## 5. Puzzle engine approach

### Verified background
- HoDoKu rates puzzles by assigning each technique a difficulty level (five levels, Easy → Extreme) and a score. It filters generated puzzles against the target [S46].
- Sudoku of the Day grades by summing per-technique costs, with level averages from about 4000 (Beginner) to about 18000 (Diabolical) [S49].
- SudokuWiki (A. Stuart) documents a creation-and-grading method and moved to a new grading system on 1 October 2025 [S50][S50b].
- Pelánek showed that difficulty metrics need validation against human solving data [S47].
- Websites label difficulty inconsistently, and a cross-site "universal" rating matched site labels for 4 of 5 sites studied [S48].
- Full explainer-style rating of the hardest puzzles can take minutes (Sudoku Explainer reports) [S59].

### Design (engineering decision)
1. **Representation:** 81-cell `Uint8List` plus per-row, column and box 9-bit candidate masks. Popcount and lowest-bit via lookup tables.
2. **Solver:** iterative bitmask backtracking with **MRV** (choose the cell with the fewest candidates). It counts solutions up to a limit of 2 for the **uniqueness check**.
3. **Full-grid generation:** a seeded RNG (deterministic seeds) fills a random valid grid through randomized backtracking.
4. **Clue removal:** a symmetric (optional) random removal order. A removal is kept only if the solution stays unique.
5. **Human-technique grader (no guessing):** naked/hidden singles → locked candidates (pointing/claiming) → naked/hidden pairs/triples/quads → X-Wing, Swordfish, Jellyfish → XY-Wing, XYZ-Wing → W-Wing / simple colouring (scope decided by the Engine Engineer). The difficulty is the max technique tier plus total cost. A puzzle that is unsolvable with the implemented techniques is rejected for all levels (no-guess guarantee).
6. **Six levels:** Beginner (singles, many givens) · Easy (singles) · Medium (+locked candidates, naked pairs) · Hard (+hidden pairs/triples, naked triples) · Expert (+fish, wings) · Master (+hardest implemented tier and/or high cost). Final thresholds are calibrated empirically (QA report).
7. **Puzzle ID:** a canonical 81-char givens string → stable hash (e.g. FNV-1a 64 → base32), plus generator version and seed for reproduction.
8. **Performance monitoring:** each generation records attempts, elapsed time and solver node count, exposed through a `GenerationStats` object and debug logging.
9. **Hybrid supply:** Beginner–Hard are generated on-device in a background **isolate**. Expert/Master are hard to hit by random generation (rejection rate **to be measured**), so they ship as **pre-generated, validated packs** produced by the same engine offline, plus on-device top-up when idle.

### Validation note (honest disclosure)
The Phase 0 build environment had **no Dart SDK** (network policy blocked the SDK download). The engine algorithms were therefore validated through a **Python reference port** that mirrors the Dart implementation. The Dart unit tests are written but **must be run** in the first Flutter-capable environment (local or CI) before Gate 1 is closed.

## 6. Architecture summary (details in ARCHITECTURE.md)
- Layers: `engine/` (pure Dart, no Flutter imports) → `domain/` (game session, undo/redo, notes, timer) → `data/` (repositories, JSON storage) → `services/` (ads, IAP, analytics-free logging) → `ui/` (Riverpod + widgets).
- No backend, no account, no analytics SDK at MVP (privacy and minimum budget). Crash reporting: decide at Gate 2 (Firebase Crashlytics is free but adds an SDK; assumption).

---

## Sources (accessed 2026-12-11)

| ID | Title | URL | Publisher | Date of info |
|---|---|---|---|---|
| S29 | What's new in the docs | https://docs.flutter.dev/whats-new | Flutter | 2026-11-11 |
| S29b | Flutter SDK archive (2026 schedule) | https://docs.flutter.dev/release/archive?tab=linux | Flutter | 2026 |
| S29c | What's new in Flutter 3.41 | https://flutter.dev/blog/whats-new-in-flutter-3-41 | Flutter | 2026-02 |
| S30 | Flutter Changelog (3.50.1) | https://www.softpedia.com/progChangelog/Flutter-Changelog-218920.html | Softpedia | 2026-11-20 |
| S31 | ad_flow (google_mobile_ads 9.x requirements) | https://pub.dev/packages/ad_flow | pub.dev | 2026 |
| S33 | Flutter EU consent (UMP) | https://developers.google.cn/admob/flutter/eu-consent?hl=hi | Google | 2026 |
| S34 | Target API level requirements | https://support.google.com/googleplay/android-developer/answer/11926878?hl=en | Google Play | 2026 |
| S39 | App testing requirements for new personal accounts | https://support.google.com/googleplay/android-developer/answer/14151465?hl=en | Google Play | 2026 |
| S40 | Closed testing requirement 2026 | https://extendsclass.com/blog/?p=2302 | ExtendsClass (secondary) | 2026 |
| S40b | Google Play internal vs closed vs open testing | https://www.indiehackers.com/post/google-play-internal-vs-closed-vs-open-testing-guide-ffe63a3057 | Indie Hackers (secondary) | 2026 |
| S41 | Membership Details | https://developer.apple.com/programs/whats-included/?product=WM | Apple | 2026 |
| S41b | Choosing a Membership | https://developer.apple.com/support/compare-memberships | Apple | 2026 |
| S45 | in_app_purchase README | https://flutter.googlesource.com/mirrors/packages/+/HEAD/packages/in_app_purchase/in_app_purchase/README.md | Flutter team | 2026 |
| S46 | HoDoKu Ch.4 Creating Sudokus | https://hodoku.sourceforge.net/en/docs_cre.php | HoDoKu | n.d. |
| S47 | Difficulty Rating of Sudoku Puzzles | https://arxiv.org/abs/1403.7373v1 | arXiv (Pelánek) | 2014 |
| S48 | Sudoku difficulty across websites | https://arxiv.org/html/2507.21137v1 | arXiv | 2025-07 |
| S49 | Puzzle Difficulty Ratings | https://www.sudokuoftheday.com/difficulty | Sudoku of the Day | n.d. |
| S50 | Sudoku Creation and Grading | https://www.SudokuWiki.org/Sudoku_Creation_and_Grading.pdf | A. C. Stuart | 2007, upd. 2023 |
| S50b | Grading Puzzles | https://www.sudokuwiki.org/Print_Grading_Puzzles | SudokuWiki | 2025-10-01 |
| S59 | Problem Solving Sudoku (SE rating time) | https://www.comp.nus.edu.sg/%7Ehenz/publications/pdf/TAAI2009.pdf | NUS (Henz et al.) | 2009 |
