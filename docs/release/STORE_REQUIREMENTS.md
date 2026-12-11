# Store Publication Requirements & Configurable App Identity

Owner: Release Engineer · Researched 2026-12-11 · **No accounts created, no money spent.**

## Özet (TR)
- Hesap açılmadı, ödeme yapılmadı. Uygulama adı ve paket kimliği karar verilene kadar yapılandırılabilir kalıyor (§3).
- Google Play için gerekenler: 25 $ tek seferlik kayıt, kimlik doğrulama, hedef API 36, Data safety formu. Kişisel hesaplarda ayrıca 12 test kullanıcısıyla 14 günlük kapalı test zorunlu.
- Apple için gerekenler: yıllık 99 $, yaş derecelendirme anketi (yeni sorular eklendi), privacy manifest, ATT; şirket hesabında D-U-N-S numarası.
- Tarihler ve kurallar değişebilir; her kapıdan önce yeniden doğrulanmalı.

## 1. Google Play

| Requirement | Detail | Source |
|---|---|---|
| Developer registration | US$25 one-time (secondary source — confirm at sign-up) | G1 |
| Account type | Personal or Organization (organization needs a D-U-N-S number and verification) | G1, G2 |
| Closed testing (personal accounts created after 13 Nov 2023) | Closed test with ≥ 12 testers opted in continuously for ≥ 14 days before applying for production | G2 |
| Target API level | New apps and updates must target Android 16 (API 36) since 31 Aug 2026 | G3 |
| Android developer verification | Identity verification + package-name registration; Play apps register through Play Console; Play developers had to register remaining apps by 30 Sep 2026; global enforcement for all certified devices planned in 2027 | G4, G5 |
| Data safety form | Must declare ads SDK data collection (AdMob) and purchases | G6 |
| Ads | Better Ads Experiences policy (no unexpected interstitials), AdMob interstitial rules, app-ads.txt on developer website | G7, G8 |
| Payments | Digital goods via Google Play Billing; service-fee structure changed in 2026 for new installs in EEA/UK/US — re-verify tier at launch | G9 |
| Target audience | Declare adult audience (not "designed for children") unless the Families policy is deliberately adopted — decision D-05 | — |

## 2. Apple App Store

| Requirement | Detail | Source |
|---|---|---|
| Apple Developer Program | 99 USD per membership year | A1 |
| Seller identity | Individuals: legal name shown as seller. Organizations: legal entity + D-U-N-S number + website on the org domain | A2 |
| Build tooling | macOS + Xcode for signing and upload (cloud Mac CI possible; prices not researched) | — |
| Age rating questionnaire | New questions required since 31 Jan 2026; new content descriptors appear from 16 Nov 2026 and must be completed for all apps by 12 Jan 2027 | A3, A4 |
| Privacy manifest | `PrivacyInfo.xcprivacy` with required-reason API declarations; listed third-party SDKs need their own signed manifests (check AdMob/UMP SDK versions) | A5, A6 |
| App Privacy labels | Declare data collected by ads SDK; ATT prompt before tracking (UMP can present the ATT message); ads still serve without IDFA | A7 |
| Commission | Small Business Program: 15 % for developers earning ≤ US$1M/year (enrolment required) | A8 |
| In-app purchases | StoreKit 2 via `in_app_purchase`; "Restore Purchases" required for non-consumables | A9 |

## 3. Configurable app identity (until brand and ownership decisions are final)

Decisions OPEN-01 (name/brand) and OPEN-02 (account type) are not made yet. Nothing in `sudoku_core` depends on them. The Flutter app will read its identity from one file at build time:

```
config/app_identity.json            # committed example: config/app_identity.example.json
```

| Key | Used for |
|---|---|
| `displayName` | launcher label, store title draft, in-app title |
| `androidApplicationId` | Gradle `applicationId` (per-flavor suffix `.dev` for debug) |
| `iosBundleId` | Xcode `PRODUCT_BUNDLE_IDENTIFIER` via xcconfig |
| `supportEmail`, `privacyPolicyUrl` | store listings, settings screen |

