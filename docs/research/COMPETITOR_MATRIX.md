# Competitor Matrix — Classic Sudoku

Status: Phase 0 · Owner: Market Research Analyst · Research date: 2026-12-11

## Özet (TR)

- Dokuz rakip; model, fiyat, zorluk sistemi, ipucu sistemi, güçlü yönler ve şikâyetler açısından karşılaştırıldı.
- Fiyatlar mağazaya ve tarihe göre değişiyor. Tablodaki fiyatlar o mağaza listesinde görülen değerlerdir, global fiyat değildir.
- Ortak zayıflık reklam deneyimi. Öğretici ipucu sistemi (Brainium, Good Sudoku) güçlü bir farklılaştırıcı.
- Bizim konumumuz: oyun sırasında asla reklam yok, adil tek seferlik ödeme, teknik tabanlı 6 seviye ve tahmin gerektirmeme garantisi, erişilebilirlik, tamamen çevrimdışı.

---

## 1. Matrix (Verified unless marked "—" = not found in our research)

> **Price caveat:** prices are what a specific storefront showed at research time. Storefront currency and date matter (an AU-store "$" is AUD). Re-check before any pricing decision.

| App (developer) | Platform | Model | Known prices (storefront) | Difficulty levels | Hints / learning | Notable strengths | Recurring complaints | Sources |
|---|---|---|---|---|---|---|---|---|
| **Sudoku.com** (Easybrain) | Android, iOS | Free, ads + IAP | "No Ads" USD 9.99 (LC store) [S4]. A third-party article says $4.99 one-time [S12]. **Conflict:** re-verify. | — (offers easy → expert/"evil" range) [S1] | — | Huge audience: ~95M Android installs, 4.6★ [S1]; 4.8★ with ~1.8M ratings on US App Store [S3]. Offline play [S1]. ~17 languages incl. TR [S4] | Developer replies to ad complaints by pointing to paid ad removal [S4] | S1,S3,S4,S12 |
| **⋆Sudoku** (Brainium) | iOS (also Android — not verified here) | Free, ads + IAP | Remove Ads $19.99 (AU store, AUD) [S5]; €12.99 (BA store) [S5b] | 5 [S5c] | Teaching hints that explain *why* [S5c]. Hints praised as educational [S20] | Clean, calming design [S5c]. Mostly muted ads praised [S21] | Too many or offensive ads [S5c][S5]. Inconsistent levels [S20]. Users ask for a timer toggle [S24] and a buy-to-remove option [S21] | S5,S5b,S5c,S20,S21,S24 |
| **Sudoku :)** (Maple Media) | iOS | Free, ads + IAP + subscriptions | Disable Ads $39.99; Premium Annual $9.99 (AU store) [S6b]. Many bundles [S6] | — | — | — | Aggregated review sentiment overwhelmingly negative; taps not registering [S7]. Accidental tap leads to ~$20 paywall [S6]. Ad banner shrank the board [S6b] | S6,S6b,S7 |
| **Good Sudoku** (Zach Gage, Jack Schlesinger) | iOS (also Apple Arcade "+" edition) | Free download + one IAP for full game | $3.99 IAP (2020 launch) [S9] | Technique-defined levels [S8] | AI hints that track the player's progress [S10]. Technique practice and tracking [S8]. Achievements for techniques [S57] | 70,000+ puzzles; busy-work-reducing tools [S8]. Critical acclaim [S9][S10] | A reviewer felt technique explanations were not thorough enough [S8] | S8,S9,S10,S57 |
| **NYT Games** (New York Times) | iOS, Android, web | Subscription bundle | ~$50/yr or ~$5/mo (2026, third-party article) [S11] | 3 (Easy/Medium/Hard) [S48] | Auto candidate fill noted [S11] | Brand, daily puzzle ritual | Cost [S11] | S11,S48 |
| **Sudoku – The Clean One** | Android | Free + IAP | up to $4.99 [S13] | 5 [S13] | Optional hints [S13] | Slick UI with light and dark modes; digit highlighting; auto-save [S13] | Advertising (removed with premium) [S13] | S13 |
| **Sudoku - No Ads & Offline** (Rubigo Games) | iOS | Subscription | Weekly $1.99, Monthly $2.99, Yearly $14.99 with 3-day trial [S14] | — | — | "No ads" and "offline" in title [S14] | — (weekly subscription pricing; see monetization) | S14 |
| **DokuDoo** (One Thum Software) | iOS | Free, no ads, one-time unlock | $4.99 one-time; 3 free daily puzzles [S15] | — | — | No ads even in the free version; senior-friendly design [S15] | — (EN/PL only [S15]) | S15 |
| **AI Factory Sudoku** | Android | Free (+ premium) | — | — | — | Listed among the best Android sudoku apps; developer considered reliable [S13] | — | S13 |

