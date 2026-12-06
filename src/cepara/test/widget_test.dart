import 'package:cepara/app_state.dart';
import 'package:cepara/data/islem_deposu.dart';
import 'package:cepara/main.dart';
import 'package:cepara/models.dart';
import 'package:cepara/services/asistan.dart';
import 'package:cepara/services/katilim.dart';
import 'package:cepara/services/metin_ayristirici.dart';
import 'package:cepara/ui_ortak.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Testlerde gerçek SQLite yok (telefon değil), bu yüzden işlemler
/// bellekte tutulur. Uygulamanın kendisi yine SqliteIslemDeposu kullanır.
class _BellekDeposu implements IslemDeposu {
  final _liste = <Islem>[];

  @override
  Future<List<Islem>> hepsi() async =>
      [..._liste]..sort((a, b) => b.tarih.compareTo(a.tarih));

  @override
  Future<void> ekle(Islem islem) async => _liste.add(islem);

  @override
  Future<void> guncelle(Islem islem) async {
    final i = _liste.indexWhere((e) => e.id == islem.id);
    if (i >= 0) _liste[i] = islem;
  }

  @override
  Future<void> sil(String id) async => _liste.removeWhere((e) => e.id == id);
}

CeparaDurum _durum() => CeparaDurum(depo: _BellekDeposu());

