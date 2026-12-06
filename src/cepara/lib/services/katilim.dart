// Katılım bankacılığı hesapları.
//
// Katılım bankacılığında faiz yoktur. Finansman genelde "murabaha" ile yapılır:
// banka ürünü satın alır, üzerine baştan belli ve sabit bir kâr payı ekleyip
// müşteriye taksitle satar. Toplam borç sözleşmede sabitlenir, sonradan artmaz.

import '../app_state.dart';
import '../models.dart';

class MurabahaSonucu {
  final double maliyet; // Ürünün bedeli
  final double toplamKar; // Bankanın sabit kâr payı
  final double toplamBorc;
  final double aylikTaksit;

  const MurabahaSonucu(
      this.maliyet, this.toplamKar, this.toplamBorc, this.aylikTaksit);
}

MurabahaSonucu murabahaHesapla({
  required double tutar,
  required int vadeAy,
  required double aylikKarOrani, // yüzde
}) {
  final kar = tutar * aylikKarOrani / 100 * vadeAy;
  final borc = tutar + kar;
  return MurabahaSonucu(tutar, kar, borc, vadeAy == 0 ? 0 : borc / vadeAy);
}

/// Uygulamadaki verilere göre TAHMİNİ kredi notu (1-1900 arası, KKB ölçeği).
///
/// Gerçek KKB / Findeks notu yalnızca resmi kurum entegrasyonuyla ve
/// kullanıcının açık onayıyla sorgulanabilir. Bu fonksiyon yalnızca
/// "notunu etkileyen davranışların" bir tahminini verir.
class NotTahmini {
  final int puan;
  final String seviye;
  final List<String> etkenler;
  const NotTahmini(this.puan, this.seviye, this.etkenler);
}

NotTahmini krediNotuTahminEt(CeparaDurum d) {
  var puan = 1100.0;
  final etkenler = <String>[];

  final gelir = d.profil.gelirTipi == GelirTipi.sabit
      ? d.profil.aylikGelir
      : d.son3AyOrtalamaGelir;

  if (d.profil.gelirTipi == GelirTipi.sabit) {
    puan += 100;
    etkenler.add('+ Düzenli (sabit) gelir notunu olumlu etkiler.');
  } else {
    etkenler.add('• Düzensiz gelir: gelirini düzenli kaydetmek güven verir.');
  }

  if (d.etkinButce > 0) {
    if (d.butceKullanimi <= 0.8) {
      puan += 150;
      etkenler.add('+ Bütçeni aşmıyorsun.');
    } else if (d.butceKullanimi > 1) {
      puan -= 150;
      etkenler.add('− Bu ay bütçeni aştın.');
    }
  }

  if (gelir > 0) {
    final taksitOrani = d.aylikTaksitYuku / gelir;
    if (taksitOrani == 0) {
      puan += 50;
    } else if (taksitOrani < 0.3) {
      puan += 100;
      etkenler.add('+ Taksit yükün gelirinin %30\'undan az.');
    } else {
      puan -= 200;
      etkenler.add('− Taksit yükün gelirine göre yüksek.');
    }
  }

  if (d.toplamBirikimTl > 0) {
    puan += 100;
    etkenler.add('+ Birikimin var.');
  }

  final reddedilen =
      d.basvurular.where((b) => b.durum == BasvuruDurumu.reddedildi).length;
  if (reddedilen > 0) {
    puan -= 50.0 * reddedilen;
    etkenler.add('− Kısa sürede çok başvuru notu düşürebilir.');
  }

  final p = puan.clamp(1, 1900).round();
  final seviye = p >= 1500
      ? 'Çok iyi'
      : p >= 1200
          ? 'İyi'
          : p >= 900
              ? 'Orta'
              : 'Riskli';
  return NotTahmini(p, seviye, etkenler);
}

/// Başvuruyu ön değerlendirir. Gerçek uygulamada bu karar bankadan gelir.
KrediBasvurusu basvuruDegerlendir(CeparaDurum d, KrediBasvurusu b) {
  final h = murabahaHesapla(
      tutar: b.tutar, vadeAy: b.vadeAy, aylikKarOrani: b.aylikKarOrani);
  final gelir = d.profil.gelirTipi == GelirTipi.sabit
      ? d.profil.aylikGelir
      : d.son3AyOrtalamaGelir;
  final not = krediNotuTahminEt(d).puan;

  if (gelir <= 0) {
    return b.copyWith(
        durum: BasvuruDurumu.reddedildi,
        aciklama: 'Gelir bilgisi yok. Ayarlar\'dan aylık gelirini gir.');
  }
  final oran = (d.aylikTaksitYuku + h.aylikTaksit) / gelir;
  if (oran > 0.5) {
    return b.copyWith(
        durum: BasvuruDurumu.reddedildi,
        aciklama:
            'Toplam taksitler gelirinin %${(oran * 100).round()}\'i olur (sınır %50). Vadeyi uzat ya da tutarı düşür.');
  }
  if (not < 900) {
    return b.copyWith(
        durum: BasvuruDurumu.reddedildi,
        aciklama: 'Tahmini kredi notu düşük ($not).');
  }
  return b.copyWith(
      durum: BasvuruDurumu.onaylandi,
      aciklama:
          'Ön onay verildi. Aylık taksit gelirinin %${(h.aylikTaksit / gelir * 100).round()}\'i.');
}
