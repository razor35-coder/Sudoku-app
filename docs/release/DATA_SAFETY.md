# Play Console beyanları — uygulamanın gerçek davranışına göre

Kaynak: kod ve derlenmiş APK'nın manifest incelemesi (Faz 1–2). Uygulamada reklam
SDK'sı, analitik, çökme raporlama veya geliştirici sunucusu **yok**. Bunlardan
biri eklenirse bu sayfa yeniden hazırlanmalı.

## İzinler (derlenmiş APK'dan)

| İzin | Kaynak | Neden |
|---|---|---|
| `INTERNET` | Billing kütüphanesi | Play satın alma iletişimi |
| `ACCESS_NETWORK_STATE` | Billing kütüphanesi | Bağlantı durumu |
| `com.android.vending.BILLING` | Billing kütüphanesi | Uygulama içi satın alma |
| `<paket>.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | AndroidX (otomatik) | Uygulamanın kendi içine özel imza izni; kullanıcıya sorulmaz |

Konum, kamera, depolama, rehber, bildirim izni yok.

## Data safety formu

**Uygulamanız gerekli kullanıcı veri türlerinden herhangi birini topluyor veya paylaşıyor mu?**

Uygulama kendisi hiçbir veriyi cihaz dışına göndermiyor. Ancak Google, Play
Billing Library kullanımını "Finansal bilgiler" kategorisinde verilere erişim
örneği olarak sayıyor. Önerilen beyan bu yüzden temkinli olanı:

| Alan | Önerilen cevap |
|---|---|
| Veri topluyor/paylaşıyor mu | **Evet** |
| Veri türü | Finansal bilgiler → **Satın alma geçmişi** |
| Toplanıyor / paylaşılıyor | Toplanıyor · Paylaşılmıyor |
| Geçici işleniyor mu | Hayır |
| Zorunlu mu | İsteğe bağlı (yalnızca Premium satın alan kullanıcı) |
| Amaç | Uygulama işlevselliği |
| Aktarımda şifreli | Evet (Google Play Billing, TLS) |
| Kullanıcı silme talebi | Hesap yok. Veriler cihazda; kaldırınca silinir. Satın alma kaydı Google hesabındadır |
| Diğer tüm veri türleri | Toplanmıyor |

Alternatif: Uygulama satın alma geçmişini sunucuya göndermediği için "veri
toplanmıyor" beyanı da savunulabilir. Karar ve sorumluluk hesap sahibindedir.
Temkinli beyan, inceleme riskini azaltır.

## Diğer "Uygulama içeriği" formları

| Form | Cevap |
|---|---|
| Gizlilik politikası | `PRIVACY_POLICY.md` yayımlanmış URL |
| Reklamlar | **Hayır**, uygulama reklam içermiyor |
| Uygulama erişimi | Tüm işlevler kısıtlamasız (giriş yok) |
| İçerik derecelendirmesi (IARC) | Bulmaca. Şiddet, cinsellik, kumar, kullanıcı etkileşimi, konum paylaşımı yok. Dijital satın alma **var** |
| Hedef kitle | 13+ veya 18+ önerilir. "Çocuklar için tasarlandı" seçilirse Aileler politikası uygulanır (ek yükümlülük) |
| Haber uygulaması / sağlık / finans / devlet | Hayır |
| Veri silme bağlantısı | Hesap oluşturma olmadığından gerekmez |

## Yedekleme notu

`android:allowBackup` varsayılan (açık). Kayıtlar Android'in otomatik
yedeğine girebilir. Bu, gizlilik politikasında belirtildi. Kapatılmak istenirse
manifestte `android:allowBackup="false"` yapılır; o zaman yeni telefona geçişte
ilerleme taşınmaz.
