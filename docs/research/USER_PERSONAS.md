# User Personas — Classic Sudoku

Status: Phase 0 · Owner: Product Manager + Market Research Analyst · Research date: 2026-12-11

## Özet (TR)

- Dört persona: Günlük rahatlayan (50+), Yolda oynayan (casual), Gelişmek isteyen (öğrenen) ve Uzman çözücü.
- 50+ yaş grubunun mobil bulmaca oyunlarına ilgisi AARP verisiyle destekleniyor [S51]. Kişisel ayrıntılar varsayımdır.
- Her persona için "yapılacak iş" (JTBD) ve olmazsa olmaz özellikler tanımlandı.
- Tüm personalar kapalı testte (12 test kullanıcısı, 14 gün) doğrulanacak.

---

## 1. Evidence base

### Verified (sourced)
- AARP's survey (fieldwork June 2019, n = 3,737 adults aged 50+) found 44% of Americans 50+ play video games at least monthly, up from 38% in 2016 [S51][S51b]. Women lead the trend [S51].
- Among those 50+ gamers, 73% play on smartphones or tablets [S51]. Most play for fun. 57% find gaming reduces stress, and staying mentally sharp becomes a bigger motive with age [S51].
- The same AARP research says older adults favour classic puzzle, logic, card and tile games. It reports that 92% of their play time is solo [S51c].
- Pew (2017) reports roughly a quarter of Americans 65+ play video games at least sometimes. Strategy and puzzle games rank among the most popular types [S52].
- A laboratory study found puzzle and intellectually stimulating games were the most interesting to older adults in its sample [S58].
- A York MSc study found adults 65+ engage with mobile puzzle and word games but often do not consider them "video games" [S59].
- A Sudoku-Guru self-published survey (9,470 respondents) asked players about perceived cognitive effects. It is self-reported and from a vendor; use it as directional only [S53].
- From reviews: low-vision users value high contrast [S19]; some users dislike playing against a clock [S24]; learners value hints that teach [S20].

### Assumptions (unverified — to validate)
- Age, gender and country mix of *our* players: **Unknown — to be measured** (Play Console demographics, opt-in in-app survey).
- Persona proportions are hypotheses. They will be revised after closed-test interviews (target: ≥ 8 short interviews, internal goal).

---

## 2. Personas

### P1 — "Daily Relaxer" (50+)
*Grounded in:* [S51][S51c][S52][S58][S19]. *Assumed details:* name, routine, device.

- **Profile (assumption):** Ayşe, 62, retired teacher. Plays 2–3 puzzles each evening on a mid-range Android phone with the font size increased.
- **Jobs-to-be-done:** unwind after the day; keep the mind sharp; enjoy a small sense of accomplishment without stress.
- **Pains:** ads that interrupt or blast sound [S18]; small digits; accidental taps that open paywalls [S6].
- **Must-haves:** large-digit mode and high contrast; no ads mid-puzzle; auto-save and resume; mistake highlighting that can be toggled; Easy/Medium levels; a simple home screen with a "Continue" button.
- **Success signal (internal goal):** completes ≥ 1 puzzle per day across a 7-day window in closed test.

### P2 — "Commuter Casual" (25–45)
*Grounded in:* mobile-first play [S51]; ad-length complaints [S16]. *Assumed:* age range, context.

- **Profile (assumption):** Mert, 34, takes the metro. Has 5–15 minute sessions, often offline in tunnels.
- **JTBD:** fill short idle moments; pause instantly and resume later.
- **Pains:** game state lost; long ads at the start of a session; needing a connection.
- **Must-haves:** instant pause and resume (state persisted on every move); full offline play; fast cold start; one-handed play; a timer that pauses automatically when the app is backgrounded.

### P3 — "Skill Builder" (learner)
*Grounded in:* Good Sudoku and Brainium teaching hints [S8][S10][S20]; inconsistent difficulty complaints [S20].

- **Profile (assumption):** Elena, 28. Knows the rules and wants to move from Medium to Hard.
- **JTBD:** understand *why* a move works; progress through difficulty fairly.
- **Pains:** hints that only reveal the answer; levels that feel random.
- **Must-haves:** technique-labelled difficulty; hints that name the technique and highlight the cells involved (post-MVP target); statistics per level; auto-notes as a toggle.

### P4 — "Expert Solver"
*Grounded in:* HoDoKu / SE advanced-technique ecosystem [S46][S59b]; requests for colouring tools [S21].

