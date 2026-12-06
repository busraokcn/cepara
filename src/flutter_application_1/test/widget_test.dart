import 'package:flutter_application_1/app_state.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models.dart';
import 'package:flutter_application_1/services/asistan.dart';
import 'package:flutter_application_1/services/katilim.dart';
import 'package:flutter_application_1/services/metin_ayristirici.dart';
import 'package:flutter_application_1/ui_ortak.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      expect(r.tarih, DateTime(2026, 12, 6));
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
      final d = CeparaDurum();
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
    });

    test('bakiye ve tetikleyici', () {
      final d = CeparaDurum();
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
      final d = CeparaDurum();
      expect(asistanCevapla(d, 'Bu ay ne kadar harcadım?'), contains('harcadın'));
    });
  });

  testWidgets('Uygulama açılır, karşılama ekranından ana sayfaya geçilir',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final durum = CeparaDurum();
    await durum.yukle();
    await tester.pumpWidget(CeparaUygulamasi(durum: durum));
    await tester.pumpAndSettle();

    expect(find.text('Cepara\'ya hoş geldin'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Ayşe');
    await tester.enterText(find.byType(TextField).last, '30000');
    await tester.tap(find.text('Başlayalım'));
    await tester.pumpAndSettle();

    expect(find.text('Merhaba Ayşe 👋'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    // Tüm sekmeler hatasız açılır
    for (final s in ['Gelir-Gider', 'Birikim', 'Cepi', 'Daha fazla']) {
      await tester.tap(find.text(s));
      await tester.pumpAndSettle();
    }
    expect(find.text('Katılım bankacılığı'), findsOneWidget);

    // "Daha fazla" altındaki her ekran açılır ve geri dönülür
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    for (final s in [
      'Harcama tetikleyici haritası',
      'Akıllı asistan',
      'İstek listesi',
      'Katılım bankacılığı',
      'Ayarlar ve kişiselleştirme',
    ]) {
      await tester.tap(find.text(s));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.byType(AppBar).last)).pop();
      await tester.pumpAndSettle();
    }
  });
}