Not in the matrix but informative: a Play listing with 500K+ downloads where users praise the light ad load but note ads lengthen over time [S16]. A Learnings.ai app praised for showing ads only between rounds [S22].

### Performance data
Downloads, revenue, retention and ARPDAU for all competitors except Sudoku.com's public install count [S1] are **Unknown — to be measured**. Method: AppGoblin pages (free), a Sensor Tower / AppMagic trial, and public store rating counts as a rough proxy only.

## 2. Gap analysis & our differentiation

### Observed gaps (Verified — from reviews above)
1. **Ad trust gap.** Ads during play, ads growing over time, loud or forced-volume ads, freezing ads [S16][S17][S18][S19][S23].
2. **Pricing gap.** Ad removal ranges from about $4.99 to $39.99 [S6b][S15]. Weekly subscriptions also exist [S14][S60]. Users ask to simply buy the app [S21].
3. **Difficulty trust gap.** "Levels are inconsistent" [S20]. Sites define difficulty differently [S48]. Only Good Sudoku is explicit about techniques [S8].
4. **Accessibility.** Users with low vision praise high contrast [S19]. A shrunken board caused by ad banners is a complaint [S6b].
5. **Control gap.** Users want to hide the timer [S24] and colour cells [S21].

### Our positioning (product decisions — to validate in closed test)

| Gap | Our answer | Acceptance check |
|---|---|---|
| Ad trust | No ad ever during a puzzle, on launch or on exit. Interstitial only after a puzzle is completed, with a frequency cap. Rewarded ads are opt-in only. No banner on the game screen. Ads muted by default where the SDK allows | QA checklist and AdMob policy review (MONETIZATION_RESEARCH.md) |
| Pricing | One-time non-consumable "Remove Ads", plus an optional one-time Premium unlock. No weekly subscription | Store config review |
| Difficulty | 6 levels defined by the hardest required technique. Every puzzle has a unique solution and is solvable without guessing. Technique list visible in-app | Engine test suite and QA statistical report |
| Accessibility | High-contrast theme, large-digit mode, left-hand layout, dynamic type, colour-blind-safe highlights | Accessibility checklist; TalkBack / VoiceOver pass |
| Control | Timer hide toggle; all assists (mistake check, highlights, auto-notes) can be toggled | Settings test cases |
| Offline | 100% offline gameplay, no account, no backend | Airplane-mode test |

### Assumptions
- Players will choose a "fair ads" app over the market leader in enough numbers. **Unknown — to be measured** through closed-test feedback and post-launch D7 retention compared with internal goals.

---

## Sources (accessed 2026-12-11)