- **Profile (assumption):** Kenji, 41, solves Expert puzzles daily and times himself.
- **JTBD:** get hard, fair, unique-solution puzzles; track best times.
- **Pains:** "hard" puzzles that need guessing; puzzles that are actually easy; assists that cannot be switched off.
- **Must-haves:** Expert and Master levels with a no-guess guarantee; an option to disable all assists (mistake check, highlighting); notes-heavy input efficiency; best and average time per level; cell colouring (post-MVP candidate).

---

## 3. Feature priority by persona (product hypothesis)

| Feature | P1 | P2 | P3 | P4 |
|---|---|---|---|---|
| No ads during play | ●●● | ●●● | ●● | ●●● |
| Auto-save / resume | ●●● | ●●● | ●● | ●● |
| Large digits / high contrast | ●●● | ● | ● | ● |
| Offline | ●● | ●●● | ●● | ●● |
| Technique-based difficulty | ● | ● | ●●● | ●●● |
| Toggleable assists | ●● | ● | ●● | ●●● |
| Statistics / best times | ● | ● | ●● | ●●● |
| Timer hide | ●● | ● | ● | — |

(●●● critical · ●● important · ● nice to have — assumption)

## 4. Validation plan
- Closed test (required anyway for new personal Play accounts: 12 testers × 14 days [S39]). Recruit at least 3 testers per persona (internal goal).
- Short exit questionnaire: which persona fits you best, top 3 features, ad tolerance.

---

## Sources (accessed 2026-12-11)

| ID | Title | URL | Publisher | Date of info |
|---|---|---|---|---|
| S6 | Sudoku :) (IL) | https://apps.apple.com/il/app/sudoku/id398990729 | Apple | 2026 |
| S8 | Good Sudoku+ | https://apps.apple.com/app/id1551669399 | Apple | 2026 |
| S10 | Good Sudoku is a Roguelike | https://medium.com/from-the-aether/good-sudoku-is-a-roguelike-11dcc2e92baa | Medium | 2020 |
| S16 | Sudoku - Puzzle & Logic Games | https://play.google.com/store/apps/details?id=at.ner.Sudoku | Google Play | 2026 |
| S18 | Sudoku Brain Puzzle Game | https://apps.apple.com/app/id1500326655 | Apple | 2026 |
| S19 | Sudoku by Staple Games Reviews | https://justuseapp.com/en/app/1561193287/sudoku-classic-puzzle-game/reviews | JustUseApp | 2026-05-04 |
| S20 | ⋆Sudoku Reviews | https://justuseapp.com/en/app/418044512/sudoku/reviews | JustUseApp | 2026-03-25 |
| S21 | ⋆Sudoku (US) | https://apps.apple.com/app/sudoku/id418044512 | Apple | 2026 |
| S24 | ⋆Sudoku (GB) | https://apps.apple.com/gb/app/sudoku/id418044512 | Apple | older listing |
| S39 | App testing requirements for new personal developer accounts | https://support.google.com/googleplay/android-developer/answer/14151465?hl=en | Google | 2026 |
| S46 | HoDoKu Ch.4 | https://hodoku.sourceforge.net/en/docs_cre.php | HoDoKu | n.d. |
| S51 | 2020 Gaming Trends of Older Americans | https://www.aarp.org/research/topics/technology/info-2019/2020-gaming-trends-older-americans/ | AARP | survey 2019-06 |
| S51b | AARP survey methodology | https://www.aarp.org/2020gamingtrends | AARP | 2019-06 |
| S51c | AARP gaming trends (PRI) | https://www.aarp.org/pri/topics/technology/internet-media-devices/2020-gaming-trends-older-americans/ | AARP | 2019 |
| S52 | Younger men play video games, but so do… | https://www.pewresearch.org/fact-tank/2017/09/11/younger-men-play-video-games-but-so-do-a-diverse-group-of-other-americans/ | Pew Research Center | 2017-09-11 |
| S53 | Sudoku Guru 2026 Report | https://sudoku-guru.com/info/research-2026 | Sudoku-Guru | 2026 |
| S58 | Older adults' game preferences | https://pmc.ncbi.nlm.nih.gov/articles/PMC5637547 | PMC / NIH | 2017 |
| S59 | Exploring older adults' engagement with video games | https://etheses.whiterose.ac.uk/id/eprint/36858/1/Kruger_206022305_ThesisREVISED.pdf | University of York | 2024-12 |
| S59b | Sudoku Explainer wiki | https://sourceforge.net/p/sudoku-explainer/wiki | SourceForge | n.d. |
