# Market Research — Classic Sudoku (Android + iOS)

Status: Phase 0 research · Owner: Market Research Analyst · Approver: Project Director
Research date: 2026-12-11 · Method: desk research (public store listings, platform documentation, review aggregators, academic papers)

## Özet (TR)

- Klasik Sudoku kategorisi olgun ve kalabalık. Lider Easybrain'in Sudoku.com uygulaması, Android'de yaklaşık 95 milyon kuruluma ve 4,6 puana sahip [S1].
- Kullanıcı yorumlarındaki en yaygın şikâyet konusu reklamlar: oyun sırasında çıkan, uzun, sesli ya da donmaya yol açan reklamlar [S16][S17][S18][S19][S23].
- Üçüncü taraf pazar büyüklüğü raporları birbiriyle çelişiyor. Bu raporlar karar girdisi olarak kullanılmayacak.
- Farklılaşma fırsatı: reklamı yalnızca doğal molalarda göstermek, adil fiyatlı tek seferlik reklam kaldırma, teknik tabanlı ve şeffaf zorluk sistemi, erişilebilirlik.
- İlk sürüm için 12 dil öneriliyor (TR dahil, AR sağdan sola). Bu bir öneridir; doğrulanması gerekiyor.

---

## 1. Category overview

### Verified (sourced)
- The category leader is Sudoku.com by Easybrain. AppGoblin reports about 95M Android installs, 2.3M ratings and a 4.6★ average, and classes the app as ad-supported with in-app purchases [S1].
- On the US App Store, Sudoku.com shows 4.8★ from roughly 1.8M ratings [S3]. Easybrain describes it as one of the most downloaded sudoku apps on the store [S3].
- Easybrain says its whole portfolio (several games, not only Sudoku) has passed 2.5B downloads [S2]. It reported 2B in November 2024 [S2].
- Mid-tier competitors exist with much smaller footprints. One example is a Google Play sudoku listing with 500K+ downloads, ads and IAP [S16].
- Sensor Tower data reported by Game World Observer puts mobile puzzle games at about $42B of revenue over 11 years (Jan 2012 – Jun 2023). The report also notes a shift toward hybrid-casual monetization [S28]. This figure covers the whole puzzle genre, not sudoku.
- Sudoku difficulty labels are not standardised. Each website defines its own levels, and the number of levels differs: NYT uses three, Sudoku.org.uk uses four [S48].

### Assumptions (unverified — to validate)
- Classic sudoku demand is evergreen, with stable rather than fast-growing search and install volume. *Validate:* Google Trends and Play Console acquisition reports after launch.
- Sudoku-specific install volume and revenue by country are **Unknown — to be measured**. Sources to use: AppGoblin per-app trends (free), a Sensor Tower / AppMagic trial, and later our own Play Console / App Store Connect data.

## 2. Market size — explicitly NOT used for decisions

Third-party reports disagree on scope and value:

| Report | Scope | Figure | Source |
|---|---|---|---|
| Marketintelo | Puzzle games (all platforms) | $18.6B (2025) | [S25] |
| Coherent Market Insights | *Online* puzzle games | $19.19B (2026 est.) | [S26] |
| Grand View Research | Games **and physical puzzles** | $22.5B (2025) | [S27] |

These reports define their markets differently. Some include physical products, and their methodologies are paywalled. None isolates digital classic sudoku. **Decision:** none of these figures feeds the investment decision. The business case is instead built on: (a) near-zero fixed cost (see INVESTMENT_DECISION.md); (b) evidence that the category leader has a very large audience [S1][S3]; (c) recurring, documented user pain we can address (Section 3).

## 3. User reviews — recurring complaints & praise

### Verified (sourced; individual reviews, so qualitative)

| Theme | Evidence |
|---|---|
| Ads grow longer and more frequent over time | A Play reviewer says ad length increases the longer you play [S16]. A variant-sudoku reviewer describes ad frequency jumping overnight and calls it deceptive [S23]. |
| Ads during play / blocking play | Reviewers say ads make the app unusable [S19]. One reviewer thanks a developer for showing ads only before and after a round, never during [S22]. |
| Loud / forced-audio ads | A reviewer reports ads that force full volume [S18]. A Brainium reviewer praises ads that are muted by default [S21]. |
| Stability caused by ads | A review aggregator lists an offensive ad that froze the app [S17]. |
| Overpriced ad removal | A Maple Media reviewer says one accidental tap led to a ~$20 ad-removal prompt [S6]. |
| Input/touch reliability | An aggregator's summary of Maple Media's "Sudoku :)" reviews is overwhelmingly negative, citing unregistered taps [S7]. |
| Inconsistent difficulty | Brainium reviews mention levels that feel inconsistent [S20]. |
| Wanted controls | Users ask for: turning off the timer [S24]; buying the app outright to remove ads [S21]; cell colouring [S21]. |
| Praised | Educational hints (Brainium) [S20]; high-contrast digits for low vision [S19]; auto-removal of notes and unlimited undo [S22]; ad-light experience [S16]. |

