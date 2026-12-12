# Marka adayları — uygulama içi kullanım ve kimlik önerileri

Durum: **karar bekliyor.** Yayın kimliği değiştirilmedi (`com.example.sudoku`,
"Sudoku"). Görseller: `brand/brand_sheet.png` (üç aday yan yana),
`brand/brand_<aday>.png`, `brand/icon_contrast.png`. Görseller şu betiklerle
yeniden üretilir: `app/tool/icons/brand_mockups.py` ve `icon_contrast.py`.

## Adaylar

| | Dokuz | Ninefold | Kare |
|---|---|---|---|
| Anlam | TR "dokuz": 9 rakam, 9 kutu | EN "dokuz kat": 9 rakam ve 9 kutu | TR "kare": hücre ve kutu |
| Android adı (ana ekran) | `Dokuz` (5) | `Ninefold` (8) | `Kare` (4) |
| Play başlığı TR | Dokuz: Klasik Sudoku (20/30) | Ninefold: Klasik Sudoku (23/30) | Kare: Klasik Sudoku (19/30) |
| Play başlığı EN | Dokuz: Classic Sudoku (21/30) | Ninefold: Classic Sudoku (24/30) | Kare: Classic Sudoku (20/30) |
| Premium başlığı | Dokuz Premium | Ninefold Premium | Kare Premium |
| Paket önerisi | `com.anli.dokuz` | `com.anli.ninefold` | `com.anli.kare` |
| Güçlü yanı | Kısa; Türk kökeni hikâye taşır; simgedeki 9 hücreyle birebir | Küresel pazarda en doğal okunan; premium tını | En kısa; simgeyle aynı fikir |
| Risk | Türkçe bilmeyen kullanıcı anlamı bilmez; telaffuzu kolay | "Nine…" ile başlayan Sudoku uygulamaları var (ör. Ninekeep, NineByNine); daha az ayırt edici | Genel bir kelime; aramada ve marka tescilinde zayıf; İngilizcede anlamı yok |

Ön tarama (web araması, Aralık 2026): Üç ad için de aynı adlı bir Sudoku
uygulamasına rastlanmadı. Bu bir **marka tescili araştırması değildir**.
Karardan önce TÜRKPATENT, EUIPO ve USPTO'da sınıf 9 ve 41 için tarama yapılmalı;
Play ve App Store'da tam ad araması tekrarlanmalı.

Elenenler: "Quiet Grid" (aynı adlı bir bulmaca uygulaması yayında). "Grafit"
("Grafite Sudoku" adlı bir Android uygulaması var).

## Paket kimliği

- Öneri: `com.anli.<marka>`. Geliştiriciye bağlı olduğu için benzersiz olma
  olasılığı yüksek ve alan adı satın almayı gerektirmez. Play, alan adı
  sahipliğini zorunlu tutmaz; yalnızca benzersizlik ister.
- Bir marka alan adı alınacaksa (ör. `dokuz.app`), ters hali de kullanılabilir:
  `app.dokuz.sudoku`. Karar **ilk Play yüklemesinden önce** verilmeli; sonra
  değiştirilemez.
- Uygulanış (karar sonrası): `cd app && bash tool/set_app_id.sh com.anli.dokuz "Dokuz"`

## Markanın uygulamada göründüğü yerler

| Yer | Kaynak | Not |
|---|---|---|
| Ana ekran simge etiketi | `AndroidManifest.xml` `android:label` | `set_app_id.sh` günceller |
| Uygulama ana menüsü başlığı | `AppConfig.appName` | CI artık `--dart-define=APP_NAME` ile geçiriyor |
| Son uygulamalar ekranı | `MaterialApp.title` = `AppConfig.appName` | Aynı |
| Premium ekranı başlığı | `S.premiumTitle` = `"<ad> Premium"` | Önceden koda "Sudoku Premium" olarak sabit yazılıydı; artık addan türetiliyor |
| iOS ekran adı ve bundle id | CI `APP_NAME`, `APP_ID` | `set_app_id.sh` workflow'ları günceller |
| Gizlilik politikası, mağaza metinleri | `docs/release/*` | Karar sonrası elle |

"Günlük Sudoku", "Yeni oyun" gibi metinler oyunun türünü anlatır; markadan
bağımsızdır ve değişmez.

## Simge değerlendirmesi

Mevcut simge: koyu zemin, 3×3 açık hücre ve vurgulu orta hücre. Simgede yazı
yok, dolayısıyla üç adla da çalışır.

- **Dokuz:** En güçlü eşleşme: 9 hücre = "dokuz".
- **Ninefold:** Güçlü: dokuz hücre, "dokuz kat".
- **Kare:** İyi: hücreler kare; ama ad ile simge aynı şeyi söyler, ayırt edicilik
  düşük.

Bulunan sorun (`brand/icon_contrast.png`): Koyu duvar kağıdında simgenin koyu
zemini kayboluyor. Açık hücreler %30 opaklıkta olduğu için işaret de zayıf
kalıyor. Açık zeminli alternatif bu kez açık duvar kağıdında aynı sorunu yaşıyor.

Öneri (onay gerekir, uygulanmadı): Koyu zemin korunsun, açık hücrelerin
opaklığı %30'dan yaklaşık %55'e çıkarılsın. Ya da zemin marka mavisi `#3355CC`
yapılsın; mavi her iki duvar kağıdında da okunur. Değişiklik tek dosyada
(`generate_icons.py`) yapılır ve bütün boyutlar yeniden üretilir.
