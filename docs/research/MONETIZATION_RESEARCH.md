# Monetization Research — Free + Ads + Optional Premium

Status: Phase 0 · Owner: Monetization Engineer · Approver: Project Director · Research date: 2026-12-11

## Özet (TR)

- Model: ücretsiz oyun, AdMob reklamları ve isteğe bağlı tek seferlik "Reklamları Kaldır" ile "Premium" satın alımları. Haftalık abonelik yok.
- Geçiş reklamı (interstitial) yalnızca bulmaca tamamlandıktan sonra ve sıklık sınırıyla gösterilir. Açılışta, çıkışta ve oyun sırasında asla gösterilmez. Bu kural Google'ın politikasıyla uyumludur [S35][S36].
- AB/İngiltere için UMP rıza akışı, iOS için ATT gerekiyor. ATT reddedilse de reklam gösterilebilir, yalnızca IDFA gönderilmez [S32][S33].
- Komisyonlar: Apple küçük işletme programında %15 [S42]. Google'da ilk 1 milyon dolar için %15 kademesi var, ancak 2026'da yeni kurulumlar için yeni bir ücret yapısı geldi [S43]. Lansmanda yeniden doğrulanacak.
- Fiyat noktaları (ör. Reklamları Kaldır $4.99–$6.99) birer hipotezdir; A/B testiyle doğrulanacak.

---

## 1. Model decision

| Stream | Decision | Rationale |
|---|---|---|
| Ads (AdMob via `google_mobile_ads`) | **Yes.** Interstitial after a completed puzzle (capped); rewarded opt-in; banner optional and **never on the game screen** | Category standard [S1]; free entry for all personas |
| IAP: "Remove Ads" (non-consumable) | **Yes**, one-time | Users ask to just buy the app [S21]; one-time removal is the common pattern [S4][S5] |
| IAP: "Premium" (non-consumable) | **Yes**, one-time; includes Remove Ads plus extras (themes, advanced statistics, unlimited hints) | Fairness positioning; Good Sudoku and DokuDoo prove one-time unlocks work as a model [S9][S15] |
| Subscriptions | **No** at launch | Weekly plans ($1.99/wk [S14], €4.99/wk [S60]) are at odds with our trust positioning. Revisit only with data |
| Paid upfront | **No** | Free entry is needed for discovery in a category led by a free app [S1] |

### Why not weekly subscriptions (evidence)
- Users explicitly ask for a one-time purchase to remove ads [S21].
- Paywalls perceived as aggressive draw anger, e.g. an accidental tap leading to a ~$20 prompt [S6].
- A fair-ads, one-time-price promise is our core differentiator (COMPETITOR_MATRIX.md §2).

## 2. Ad placement rules (policy-derived — mandatory)

### Verified policy facts
- Google Play's Better Ads Experiences policy aims to prevent unexpected full-screen interstitials, typically shown while the user was trying to do something else [S35]. Google notes that users may expect ads at the end of a game level [S35].
- Rewarded ads that the user explicitly opts into are excluded from that policy [S38].
- AdMob forbids interstitials on app load and on app exit, interstitials triggered on every click, and interstitials that appear while the user is focused on a task such as playing a game [S36]. AdMob recommends preloading [S36].
- Some interstitials may delay the close button by up to 5 seconds. High-engagement video ads may delay it by up to 12 seconds [S37].
- Non-compliant placement can lead Google to disable ad serving [S37b].

### Our rules (derived)
| # | Rule |
|---|---|
| A1 | No ad of any kind while a puzzle is active (timer running or paused mid-puzzle). |
| A2 | No interstitial on cold start, on resume from background, or on exit. |
| A3 | Interstitial is eligible **only** after the completion screen, when the user taps "Next / Home". It is preloaded beforehand and skipped silently if it has not loaded. |
| A4 | Frequency cap (internal default, remote-tunable later): at most 1 interstitial per completed puzzle, at least 3 minutes between interstitials, none during the first 2 completed puzzles of a new install. **These values are assumptions to tune.** |
| A5 | Rewarded ads are opt-in only, with a clear value exchange: an extra hint, or undoing a mistake-limit game-over. Never automatic. |
| A6 | Banner: none on the game board. Optional on the home or statistics screens. Decide at Gate 3 based on measured revenue versus retention impact. |
| A7 | Request muted video starts where the SDK and format allow (`MobileAds.setAppMuted` / volume settings). Users praise muted ads and hate forced audio [S21][S18]. |
| A8 | Ad loading failures must never block navigation. |