### Assumptions
- How often each complaint appears across the whole review corpus is **Unknown — to be measured**. Method: sample ≥300 recent 1–3★ reviews per top-5 competitor and code them by theme before Gate 3 (see INVESTMENT_DECISION.md).

## 4. Difficulty systems in the market

### Verified
- Good Sudoku states exactly which solving techniques each difficulty level requires, and offers technique practice [S8].
- HoDoKu gives each technique a level (Easy, Medium, Hard, Unfair, Extreme) and a numeric score. When generating for a target level, it discards puzzles whose score is too low [S46].
- Sudoku of the Day assigns a cost to each technique and reports average scores per level. The averages run from about 4000 (Beginner) to about 18000 (Diabolical) [S49].
- Academic work finds that most difficulty metrics are ad-hoc. Pelánek evaluated them against human solving-time data on more than 1,700 puzzles [S47].

### Implication (design decision, not a fact)
- We grade each puzzle by the hardest human technique it requires (no guessing) and by the total technique cost. We publish the technique list per level inside the app. Six levels: Beginner, Easy, Medium, Hard, Expert, Master.

## 5. App Store Optimisation (ASO)

### Verified
- Competitors use titles that put "Sudoku" first and add a qualifier: "Sudoku.com - Classic Sudoku" on Google Play [S1]; "Sudoku.com - Number Games" on the App Store [S3]; "Sudoku - No Ads & Offline" [S14].
- Some competitors lead with "no ads" and "offline" positioning [S14][S15].
- App size varies widely. Sudoku.com lists about 182 MB on one third-party store [S55]. A Brainium storefront lists 1.2 GB [S5].

### Proposal (assumptions to test with store listing experiments)
- Title pattern: `<Brand>: Classic Sudoku` (≤30 chars). Subtitle / short description should stress *fair ads*, *offline* and *6 difficulty levels*.
- Primary keywords (hypothesis): sudoku, classic sudoku, sudoku offline, sudoku free, number puzzle, logic puzzle, brain game. Measure keyword ranks in Play Console and App Store Connect.
- Screenshots: a clean board in light and dark themes, the notes system, the technique-based difficulty explainer, an accessibility highlight, and a "no ads during play" promise.
- Keep the install size small (target < 30 MB Android download — internal goal, to be measured) as a differentiator against large competitors [S5][S55].
- Use Google Play store listing experiments (A/B) for icon and first screenshot after Gate 3.

## 6. Localization

### Verified
- Sudoku.com's App Store listing names about 17 languages, Turkish among them [S4].
- Learnings.ai's sudoku listing covers a broad language set that includes Turkish, Urdu and Vietnamese [S22].

### Proposal (assumption — validate with Play Console country install data)
Launch locales (12): **EN, TR, ES, PT-BR, DE, FR, IT, RU, JA, KO, ZH-Hans, AR (RTL)**.
- Rationale: these cover the major app-store languages, plus the director's home market (TR). AR forces RTL layout to be correct from day one, which avoids an expensive retrofit later.
- Sudoku itself has very little text. The localization cost is UI strings, store listings and technique names.
- Technique names (e.g. "Hidden Single") need a glossary per language. Check them against established local sudoku terminology before release.
- Numerals stay Western Arabic (1–9) in every locale for the grid. This is a design decision to verify with AR users in the closed test.

## 7. Key conclusions for the product

1. Do not compete on content volume. Generation is unlimited and free for everyone. Compete on **experience trust**: ads never interrupt a puzzle.
2. Make difficulty **explainable** (technique-based) and **consistent** (validated grader). This answers the "levels are inconsistent" complaint [S20].
3. Ship accessibility as a headline feature (contrast, large digits, left-hand mode). This answers the low-vision praise and complaints [S19].
4. Offer a fair **one-time** ad removal. Avoid weekly subscriptions (see MONETIZATION_RESEARCH.md).

---

## Sources (accessed 2026-12-11)

