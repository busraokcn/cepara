import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'data/islem_deposu.dart';
import 'data/sqlite_islem_deposu.dart';

/// Uygulamanın tüm verisini tutan ve değişince ekranları güncelleyen sınıf.
/// Veriler telefonda (SharedPreferences) JSON olarak saklanır.
class CeparaDurum extends ChangeNotifier {
  CeparaDurum({IslemDeposu? depo}) : _depo = depo ?? SqliteIslemDeposu();

  static const _anahtar = 'cepara_veri_v1';

  /// İşlemler SQLite'ta tutulur. Diğer veriler şimdilik SharedPreferences'ta.
  final IslemDeposu _depo;

  Profil profil = const Profil();
  List<Islem> islemler = [];
  List<BirikimHedefi> hedefler = [];
  List<IstekOgesi> istekler = [];
  List<KrediBasvurusu> basvurular = [];
  int cepiXp = 0; // Finansal tamagotchi deneyim puanı
  DateTime? sonBesleme;
  bool yuklendi = false;

  /// Asistanla yapılan sohbet: {'ben': true/false, 'metin': '...'}
  List<Map<String, dynamic>> sohbet = [];
  static const _sohbetSiniri = 60; // En fazla bu kadar mesaj saklanır

  // ---------- Kaydet / yükle ----------

    Future<void> yukle() async {
    final prefs = await SharedPreferences.getInstance();
    final metin = prefs.getString(_anahtar);
    List<Islem> eskiIslemler = [];
    if (metin != null) {
      final j = jsonDecode(metin) as Map<String, dynamic>;
      profil = Profil.fromJson(j['profil'] ?? {});
      eskiIslemler = [for (final e in j['islemler'] ?? []) Islem.fromJson(e)];
      hedefler = [for (final e in j['hedefler'] ?? []) BirikimHedefi.fromJson(e)];
      istekler = [for (final e in j['istekler'] ?? []) IstekOgesi.fromJson(e)];
      basvurular = [
        for (final e in j['basvurular'] ?? []) KrediBasvurusu.fromJson(e)
      ];
      cepiXp = j['cepiXp'] ?? 0;
      final sb = j['sonBesleme'];
      sonBesleme = sb == null ? null : DateTime.parse(sb);
      sohbet = [
        for (final m in j['sohbet'] ?? [])
          {'ben': m['ben'] == true, 'metin': '${m['metin']}'}
      ];
    }

    islemler = await _depo.hepsi();

    // Tek seferlik taşıma: eski sürümde işlemler SharedPreferences'taydı.
    if (islemler.isEmpty && eskiIslemler.isNotEmpty) {
      for (final i in eskiIslemler) {
        await _depo.ekle(i);
      }
      islemler = await _depo.hepsi();
      await _kaydet(); // eski JSON'dan işlemleri temizler
    }

    yuklendi = true;
    notifyListeners();
  }