## 3. Privacy & consent

### Verified
- Google's User Messaging Platform (UMP) SDK provides tools to request consent for personalized ads and to handle Apple's ATT [S33].
- The Google Mobile Ads SDK serves personalized ads by default. UMP does not forward consent to mediation partners [S33].
- If a user denies ATT, the app can keep requesting ads. The plugin simply omits the IDFA [S32]. The ATT prompt can be shown only once per installation [S32].

### Implementation requirements
- Flow at first launch: UMP `requestConsentInfoUpdate` → `loadAndShowConsentFormIfRequired` → ATT (iOS, through UMP's IDFA message) → initialize Mobile Ads only when `canRequestAds()` returns true. A privacy-options entry in Settings is required for revocation [S33].
- No mediation at launch, which avoids the consent-forwarding gap [S33].
- App Store privacy "nutrition label" and Play Data Safety form must declare the advertising SDK data use.

### Families / children — **Assumption to verify**
- Google Play has separate Families ads and monetization requirements for apps that target children [S38].
- **Plan:** content rating 4+ / Everyone, with the declared **target audience 18+ (adults)**, so the app is not a children-targeted app. *Verify* the exact Target Audience & Content form implications in Play Console and Apple's Kids category rules before Gate 2. Do not use child-directed imagery in store assets.

## 4. Store fees & costs

### Verified
| Item | Value | Source |
|---|---|---|
| Apple Developer Program | 99 USD per membership year | [S41] |
| Apple Small Business Program | 15% commission if proceeds ≤ $1M in the previous calendar year; standard 30% above | [S42] |
| Google Play developer registration | US$25 (one-time; cited via a secondary summary of Google's help page — re-verify on sign-up) | [S44] |
| Google Play (legacy structure) | 15% tier on first $1M annual earnings, 30% above; auto-renewing subscriptions 15% | [S43] |
| Google Play (new 2026 structure) | For **new installs** from 2026-06-30 in the EEA, UK and US, new tiers apply: e.g. 10% + billing fee on first $1M in some programs. Other markets keep the old structure until rollout | [S43][S43b] |

**Action:** fee structures are changing. Re-verify both stores' fees at Gate 3 and record the date.

## 5. Pricing hypotheses (NOT facts — A/B test)

Competitor reference points (storefront and date caveats in COMPETITOR_MATRIX.md):
Good Sudoku $3.99 (2020) [S9] · DokuDoo $4.99 [S15] · Sudoku.com No Ads USD 9.99 [S4] · Brainium Remove Ads $19.99 (AU store) [S5] · Maple Disable Ads $39.99 (AU store) [S6b].

| SKU | Type | Hypothesis price (USD tier) | Test |
|---|---|---|---|
| `remove_ads` | Non-consumable | $4.99 – $6.99 | Play price experiments after Gate 3 |
| `premium_lifetime` | Non-consumable | $7.99 – $12.99 (includes remove_ads) | Same |
| Regional pricing | — | Use store-suggested local tiers (e.g. TR, IN, BR) | Store defaults |

### Unknowns — to be measured
- eCPM, ad ARPDAU, fill rate: **Unknown** → AdMob reports after launch.
- Remove-Ads conversion rate: **Unknown** → Play Console / App Store Connect conversions per DAU.
- Retention impact of interstitial frequency: **Unknown** → staged rollout comparing cap variants.

## 6. IAP technical requirements
- Use the official `in_app_purchase` plugin. It uses StoreKit 2 by default on iOS and supports Android SDK 24+ and iOS 13+ [S45].
- A **Restore Purchases** button is required (iOS review expectation). Entitlements are cached locally (local-first) and re-validated on store sync.
- No server receipt validation at MVP (no backend, minimum budget). **Risk accepted:** local tampering on rooted devices. Revisit if revenue justifies a backend.

---

## Sources (accessed 2026-12-11)

| ID | Title | URL | Publisher | Date of info |
|---|---|---|---|---|
| S1 | Sudoku.com - Classic Sudoku | https://appgoblin.info/apps/com.easybrain.sudoku.android | AppGoblin | 2026-01-09 |
| S4 | Sudoku.com (LC) | https://apps.apple.com/lc/app/sudoku-com-classic-puzzle/id1193508329 | Apple | 2025 listing |
| S5 | ⋆Sudoku (AU) | https://apps.apple.com/au/app/sudoku/id418044512 | Apple | listing ©2023 |
| S6 | Sudoku :) (IL) | https://apps.apple.com/il/app/sudoku/id398990729 | Apple | 2026 |
| S6b | Sudoku :) (AU) | https://apps.apple.com/au/app/sudoku/id398990729 | Apple | 2026 |
| S9 | Zach Gage releases Good Sudoku | https://www.imore.com/zach-gage-releases-good-sudoku-reimagined-and-fun-take-classic | iMore | 2020 |
| S14 | Sudoku - No Ads & Offline | https://apps.apple.com/app/id6502922368 | Apple | ©2026 |
| S15 | DokuDoo | https://apps.apple.com/app/dokudoo/id6749788714 | Apple | ©2026 |
| S18 | Sudoku Brain Puzzle Game | https://apps.apple.com/app/id1500326655 | Apple | 2026 |
| S21 | ⋆Sudoku (US) | https://apps.apple.com/app/sudoku/id418044512 | Apple | 2026 |
| S32 | Flutter IDFA / ATT | https://developers.google.com/admob/flutter/privacy/idfa | Google | 2026 |
| S33 | Flutter EU consent (UMP) | https://developers.google.cn/admob/flutter/eu-consent?hl=hi | Google | 2026 |
| S35 | Understanding Better Ads Experiences policy | https://support.google.com/googleplay/android-developer/answer/12271244 | Google Play | 2026 |
| S36 | Disallowed interstitial implementations | https://support.google.com/admob/answer/6201362?hl=en | AdMob | 2026 |
| S37 | Interstitial ad guidance | https://support.google.com/admob/answer/6066980?authuser=4 | AdMob | 2026 |
| S37b | Interstitial ad guidance (enforcement) | https://support.google.com/admob/answer/6066980?authuser=47 | AdMob | 2026 |
| S38 | Ads policy (Families, Better Ads, rewarded exemption) | https://play.google.com/about/monetization-ads/ads/ad-id | Google Play | 2026 |
| S41 | Apple Developer Program — Membership Details | https://developer.apple.com/programs/whats-included/?product=WM | Apple | 2026 |
| S42 | Apple announces App Store Small Business Program | https://apple.com/newsroom/2020/11/apple-announces-app-store-small-business-program | Apple | 2020-11-18 |
| S43 | Service fees | https://support.google.com/googleplay/android-developer/answer/112622?hl=en | Google Play | 2026 |
| S43b | Changes to the service fee | https://support.google.com/googleplay/android-developer/answer/16954621?hl=en-en | Google Play | 2026 |
| S44 | App testing requirements (summary incl. US$25 fee) | https://echai.ventures/startingup/r/app-testing-requirements-for-new-personal-developer-accounts--t5-su-growth-r057 | eChai (secondary) | 2026 |
| S45 | in_app_purchase README | https://flutter.googlesource.com/mirrors/packages/+/HEAD/packages/in_app_purchase/in_app_purchase/README.md | Flutter team | 2026 |
| S60 | Sudoku - 2018 (Valiprod) | https://apps.apple.com/ge/app/sudoku-2018/id1158937821 | Apple | listing ©2016 |