Mechanism (Phase 2, Flutter Mobile + Release Engineer):
- Dart: `flutter run --dart-define-from-file=config/app_identity.json` → `String.fromEnvironment('displayName')`.
- Android: `android/app/build.gradle.kts` reads the same JSON to set `applicationId`, `resValue("string","app_name",…)`.
- iOS: a build-phase script writes `ios/Flutter/Identity.xcconfig` (`PRODUCT_BUNDLE_IDENTIFIER`, `PRODUCT_NAME`) from the JSON.
- CI fails the release job if `config/app_identity.json` is missing or still equals the example values.

Changing the identity after the first store upload is effectively impossible (the package/bundle ID is permanent), so it must be decided before Gate 3 / Gate 4.

## 4. Pre-submission checklist (both stores)
- [ ] Brand name, icon and IDs decided (OPEN-01) and trademark check done.
- [ ] Account type decided (OPEN-02); accounts created by the owner (not by agents).
- [ ] Privacy policy published (ads + purchases; no personal data collected by the app itself).
- [ ] Consent flow (UMP + ATT) tested in EEA and US.
- [ ] Ads placement audit against AdMob/Play policies.
- [ ] IAP products created; sandbox purchase + restore tested.
- [ ] Closed test 12 × 14 days completed (personal Play account).
- [ ] Store listing localised (launch locales per MARKET_RESEARCH).

## Sources (accessed 2026-12-11)
| ID | Title | URL |
|---|---|---|
| G1 | App testing requirements / Play Console help (secondary reference to the US$25 fee) | https://echai.ventures/startingup/r/app-testing-requirements-for-new-personal-developer-accounts--t5-su-growth-r057 |
| G2 | App testing requirements for new personal developer accounts | https://support.google.com/googleplay/android-developer/answer/14151465 |
| G3 | Target API level requirements for Google Play apps | https://support.google.com/googleplay/android-developer/answer/11926878 |
| G4 | Android developer verification (guide) | https://developer.android.com/developer-verification/guides |
| G5 | Android developer verification: Building a safer ecosystem together (18 Jun 2026) | https://android-developers.googleblog.com/2026/06/android-developer-verification.html |
| G6 | Play Console Data safety section | https://support.google.com/googleplay/android-developer/answer/10787469 |
| G7 | Better Ads Experiences policy FAQ | https://support.google.com/googleplay/android-developer/answer/12271244 |
| G8 | AdMob disallowed interstitial implementations | https://support.google.com/admob/answer/6201362 |
| G9 | Service fees | https://support.google.com/googleplay/android-developer/answer/112622 |
| A1 | Apple Developer Program membership details | https://developer.apple.com/programs/whats-included/ |
| A2 | Choosing a membership / enrollment | https://developer.apple.com/support/compare-memberships |
| A3 | Age Rating Updates | https://developer.apple.com/support/upcoming-requirements/requirement-20260131a |
| A4 | Upcoming: New age rating content descriptors | https://developer.apple.com/news/?id=yxkh08us |
| A5 | Adding a privacy manifest | https://developer.apple.com/documentation/bundleresources/adding-a-privacy-manifest-to-your-app-or-third-party-sdk |
| A6 | Third-party SDK requirements | https://developer.apple.com/support/third-party-SDK-requirements |
| A7 | Google Mobile Ads Flutter — IDFA / ATT | https://developers.google.com/admob/flutter/privacy/idfa |
| A8 | Apple Small Business Program announcement | https://apple.com/newsroom/2020/11/apple-announces-app-store-small-business-program |
| A9 | in_app_purchase plugin README | https://flutter.googlesource.com/mirrors/packages/+/HEAD/packages/in_app_purchase/in_app_purchase/README.md |

G6 was not re-fetched in this session — verify before use.