| ID | Title | URL | Publisher | Date of info |
|---|---|---|---|---|
| S1 | Sudoku.com - Classic Sudoku | https://appgoblin.info/apps/com.easybrain.sudoku.android | AppGoblin | 2026-01-09 listing |
| S3 | Sudoku.com (US) | https://apps.apple.com/us/app/-/id1193508329 | Apple | 2026 |
| S4 | Sudoku.com (LC) | https://apps.apple.com/lc/app/sudoku-com-classic-puzzle/id1193508329 | Apple | 2025 listing |
| S5 | ⋆Sudoku (AU) | https://apps.apple.com/au/app/sudoku/id418044512 | Apple | listing ©2023 |
| S5b | ⋆Sudoku (BA) | https://apps.apple.com/ba/app/sudoku/id418044512?l=hr | Apple | listing ©2023 |
| S5c | ⋆Sudoku (IE) | https://apps.apple.com/ie/app/sudoku/id418044512 | Apple | listing ©2025 |
| S6 | Sudoku :) (IL) | https://apps.apple.com/il/app/sudoku/id398990729 | Apple | 2026 |
| S6b | Sudoku :) (AU) | https://apps.apple.com/au/app/sudoku/id398990729 | Apple | 2026 |
| S7 | Sudoku :) Reviews | https://justuseapp.com/en/app/398990729/sudoku/reviews | JustUseApp | 2026-02-07 |
| S8 | Good Sudoku+ | https://apps.apple.com/app/id1551669399 | Apple | 2026 |
| S9 | Zach Gage releases Good Sudoku | https://www.imore.com/zach-gage-releases-good-sudoku-reimagined-and-fun-take-classic | iMore | 2020 |
| S10 | Good Sudoku is a Roguelike | https://medium.com/from-the-aether/good-sudoku-is-a-roguelike-11dcc2e92baa | Medium | 2020 |
| S11 | Best Sudoku apps | https://sudokupulse.pages.dev/articles/best-sudoku-apps | SudokuPulse | 2026 |
| S12 | 10 best sudoku apps no ads | https://www.nearhub.us/blog/10-best-sudoku-apps-no-ads | NearHub | 2026 |
| S13 | 10 best Sudoku apps for Android | https://www.androidauthority.com/best-sudoku-apps-games-android-97762/ | Android Authority | 2025-03-07 |
| S14 | Sudoku - No Ads & Offline | https://apps.apple.com/app/id6502922368 | Apple | ©2026 |
| S15 | DokuDoo | https://apps.apple.com/app/dokudoo/id6749788714 | Apple | ©2026 |
| S16 | Sudoku - Puzzle & Logic Games | https://play.google.com/store/apps/details?id=at.ner.Sudoku | Google Play | 2026-08-14 |
| S17 | Sudoku - Brain Puzzle Games Reviews | https://justuseapp.com/en/app/1442749804/sudoku-brain-puzzle-games/reviews | JustUseApp | 2026-05-21 |
| S18 | Sudoku Brain Puzzle Game | https://apps.apple.com/app/id1500326655 | Apple | 2026 |
| S19 | Sudoku by Staple Games Reviews | https://justuseapp.com/en/app/1561193287/sudoku-classic-puzzle-game/reviews | JustUseApp | 2026-05-04 |
| S20 | ⋆Sudoku Reviews | https://justuseapp.com/en/app/418044512/sudoku/reviews | JustUseApp | 2026-03-25 |
| S21 | ⋆Sudoku (US) | https://apps.apple.com/app/sudoku/id418044512 | Apple | 2026 |
| S22 | Sudoku (Learnings.ai) | https://apps.apple.com/app/sudoku-sudoku-cl%C3%A1sico/id1442749804?uo=4 | Apple | 2026 |
| S23 | Variant sudoku app | https://apps.apple.com/app/id1530683853 | Apple | 2026 |
| S24 | ⋆Sudoku (GB) | https://apps.apple.com/gb/app/sudoku/id418044512 | Apple | older listing |
| S48 | Sudoku difficulty across websites | https://arxiv.org/html/2507.21137v1 | arXiv | 2025-07 |
| S57 | Game Log: Good Sudoku | https://videlais.com/tag/good-sudoku/ | videlais.com | n.d. |
| S60 | Sudoku - 2018 (Valiprod) | https://apps.apple.com/ge/app/sudoku-2018/id1158937821 | Apple | listing ©2016 |
