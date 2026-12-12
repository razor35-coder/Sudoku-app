# Premium (Google Play Billing) test planı

## Entegrasyonun durumu

- Ödeme Google'ın resmi `in_app_purchase` paketiyle yapılıyor (Play Billing
  Library); görsel bir buton değil.
- Ürün: **tek seferlik (non-consumable)**, kimliği `premium_lifetime`. Derlemede
  `--dart-define=PREMIUM_PRODUCT_ID=...` ile değiştirilebilir.
- Satın alma onaylanınca Premium cihazda kaydedilir (`premium.owned`) ve
  `completePurchase` ile satın alma onaylanır (acknowledge). Play, 3 gün içinde
  onaylanmayan satın almaları iade eder.
- Android'de açılışta satın alımlar sessizce geri yüklenir.
- Birim testlerle kapsanan durumlar (`app/test/audit_test.dart`): satın alma,
  bekleyen ödeme, iptal, hata, başka ürün, geri yükleme, mağaza yok, ürün yok,
  satın alma başlatılamaması, yeniden açılışta korunma; ücretsiz kullanıcıda
  bulmaca başına 3 ipucu, Premium'da sınırsız.
- Bilinen sınırlar: Sunucu tarafı doğrulama yok. İade ya da geri çekilen satın
  alma, cihazdaki Premium'u otomatik kapatmaz.

## Play Console'da gereken kurulum (sahip)

1. Geliştirici hesabı ve **ödeme profili** (merchant). Ücretli ürün oluşturmak
   için gerekir.
2. Uygulamayı **kesin paket adıyla** oluştur. İmzalı AAB'yi **Dahili test**
   kanalına yükle. Billing izni ancak bir AAB yüklendikten sonra ürün oluşturmaya
   izin verir.
3. Para kazanma → Ürünler → Uygulama içi ürünler → Ürün oluştur:
   - Ürün kimliği: `premium_lifetime` (değiştirilemez)
   - Ad/açıklama: TR + EN
   - Fiyat: Seçilen fiyat; ülke fiyatlarını Play hesaplar
   - Durum: **Etkin**
4. Ayarlar → **Lisans testi**: Test Google hesaplarını ekle. Bu hesaplar test
   ödeme yöntemlerini görür, gerçek para çekilmez.
5. Dahili test kanalına aynı hesapları test kullanıcısı olarak ekle. Uygulamayı
   **Play'deki test bağlantısından** kur. Yan yüklenen APK'da Premium ekranı
   "Mağaza kullanılamıyor" gösterir; bu beklenen davranıştır.

## Cihazda test senaryoları (lisans test hesabı ile)

| # | Senaryo | Beklenen |
|---|---|---|
| 1 | Premium → Satın al → "Test kartı, her zaman onaylanır" | Premium açılır, ipucu sınırı kalkar |
| 2 | Uygulamayı kapat/aç | Premium korunur |
| 3 | Uygulamayı kaldır → yeniden kur | Açılışta Premium kendiliğinden geri gelir |
| 4 | Ayrı cihaz, aynı hesap → Geri yükle | Premium açılır |
| 5 | Satın alma ekranında geri tuşu | Premium açılmaz, hata gösterilmez |
| 6 | "Test kartı, her zaman reddedilir" | Hata mesajı, Premium açılmaz |
| 7 | "Yavaş test kartı" (beklemede) | "Ödemen bekleniyor" mesajı; onaylanınca Premium açılır |
| 8 | Ücretsiz hesapta 3 ipucu sonrası | Sınır penceresi → Premium ekranı |
| 9 | Play Console → Siparişler → test siparişini iade et | Bilinen sınır: cihazdaki Premium açık kalır |
| 10 | Uçak modu → Premium ekranı | "Mağaza kullanılamıyor", çökme yok; Premium sahibi için ipuçları çalışır |

Her senaryonun sonucu (cihaz, Android sürümü, tarih) kaydedilmeden "test edildi"
denmez.
