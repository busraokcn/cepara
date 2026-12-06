# cepara

**Destek finans uygulaması — kişisel harcama tetikleyici haritası.**

Flutter projesi: `src/cepara`

## Çalıştırma

```bash
cd src/cepara
flutter pub get
flutter run -d chrome   # veya -d edge, ya da açık bir emülatör / bağlı bir Android telefon
flutter test            # testleri çalıştır
```

> Flutter komutları yalnızca `src/cepara` klasöründe çalışır. Deponun ana klasöründe
> çalıştırırsan `No pubspec.yaml file found` hatası alırsın. Git komutları ise iki yerde de çalışır.

İlk açılışta ad ve gelir tipi sorulur. "Örnek veri yükle" açık kalırsa uygulama dolu gelir.

## Modüller

| Defterdeki madde | Nerede | Durum |
|---|---|---|
| Yenilikçi, kişiselleştirilebilir arayüz (sabit / düzensiz gelir) | Karşılama ekranı, Ayarlar, Özet | Çalışıyor |
| Birikim arayüzü (döviz) | Birikim sekmesi | Çalışıyor (kurlar elle girilir) |
| Gelir-gider takibi | Gelir-Gider sekmesi | Çalışıyor |
| Finansal tamagotchi (oyunlaştırma) | Cepi sekmesi | Çalışıyor |
| Kişisel harcama tetikleyici haritası | Daha fazla → Harita | Çalışıyor |
| Fiş okuma (OCR) + uyarı | Gelir-Gider → tarama simgesi | Metin çözümleme çalışıyor; kamera ile okuma eklenecek |
| Konum tabanlı uyarı | Harita ekranı | Konum elle seçiliyor; GPS eklenecek |
| İstek listesi takibi | Daha fazla → İstek listesi | Çalışıyor (48 saat kuralı) |
| SMS okuma | Gelir-Gider → SMS simgesi | SMS yapıştırılınca çalışıyor; otomatik okuma eklenecek |
| Katılım bankacılığı: kredi onay durumu, murabaha finansman | Daha fazla → Katılım bankacılığı | Hesaplama ve başvuru takibi çalışıyor; banka kararı simülasyon |
| KKB puanı sorgulama | Katılım → Kredi notu | Uygulama verisinden tahmini not; resmi sorgu yok |
| Yapay zekâ: uyarı sistemi + akıllı asistan | Özet (uyarılar), Daha fazla → Asistan | Kural tabanlı; gerçek yapay zekâ modeli eklenecek |

## Kod yapısı

```
src/cepara/lib/
  main.dart              uygulama, alt menü, karşılama ekranı
  models.dart            veri tipleri (İşlem, Birikim hedefi, İstek, Başvuru, Profil)
  app_state.dart         tüm veriler + hesaplar, telefona kaydetme
  ui_ortak.dart          para biçimi, ortak kart, yardımcılar
  services/
    metin_ayristirici.dart   fiş ve SMS metninden tutar/kategori çıkarma
    katilim.dart             murabaha hesabı, tahmini kredi notu, başvuru değerlendirme
    asistan.dart             akıllı uyarılar, asistan cevapları, tetikleyici analizi
  screens/                   her ekran ayrı dosyada
```

Veriler yalnızca telefonda saklanır (`shared_preferences`), internet gerekmez.
