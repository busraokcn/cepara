// Akıllı asistan ve uyarı sistemi.
//
// Şu an kural tabanlı çalışır (internet ve API anahtarı gerekmez).
// İleride gerçek bir yapay zekâ modeline (ör. Claude API) bağlanabilir;
// bunun için API anahtarı uygulamaya değil, ayrı bir sunucuya konmalıdır.

import '../app_state.dart';
import '../models.dart';
import '../ui_ortak.dart';

enum UyariSeviyesi { bilgi, dikkat, tehlike }

class Uyari {
  final UyariSeviyesi seviye;
  final String mesaj;
  const Uyari(this.seviye, this.mesaj);
}

/// En çok harcama yapılan gün + saat dilimi ("tetikleyici").
({int gun, int dilim, double tutar})? enBuyukTetikleyici(CeparaDurum d) {
  final tablo = harcamaTablosu(d.islemler);
  ({int gun, int dilim, double tutar})? enIyi;
  for (var g = 0; g < 7; g++) {
    for (var s = 0; s < 4; s++) {
      if (tablo[g][s] > 0 && (enIyi == null || tablo[g][s] > enIyi.tutar)) {
        enIyi = (gun: g, dilim: s, tutar: tablo[g][s]);
      }
    }
  }
  return enIyi;
}

const gunAdlari = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
const dilimAdlari = ['Sabah', 'Öğle', 'Akşam', 'Gece'];

const _gunAdlariUzun = [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar'
];
const _dilimCogul = ['sabahları', 'öğlenleri', 'akşamları', 'geceleri'];

/// Cümle içinde kullanmak için: (gun: 4, dilim: 2) -> "Cuma akşamları"
String tetikleyiciAdi(({int gun, int dilim, double tutar}) t) =>
    '${_gunAdlariUzun[t.gun]} ${_dilimCogul[t.dilim]}';

int saatDilimi(int saat) => saat >= 6 && saat < 12
    ? 0
    : saat >= 12 && saat < 17
        ? 1
        : saat >= 17 && saat < 22
            ? 2
            : 3;

/// 7 gün x 4 saat dilimi harcama tablosu (son 90 gün).
List<List<double>> harcamaTablosu(List<Islem> islemler) {
  final t = List.generate(7, (_) => List.filled(4, 0.0));
  final sinir = DateTime.now().subtract(const Duration(days: 90));
  for (final e in islemler.where((e) => !e.gelirMi && e.tarih.isAfter(sinir))) {
    // Kira/fatura gibi zorunlu ödemeler tetikleyici sayılmaz
    if (zorunluMu(e)) continue;
    t[e.tarih.weekday - 1][saatDilimi(e.tarih.hour)] += e.tutar;
  }
  return t;
}

List<Uyari> uyarilariUret(CeparaDurum d) {
  final u = <Uyari>[];
  final simdi = DateTime.now();

  if (d.etkinButce > 0) {
    final k = d.butceKullanimi;
    if (k >= 1) {
      u.add(Uyari(UyariSeviyesi.tehlike,
          'Bu ayki bütçeni aştın! (${paraYaz(d.buAyGider)} / ${paraYaz(d.etkinButce)})'));
    } else if (k >= 0.8) {
      u.add(Uyari(UyariSeviyesi.dikkat,
          'Bütçenin %${(k * 100).round()}\'ini kullandın. Kalan: ${paraYaz(d.etkinButce - d.buAyGider)}'));
    }
  } else {
    u.add(const Uyari(UyariSeviyesi.bilgi,
        'Henüz bütçe belirlemedin. Ayarlar\'dan aylık gelir ve bütçeni gir.'));
  }

  // Bu hafta vs geçen hafta (kira/fatura hariç, yoksa ödeme haftası hep yüksek çıkar)
  double hafta(int kacHaftaOnce) {
    final bas = simdi.subtract(Duration(days: 7 * (kacHaftaOnce + 1)));
    final son = simdi.subtract(Duration(days: 7 * kacHaftaOnce));
    return d.islemler
        .where((e) =>
            !e.gelirMi &&
            !zorunluMu(e) &&
            e.tarih.isAfter(bas) &&
            !e.tarih.isAfter(son))
        .fold(0.0, (t, e) => t + e.tutar);
  }

  final buHafta = hafta(0), gecenHafta = hafta(1);
  if (gecenHafta > 0 && buHafta > gecenHafta * 1.3) {
    u.add(Uyari(UyariSeviyesi.dikkat,
        'Bu hafta geçen haftadan %${((buHafta / gecenHafta - 1) * 100).round()} fazla harcadın.'));
  }

  // Tetikleyici zaman yaklaşıyor mu?
  final t = enBuyukTetikleyici(d);
  if (t != null &&
      t.gun == simdi.weekday - 1 &&
      t.dilim >= saatDilimi(simdi.hour)) {
    u.add(Uyari(UyariSeviyesi.dikkat,
        'Dikkat: ${tetikleyiciAdi(t)} en çok harcadığın zaman. Bugün planlı harca!'));
  }

  if (d.profil.gelirTipi == GelirTipi.sabit && d.profil.aylikGelir > 0) {
    final kalan = d.maasaKalanGun;
    if (kalan <= 5) {
      u.add(Uyari(UyariSeviyesi.bilgi,
          'Maaşına $kalan gün kaldı. Günlük güvenli limitin: ${paraYaz(d.gunlukGuvenliLimit)}'));
    }
  } else if (d.profil.gelirTipi == GelirTipi.duzensiz) {
    u.add(Uyari(UyariSeviyesi.bilgi,
        'Düzensiz gelir modu: gelir geldiğinde önce %20\'sini birikime ayırmanı öneririm.'));
  }

  final bekleyen = d.istekler.where(
      (i) => !i.alindi && !i.vazgecildi && i.kalanBekleme > Duration.zero);
  if (bekleyen.isNotEmpty) {
    u.add(Uyari(UyariSeviyesi.bilgi,
        'İstek listende 48 saat kuralında bekleyen ${bekleyen.length} ürün var.'));
  }

  if (d.cepiMutluluk < 35) {
    u.add(const Uyari(UyariSeviyesi.dikkat,
        'Cepi üzgün 😟 Birikime biraz para ekleyerek onu besleyebilirsin.'));
  }
  return u;
}

