# Paket adı değişikliği — etki analizi ve geçiş planı

Durum: **henüz değiştirilmedi.** Şu anki kimlik `com.example.sudoku`, ad "Sudoku".
Google Play `com.example.*` ile başlayan paket adlarını kabul etmez; ilk yüklemeden
önce değişmesi zorunludur. Play'e bir kez yüklendikten sonra paket adı **bir daha
değiştirilemez**.

## Kimliğin bulunduğu yerler

| Yer | Ne | Değişir mi |
|---|---|---|
| `app/android/app/build.gradle.kts` → `applicationId` | Play ve Android'deki tek gerçek kimlik | **Evet** |
| `app/android/app/src/main/AndroidManifest.xml` → `android:label` | Ana ekrandaki uygulama adı | Evet (marka adı) |
| `.github/workflows/app.yml`, `release.yml` → `APP_ID`, `APP_NAME` | iOS bundle id ve ad (CI'da uygulanır) | Evet |
| `app/android/app/build.gradle.kts` → `namespace` (`com.example.sudoku_app`) ve `MainActivity.kt` paketi | Derleme içi Kotlin/R sınıf adı | Hayır — kullanıcıya görünmez, Play'i etkilemez |
| Dart kodu (`lib/`) | Paket adına referans yok | Hayır |
| Premium ürün kimliği `premium_lifetime` (`AppConfig`) | Play Console'da uygulamanın içinde tanımlanır | Hayır — ama ürün, yeni paket adlı uygulamada oluşturulmalı |
| Kayıt anahtarları (`game.*`, `stats.v1`, `settings.v1`, `premium.owned`) | Uygulama içi | Hayır |

Tek komutla değiştirilir (karar verildikten sonra, ilk Play yüklemesinden önce):

```bash
cd app && bash tool/set_app_id.sh com.markaniz.sudoku "Marka Sudoku"
```

Betik `com.example.*` kimliğini reddeder; Android, iOS (CI) ve workflow
değerlerini aynı anda günceller.

## Kullanıcı verisi kaybolur mu?

Evet, eski kimlikle kurulu cihazlarda:

- Android her uygulamanın verisini kendi paket adının klasöründe tutar
  (`/data/data/<applicationId>/`). Yeni paket adı = **yeni, ayrı bir uygulama**.
  Eski uygulamanın kayıtları, istatistikleri ve ayarları yeni uygulamaya geçmez;
  iki uygulama yan yana kurulu kalabilir.
- Ayrıca bugüne kadarki test APK'ları, her CI çalışmasında yeniden üretilen
  rastgele bir **debug anahtarıyla** imzalandı. Farklı imzalı bir APK eskisinin
  üzerine kurulamaz; Android önce kaldırmayı ister ve bu da veriyi siler.

Etki: Uygulama henüz yayınlanmadığı için yalnızca test cihazları etkilenir. Hiçbir
gerçek kullanıcı veri kaybetmez. Test cihazındaki ilerlemeyi korumanın bir yolu
yok (dışa aktarma özelliği yok ve kapsam dışı); yeni kimliğe geçerken eski test
uygulaması kaldırılmalıdır.

Play'e geçtikten sonra: Tüm sürümler aynı paket adı ve Play App Signing
anahtarıyla dağıtılır; güncellemeler verileri **korur**.

## Geçiş sırası

1. Marka adı ve paket adı kararı (alan adınız varsa ters çevrilmiş hali,
   ör. `com.markaniz.sudoku`).
2. `tool/set_app_id.sh` → commit → CI yeşil.
3. Yükleme anahtarını oluştur ve GitHub Secrets'a ekle (`SIGNING.md`).
4. `release` workflow'u → imzalı AAB.
5. Play Console'da uygulamayı **yeni paket adıyla** oluştur, AAB'yi dahili teste yükle.
6. Test cihazından eski debug sürümünü kaldır, Play test bağlantısından kur.