  Future<void> _kaydet() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _anahtar,
      jsonEncode({
        'profil': profil.toJson(),
        'hedefler': [for (final e in hedefler) e.toJson()],
        'istekler': [for (final e in istekler) e.toJson()],
        'basvurular': [for (final e in basvurular) e.toJson()],
        'cepiXp': cepiXp,
        'sonBesleme': sonBesleme?.toIso8601String(),
        'sohbet': sohbet,
      }),
    );
  }

  // ---------- Asistan sohbeti ----------

  void sohbeteEkle(String soru, String cevap) {
    sohbet.add({'ben': true, 'metin': soru});
    sohbet.add({'ben': false, 'metin': cevap});
    if (sohbet.length > _sohbetSiniri) {
      sohbet = sohbet.sublist(sohbet.length - _sohbetSiniri);
    }
    _kaydet();
  }

  void sohbetiTemizle() {
    sohbet = [];
    _kaydet();
  }

  // ---------- Profil ----------

  void profiliGuncelle(Profil yeni) {
    profil = yeni;
    _kaydet();
  }

  // ---------- İşlemler ----------

    void islemEkle(Islem i) {
    islemler.insert(0, i);
    islemler.sort((a, b) => b.tarih.compareTo(a.tarih));
    cepiXp += 5; // Kayıt tutmak Cepi'yi mutlu eder
    _depo.ekle(i);
    _kaydet();
  }

  void islemSil(String id) {
    islemler.removeWhere((e) => e.id == id);
    _depo.sil(id);
    _kaydet();
  }

  Iterable<Islem> aydakiIslemler(DateTime ay) => islemler
      .where((e) => e.tarih.year == ay.year && e.tarih.month == ay.month);

  double toplam(Iterable<Islem> liste, IslemTuru tur) => liste
      .where((e) => e.tur == tur)
      .fold(0.0, (t, e) => t + e.tutar);

  double get buAyGelir => toplam(aydakiIslemler(DateTime.now()), IslemTuru.gelir);
  double get buAyGider => toplam(aydakiIslemler(DateTime.now()), IslemTuru.gider);

  double get bakiye =>
      toplam(islemler, IslemTuru.gelir) - toplam(islemler, IslemTuru.gider);

  /// Bütçe girilmemişse aylık gelirin %80'i bütçe kabul edilir.
  double get etkinButce => profil.aylikButce > 0
      ? profil.aylikButce
      : (profil.aylikGelir > 0 ? profil.aylikGelir * 0.8 : 0);

  double get butceKullanimi =>
      etkinButce <= 0 ? 0 : buAyGider / etkinButce;

  /// Düzensiz gelirde: son 3 ayın ortalama geliri (bu ay hariç).
  double get son3AyOrtalamaGelir {
    final simdi = DateTime.now();
    double t = 0;
    int ayVar = 0;
    for (var i = 1; i <= 3; i++) {
      final ay = DateTime(simdi.year, simdi.month - i);
      final g = toplam(aydakiIslemler(ay), IslemTuru.gelir);
      if (g > 0) {
        t += g;
        ayVar++;
      }
    }
    return ayVar == 0 ? profil.aylikGelir : t / ayVar;
  }

  /// Bugün güvenle harcayabileceğin miktar.
  double get gunlukGuvenliLimit {
    final simdi = DateTime.now();
    final kalanButce = etkinButce - buAyGider;
    int kalanGun;
    if (profil.gelirTipi == GelirTipi.sabit) {
      kalanGun = maasaKalanGun;
    } else {
      final ayinSonGunu = DateTime(simdi.year, simdi.month + 1, 0).day;
      kalanGun = ayinSonGunu - simdi.day + 1;
    }
    if (kalanGun <= 0) kalanGun = 1;
    return kalanButce <= 0 ? 0 : kalanButce / kalanGun;
  }

  int get maasaKalanGun {
    final simdi = DateTime.now();
    final bugun = DateTime(simdi.year, simdi.month, simdi.day);
    var maas = DateTime(simdi.year, simdi.month, profil.maasGunu);
    if (!maas.isAfter(bugun)) {
      maas = DateTime(simdi.year, simdi.month + 1, profil.maasGunu);
    }
    return maas.difference(bugun).inDays;
  }

  Map<String, double> kategoriToplamlari(Iterable<Islem> liste) {
    final m = <String, double>{};
    for (final e in liste.where((e) => !e.gelirMi)) {
      m[e.kategori] = (m[e.kategori] ?? 0) + e.tutar;
    }
    final sirali = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sirali);
  }

  // ---------- Birikim (döviz) ----------

  double tlKarsiligi(String doviz, double miktar) =>
      miktar * (profil.kurlar[doviz] ?? 1);

  double get toplamBirikimTl =>
      hedefler.fold(0.0, (t, h) => t + tlKarsiligi(h.doviz, h.biriken));

  void hedefEkle(BirikimHedefi h) {
    hedefler.add(h);
    _kaydet();
  }

  void hedefSil(String id) {
    hedefler.removeWhere((e) => e.id == id);
    _kaydet();
  }

  /// Hedefe para ekler. [miktar] hedefin döviz cinsindendir.
  void birikimeEkle(String id, double miktar) {
    final i = hedefler.indexWhere((e) => e.id == id);
    if (i < 0) return;
    hedefler[i] = hedefler[i].copyWith(biriken: hedefler[i].biriken + miktar);
    if (miktar > 0) {
      cepiXp += 10;
      sonBesleme = DateTime.now();
    }
    _kaydet();
  }

  // ---------- İstek listesi ----------

  void istekEkle(IstekOgesi o) {
    istekler.insert(0, o);
    _kaydet();
  }

  void istekGuncelle(IstekOgesi o) {
    final i = istekler.indexWhere((e) => e.id == o.id);
    if (i < 0) return;
    if (o.vazgecildi && !istekler[i].vazgecildi) {
      cepiXp += 20; // Dürtüsel alışverişten vazgeçmek ödüllendirilir
    }
    istekler[i] = o;
    _kaydet();
  }

  void istekSil(String id) {
    istekler.removeWhere((e) => e.id == id);
    _kaydet();
  }

  // ---------- Katılım bankacılığı ----------

  void basvuruEkle(KrediBasvurusu b) {
    basvurular.insert(0, b);
    _kaydet();
  }

  void basvuruGuncelle(KrediBasvurusu b) {
    final i = basvurular.indexWhere((e) => e.id == b.id);
    if (i < 0) return;
    basvurular[i] = b;
    _kaydet();
  }

  /// Aktif (onaylanmış) finansmanların aylık taksit toplamı.
  double get aylikTaksitYuku => basvurular
      .where((b) => b.durum == BasvuruDurumu.onaylandi)
      .fold(0.0, (t, b) {
        final toplamKar = b.tutar * b.aylikKarOrani / 100 * b.vadeAy;
        return t + (b.tutar + toplamKar) / b.vadeAy;
      });

  // ---------- Cepi (finansal tamagotchi) ----------

  int get cepiSeviye => cepiXp ~/ 100 + 1;

  /// 0-100 arası mutluluk. Bütçe disiplini, düzenli kayıt ve birikime göre.
  int get cepiMutluluk {
    var puan = 50.0;
    // Bütçe disiplini: kira/fatura gibi zorunlu ödemeler ayın başında
    // toplu ödendiği için hesaba katılmaz; sadece isteğe bağlı harcamalara
    // ve ayın ne kadarının geçtiğine bakılır.
    if (etkinButce > 0) {
      final simdi = DateTime.now();
      final buAy = aydakiIslemler(simdi).where((e) => !e.gelirMi);
      final zorunlu = buAy.where(zorunluMu).fold(0.0, (t, e) => t + e.tutar);
      final esnekButce = etkinButce - zorunlu;
      final esnekHarcama = buAyGider - zorunlu;
      final ayIlerleme =
          simdi.day / DateTime(simdi.year, simdi.month + 1, 0).day;
      if (esnekButce > 0) {
        // Ayın gerisinde harcıyorsan artı, önündeysen eksi
        puan += (ayIlerleme - esnekHarcama / esnekButce) * 60;
      } else {
        puan -= 30; // Zorunlu ödemeler bile bütçeyi aşıyor
      }
    }
    // Son 3 günde kayıt tutulduysa
    final ucGunOnce = DateTime.now().subtract(const Duration(days: 3));
    if (islemler.any((e) => e.tarih.isAfter(ucGunOnce))) {
      puan += 10;
    } else {
      puan -= 15;
    }
    // Son 7 günde birikime para eklendiyse ("beslendiyse")
    if (sonBesleme != null &&
        DateTime.now().difference(sonBesleme!).inDays < 7) {
      puan += 15;
    } else {
      puan -= 10;
    }
    return puan.clamp(0, 100).round();
  }

  /// Verileri sıfırlar (Ayarlar ekranından).
    Future<void> hepsiniSil() async {
    for (final i in islemler) {
      await _depo.sil(i.id);
    }
    profil = const Profil();
    islemler = [];
    hedefler = [];
    istekler = [];
    basvurular = [];
    cepiXp = 0;
    sonBesleme = null;
    sohbet = [];
    await _kaydet();
  }

  /// Uygulamayı denemek için örnek veri yükler.
    Future<void> ornekVeriYukle() async {
    for (final i in islemler) {
      await _depo.sil(i.id);
    }
    final s = DateTime.now();
    DateTime g(int gunOnce, int saat) =>
        DateTime(s.year, s.month, s.day - gunOnce, saat);
    islemler = [
      Islem(tur: IslemTuru.gelir, tutar: 35000, kategori: 'Maaş', tarih: g(5, 9)),
      Islem(tur: IslemTuru.gider, tutar: 12000, kategori: 'Kira', tarih: g(4, 10), yer: 'İnternet'),
      Islem(tur: IslemTuru.gider, tutar: 845.5, kategori: 'Market', tarih: g(3, 19), yer: 'Market'),
      Islem(tur: IslemTuru.gider, tutar: 320, kategori: 'Kafe/Restoran', tarih: g(2, 21), yer: 'Kafe'),
      Islem(tur: IslemTuru.gider, tutar: 1750, kategori: 'Giyim', tarih: g(2, 20), yer: 'AVM'),
      Islem(tur: IslemTuru.gider, tutar: 260, kategori: 'Kafe/Restoran', tarih: g(1, 22), yer: 'Kafe'),
      Islem(tur: IslemTuru.gider, tutar: 1100, kategori: 'Fatura', tarih: g(1, 11), yer: 'İnternet'),
      Islem(tur: IslemTuru.gider, tutar: 95, kategori: 'Ulaşım', tarih: g(0, 8), yer: 'İş/Okul'),
      Islem(tur: IslemTuru.gider, tutar: 2400, kategori: 'Eğlence', tarih: g(9, 21), yer: 'AVM'),
        ]..sort((a, b) => b.tarih.compareTo(a.tarih));
    for (final i in islemler) {
      await _depo.ekle(i);
    }
    hedefler = [
      BirikimHedefi(ad: 'Acil durum fonu', doviz: 'TRY', hedef: 50000, biriken: 12000),
      BirikimHedefi(ad: 'Tatil', doviz: 'EUR', hedef: 1000, biriken: 250),
      BirikimHedefi(ad: 'Altın birikimi', doviz: 'ALTIN', hedef: 20, biriken: 4),
    ];
    istekler = [
      IstekOgesi(ad: 'Kulaklık', fiyat: 4500),
      IstekOgesi(ad: 'Spor ayakkabı', fiyat: 3200, eklenme: g(3, 12)),
    ];
    // Örnek birikimler 2 gün önce eklenmiş sayılır, Cepi tok başlar
    sonBesleme = g(2, 12);
    if (profil.aylikGelir == 0) {
      profil = profil.copyWith(aylikGelir: 35000, aylikButce: 25000, maasGunu: 15);
    }
    _kaydet();
  }
}

/// Ekranların CeparaDurum'a ulaşmasını sağlar: `Cepara.of(context)`.
class Cepara extends InheritedNotifier<CeparaDurum> {
  const Cepara({super.key, required CeparaDurum durum, required super.child})
      : super(notifier: durum);

  static CeparaDurum of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Cepara>()!.notifier!;
}