/// Kullanıcının sorusuna verilerine bakarak cevap verir.
String asistanCevapla(CeparaDurum d, String soru) {
  final s = soru.toLowerCase();
  bool var_(List<String> k) => k.any(s.contains);

  if (var_(['merhaba', 'selam', 'hey'])) {
    return 'Merhaba${d.profil.ad.isEmpty ? '' : ' ${d.profil.ad}'}! Harcamaların, bütçen, birikimin, tasarruf önerileri ya da kredi hakkında sorabilirsin.';
  }
  if (var_(['bakiye', 'ne kadar param', 'param var'])) {
    return 'Kayıtlara göre toplam bakiyen ${paraYaz(d.bakiye)}. Birikimlerin ayrıca ${paraYaz(d.toplamBirikimTl)} değerinde.';
  }
  if (var_(['kategori', 'en çok', 'nereye'])) {
    final k = d.kategoriToplamlari(d.aydakiIslemler(DateTime.now()));
    if (k.isEmpty) return 'Bu ay henüz harcama kaydın yok.';
    final ilk3 = k.entries.take(3).map((e) => '${e.key}: ${paraYaz(e.value)}');
    return 'Bu ay en çok harcadığın kategoriler:\n${ilk3.join('\n')}';
  }
  if (var_(['harca', 'gider', 'masraf'])) {
    var cevap = 'Bu ay ${paraYaz(d.buAyGider)} harcadın.';
    if (d.etkinButce > 0) {
      cevap += ' Bütçenin %${(d.butceKullanimi * 100).round()}\'i kullanıldı. Bugün için güvenli limitin ${paraYaz(d.gunlukGuvenliLimit)}.';
    }
    return cevap;
  }
  if (var_(['gelir', 'kazan', 'maaş', 'maas'])) {
    return d.profil.gelirTipi == GelirTipi.sabit
        ? 'Bu ay ${paraYaz(d.buAyGelir)} gelir kaydettin. Maaşına ${d.maasaKalanGun} gün var.'
        : 'Bu ay ${paraYaz(d.buAyGelir)} gelir kaydettin. Son 3 ay ortalaman ${paraYaz(d.son3AyOrtalamaGelir)}.';
  }
  if (var_(['birikim', 'döviz', 'doviz', 'altın', 'altin', 'hedef'])) {
    if (d.hedefler.isEmpty) {
      return 'Henüz birikim hedefin yok. Birikim sekmesinden TL, dolar, euro ya da altın hedefi ekleyebilirsin.';
    }
    final h = d.hedefler.map((h) => '${h.ad}: %${(h.oran * 100).round()}');
    return 'Birikim hedeflerin:\n${h.join('\n')}\nToplam değer: ${paraYaz(d.toplamBirikimTl)}';
  }
  if (var_(['tasarruf', 'öneri', 'oneri', 'tavsiye', 'nasıl'])) {
    final oneriler = <String>[];
    final t = enBuyukTetikleyici(d);
    if (t != null) {
      oneriler.add('• En çok ${tetikleyiciAdi(t)} harcıyorsun. O saatlerde alışveriş uygulamalarını kapatmayı dene.');
    }
    final k = d.kategoriToplamlari(d.aydakiIslemler(DateTime.now()));
    if (k.containsKey('Kafe/Restoran')) {
      oneriler.add('• Kafe/restoran harcaman ${paraYaz(k['Kafe/Restoran']!)}. Haftada 2 gün evden kahve götürmek ayda ciddi fark yaratır.');
    }
    oneriler.add('• 50/30/20 kuralı: gelirin %50\'si ihtiyaç, %30\'u istek, %20\'si birikim.');
    oneriler.add('• Bir şey almak istediğinde önce istek listesine ekle, 48 saat bekle.');
    return oneriler.join('\n');
  }
  if (var_(['kredi', 'finansman', 'borç', 'borc', 'kkb', 'findeks', 'not'])) {
    return 'Katılım bankacılığı ekranından faizsiz (murabaha) finansman hesaplayabilir, başvuru durumunu takip edebilir ve tahmini kredi notunu görebilirsin.';
  }
  if (var_(['cepi', 'tamagotchi'])) {
    return 'Cepi şu an seviye ${d.cepiSeviye}, mutluluğu %${d.cepiMutluluk}. Kayıt tutmak ve birikim yapmak onu mutlu eder.';
  }
  return 'Bunu tam anlayamadım 🤔 Şunları sorabilirsin: "bu ay ne kadar harcadım", "en çok nereye harcıyorum", "bakiyem ne", "tasarruf önerisi", "birikimlerim".';
}
