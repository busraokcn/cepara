import '../models.dart';

/// Birbirine bu mesafeden (metre) yakın harcamalar aynı bölgede sayılır.
const bolgeYaricapiMetre = 200.0;

/// Bir bölgede bundan az harcama varsa risk puanı verilmez (riskPuani = null).
const enAzHarcamaSayisi = 5;

/// Konumlu harcamaları 200 m'lik bölgelere ayırır ve her bölgenin risk
/// puanını hesaplar:
///
///   risk = 100 × (0,40 × sıklık + 0,60 × bütçe oranı)
///   sıklık      = bölgedeki harcama sayısı / toplam harcama sayısı
///   bütçe oranı = bölgedeki toplam tutar / [aylikButce]
///
/// Örnek: 20 harcama, 6.000 TL bütçe, bir bölgede 8 harcama ve 2.000 TL
/// → 100 × (0,40 × 0,40 + 0,60 × 0,33) ≈ 36 (orta risk).
///
/// En riskli bölge listenin başında olur.
///
/// ŞİMDİLİK BOŞ LİSTE DÖNER. Hesap "veri/risk-servisi" dalında yazılacak.
List<Bolge> bolgeleriHesapla(List<Islem> islemler, double aylikButce) => const [];
