# Debug imzadan release imzaya geçiş

## Bugünkü durum

- `app.yml` → `app-release.apk`: **debug anahtarıyla** imzalı test APK'sı. Yan
  yükleme içindir; Play kabul etmez. CI her çalışmada yeni bir debug anahtarı
  ürettiği için ardışık APK'lar birbirinin üzerine güncellenemez.
- `release.yml` → `app-release.aab`: yükleme anahtarıyla imzalı App Bundle.
  Secrets tanımlı değilse iş, pipeline'ı runner içinde üretilen tek kullanımlık
  bir anahtarla doğrular ve paketi **yayınlamadan siler**.

## Anahtar modeli (Play App Signing)

- **Uygulama imzalama anahtarı:** Google üretir ve saklar. Kullanıcıya giden APK'ları imzalar.
- **Yükleme anahtarı (upload key):** Sizde kalır; yalnızca Play'e yüklenen AAB'yi imzalar.
  Kaybolursa Play Console'dan sıfırlanabilir. Ama bu anahtar **asla** depoya
  ya da sohbete konmaz.

## Bir kez yapılacaklar (sahip, kendi bilgisayarında)

```bash
keytool -genkeypair -v -keystore upload-keystore.jks -alias upload \
  -keyalg RSA -keysize 2048 -validity 10000
base64 -w0 upload-keystore.jks > upload-keystore.b64     # macOS: base64 -i upload-keystore.jks
```

GitHub → depo → Settings → Secrets and variables → Actions → New repository secret:

| Secret | Değer |
|---|---|
| `ANDROID_UPLOAD_KEYSTORE_BASE64` | `upload-keystore.b64` içeriği |
| `ANDROID_UPLOAD_STORE_PASSWORD` | keystore şifresi |
| `ANDROID_UPLOAD_KEY_ALIAS` | `upload` |
| `ANDROID_UPLOAD_KEY_PASSWORD` | anahtar şifresi |

`upload-keystore.jks` dosyasını ve şifreleri, depo dışında iki ayrı güvenli yerde
saklayın (ör. parola yöneticisi + şifreli yedek). `.b64` dosyasını işi bitince silin.

## Nasıl çalışır

- `android/app/build.gradle.kts`, `android/key.properties` varsa `upload` imza
  yapılandırmasını kullanır; yoksa debug anahtarına düşer. Böylece yan yükleme
  test APK'ları çalışmaya devam eder.
- `release.yml`, secrets'tan keystore'u ve `key.properties` dosyasını runner'a
  yazar (izin 600, hiçbir şey ekrana basılmaz). Ardından analiz, test ve
  `flutter build appbundle` çalışır. `jarsigner` ile imzayı doğrular, debug
  anahtarıyla imzalıysa işi kırar ve sertifikanın SHA-256 değerini özete yazar.
  Son adımda anahtar dosyalarını siler.
- `key.properties`, `*.jks` ve `*.keystore` dosyaları `.gitignore` ile dışlanmıştır.
- versionCode her çalışmada artar (`run_number + 100`; elle de verilebilir).
  versionName `pubspec.yaml` içindeki sürümdür (şu an `1.0.0`).