| ID | Title | URL | Publisher | Date of info |
|---|---|---|---|---|
| S1 | Sudoku.com - Classic Sudoku (app analytics) | https://appgoblin.info/apps/com.easybrain.sudoku.android | AppGoblin | Listing updated 2026-01-09 |
| S2 | Easybrain news | https://easybrain.com/news | Easybrain | 2024-11-14 / 2026 |
| S3 | Sudoku.com - Number Games (US) | https://apps.apple.com/us/app/-/id1193508329 | Apple App Store | 2026 |
| S4 | Sudoku.com (LC storefront) | https://apps.apple.com/lc/app/sudoku-com-classic-puzzle/id1193508329 | Apple App Store | ©2017-2025 listing |
| S5 | ⋆Sudoku by Brainium (AU) | https://apps.apple.com/au/app/sudoku/id418044512 | Apple App Store | listing ©2011-2023 |
| S6 | Sudoku :) by Maple Media (IL) | https://apps.apple.com/il/app/sudoku/id398990729 | Apple App Store | 2026 |
| S7 | Sudoku :) Reviews | https://justuseapp.com/en/app/398990729/sudoku/reviews | JustUseApp | 2026-02-07 |
| S8 | Good Sudoku+ | https://apps.apple.com/app/id1551669399 | Apple App Store | 2026 |
| S14 | Sudoku - No Ads & Offline (Rubigo) | https://apps.apple.com/app/id6502922368 | Apple App Store | ©2026 |
| S15 | DokuDoo | https://apps.apple.com/app/dokudoo/id6749788714 | Apple App Store | ©2026 |
| S16 | Sudoku - Puzzle & Logic Games | https://play.google.com/store/apps/details?id=at.ner.Sudoku | Google Play | updated 2026-08-14 |
| S17 | Sudoku - Brain Puzzle Games Reviews | https://justuseapp.com/en/app/1442749804/sudoku-brain-puzzle-games/reviews | JustUseApp | 2026-05-21 |
| S18 | Sudoku Brain Puzzle Game | https://apps.apple.com/app/id1500326655 | Apple App Store | 2026 |
| S19 | Sudoku by Staple Games Reviews | https://justuseapp.com/en/app/1561193287/sudoku-classic-puzzle-game/reviews | JustUseApp | 2026-05-04 |
| S20 | ⋆Sudoku Reviews (Brainium) | https://justuseapp.com/en/app/418044512/sudoku/reviews | JustUseApp | 2026-03-25 |
| S21 | ⋆Sudoku (Brainium, US) | https://apps.apple.com/app/sudoku/id418044512 | Apple App Store | 2026 |
| S22 | Sudoku - Brain Puzzle Games (Learnings.ai) | https://apps.apple.com/app/sudoku-sudoku-cl%C3%A1sico/id1442749804?uo=4 | Apple App Store | 2026 |
| S23 | Variant sudoku app | https://apps.apple.com/app/id1530683853 | Apple App Store | 2026 |
| S24 | ⋆Sudoku (Brainium, GB) | https://apps.apple.com/gb/app/sudoku/id418044512 | Apple App Store | older listing |
| S25 | Puzzle Games Market Research Report 2034 | https://marketintelo.com/report/puzzle-games-market | Marketintelo | 2025 base year |
| S26 | Global Online Puzzle Games Market | https://www.coherentmarketinsights.com/blog/information-and-communication-technology/global-online-puzzle-games-market-trends-and-forecast-3241 | Coherent Market Insights | 2026-11-20 |
| S27 | Games And Puzzles Market | https://www.grandviewresearch.com/industry-analysis/games-puzzles-market | Grand View Research | 2025 |
| S28 | Puzzle games mobile $42B (Sensor Tower) | https://gameworldobserver.com/2023/09/08/puzzle-games-mobile-42-billion-revenue-sensor-tower-report | Game World Observer | 2023-09-08 |
| S46 | HoDoKu Ch.4 Creating Sudokus | https://hodoku.sourceforge.net/en/docs_cre.php | HoDoKu | n.d. |
| S47 | Difficulty Rating of Sudoku Puzzles | https://arxiv.org/abs/1403.7373v1 | arXiv (Pelánek) | 2014-03-28 |
| S48 | Sudoku difficulty across websites | https://arxiv.org/html/2507.21137v1 | arXiv | 2025-07 |
| S49 | Puzzle Difficulty Ratings | https://www.sudokuoftheday.com/difficulty | Sudoku of the Day | n.d. |
| S55 | Sudoku.com (CafeBazaar listing) | https://cafebazaar.ir/app/com.easybrain.sudoku.android?l=en | CafeBazaar | 2026-07-02 |