void main() {
  group('Metin okuma (fiş / SMS)', () {
    test('tutar çevirme', () {
      expect(tutarCevir('1.234,56'), 1234.56);
      expect(tutarCevir('476,40'), 476.40);
      expect(tutarCevir('99.90'), 99.90);
      expect(tutarCevir('1.250'), 1250);
    });

    test('örnek fiş okunur', () {
      final r = fisCozumle(ornekFis)!;
      expect(r.tutar, 476.40);
      expect(r.kategori, 'Market');
      expect(r.tur, IslemTuru.gider);
      expect(r.tarih, DateTime(2026, 12, 6, 19, 42)); // Fişteki saat de okunur
    });

    test('saat yoksa geçmiş tarih öğlen 12:00 olur; fiyat saat sanılmaz', () {
      expect(tarihBul('Tarih 01.03.2025 TOPLAM 15.00'), DateTime(2025, 3, 1, 12));
      expect(tarihBul('01.03.2025 SAAT 09:05'), DateTime(2025, 3, 1, 9, 5));
      expect(tarihBul('tarihsiz metin'), isNull);
    });

    test('örnek SMS okunur', () {
      final r = smsCozumle(ornekSms)!;
      expect(r.tutar, 185.50);
      expect(r.kategori, 'Kafe/Restoran');
      expect(r.aciklama, 'STARBUCKS KADIKOY');
    });

    test('gelen para SMS\'i gelir olarak okunur', () {
      final r = smsCozumle('Hesabiniza 15.000,00 TL maas yatirilmistir.')!;
      expect(r.tur, IslemTuru.gelir);
      expect(r.tutar, 15000);
      expect(r.kategori, 'Maaş');
    });

    test('tutarsız metin null döner', () {
      expect(fisCozumle('merhaba'), isNull);
      expect(smsCozumle('merhaba'), isNull);
    });
  });

  group('Katılım bankacılığı', () {
    test('murabaha hesabı', () {
      final h = murabahaHesapla(tutar: 12000, vadeAy: 12, aylikKarOrani: 2);
      expect(h.toplamKar, 2880);
      expect(h.toplamBorc, 14880);
      expect(h.aylikTaksit, 1240);
    });

    test('gelirsiz başvuru reddedilir, uygun başvuru onaylanır', () {
      final d = _durum();
      final b = KrediBasvurusu(urun: 'Tel', tutar: 12000, vadeAy: 12, aylikKarOrani: 2);
      expect(basvuruDegerlendir(d, b).durum, BasvuruDurumu.reddedildi);
      d.profil = d.profil.copyWith(aylikGelir: 30000);
      expect(basvuruDegerlendir(d, b).durum, BasvuruDurumu.onaylandi);
    });
  });

  group('Durum hesapları', () {
    test('para yazımı', () {
      expect(paraYaz(1234.5), '1.234,50 ₺');
      expect(paraYaz(100), '100,00 ₺');
      expect(paraYaz(-1000000), '-1.000.000,00 ₺');
      expect(paraYaz(1000, simge: '€'), '1.000,00 €');
      expect(sayiYaz(2.5), '2,50');
      expect(sayiYaz(35000, basamak: 0), '35.000');
    });

    test('örnek veriyle Cepi üzgün başlamaz', () async {
      SharedPreferences.setMockInitialValues({});
      final d = _durum();
      await d.ornekVeriYukle();
      expect(d.cepiMutluluk, greaterThanOrEqualTo(60));
    });

    test('kira tetikleyici ve haftalık karşılaştırmada sayılmaz', () {
      final d = _durum();
      final pazartesiSabah = DateTime.now().subtract(const Duration(days: 1));
      d.islemler = [
        Islem(tur: IslemTuru.gider, tutar: 12000, kategori: 'Kira', tarih: pazartesiSabah),
      ];
      expect(enBuyukTetikleyici(d), isNull);
      expect(uyarilariUret(d).where((u) => u.mesaj.contains('geçen haftadan')), isEmpty);
    });

    test('asistan sohbeti kaydedilir ve geri yüklenir', () async {
      SharedPreferences.setMockInitialValues({});
      final d = _durum();
      d.sohbeteEkle('bakiyem ne', 'cevap');
      await pumpEventQueue();
      final yeni = _durum();
      await yeni.yukle();
      expect(yeni.sohbet.length, 2);
      expect(yeni.sohbet.first['metin'], 'bakiyem ne');
    });

    test('bakiye ve tetikleyici', () {
      final d = _durum();
      final cuma = DateTime(2026, 12, 4, 20); // Cuma akşam
      d.islemler = [
        Islem(tur: IslemTuru.gelir, tutar: 1000, kategori: 'Maaş', tarih: cuma),
        Islem(tur: IslemTuru.gider, tutar: 300, kategori: 'Kafe/Restoran', tarih: cuma),
      ];
      expect(d.bakiye, 700);
      final t = enBuyukTetikleyici(d);
      if (DateTime.now().difference(cuma).inDays < 90) {
        expect(t!.gun, 4);
        expect(t.dilim, 2);
      }
    });

    test('asistan harcamayı cevaplar', () {
      final d = _durum();
      expect(asistanCevapla(d, 'Bu ay ne kadar harcadım?'), contains('harcadın'));
    });
  });

  testWidgets('Uygulama açılır, karşılama ekranından ana sayfaya geçilir',
      (tester) async {
    // Gerçek bir telefon boyutu (Pixel 8 Pro): her şey ekrana sığsın
    tester.view.physicalSize = const Size(1344, 2992);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final durum = _durum();
    await durum.yukle();
    await tester.pumpWidget(CeparaUygulamasi(durum: durum));
    await tester.pumpAndSettle();

    expect(find.text('Cepara\'ya hoş geldin'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Ayşe');
    await tester.enterText(find.byType(TextField).last, '30000');
    await tester.tap(find.text('Başlayalım'));
    await tester.pumpAndSettle();

    // Başlık günün saatine göre selam verir: "Günaydın, Ayşe" gibi
    expect(find.textContaining(', Ayşe'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    // Tüm sekmeler hatasız açılır
    for (final s in ['Gelir-Gider', 'Birikim', 'Cepi', 'Daha fazla']) {
      await tester.tap(find.text(s));
      await tester.pumpAndSettle();
    }
    expect(find.text('Katılım bankacılığı'), findsOneWidget);

    // "Daha fazla" altındaki her ekran açılır ve geri dönülür
    // menüdeki satır -> açılan ekranın başlığı
    const ekranlar = {
      'Tetikleyici haritası': 'Tetikleyici haritası',
      'Akıllı asistan': 'Akıllı asistan',
      'İstek listesi': 'İstek listesi',
      'Katılım bankacılığı': 'Katılım bankacılığı',
      'Ayarlar': 'Ayarlar',
    };
    for (final e in ekranlar.entries) {
      await tester.tap(find.text(e.key));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.widgetWithText(AppBar, e.value), findsOneWidget,
          reason: '${e.key} ekranı açılmadı');
      Navigator.of(tester.element(find.byType(AppBar).last)).pop();
      await tester.pumpAndSettle();
    }
  });
}
