import 'package:cepara/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Sözleşme', () {
    test('konumlu işlem kaydedilip geri okunur', () {
      final i = Islem(
        tur: IslemTuru.gider,
        tutar: 250,
        kategori: 'Kafe/Restoran',
        enlem: 41.0082,
        boylam: 28.9784,
      );
      final geri = Islem.fromJson(i.toJson());
      expect(geri.konumluMu, isTrue);
      expect(geri.enlem, 41.0082);
      expect(geri.boylam, 28.9784);
    });

    test('konum alanı olmayan eski kayıtlar da açılır', () {
      final eski = Islem(tur: IslemTuru.gider, tutar: 100, kategori: 'Market')
          .toJson()
        ..remove('enlem')
        ..remove('boylam');
      final geri = Islem.fromJson(eski);
      expect(geri.konumluMu, isFalse);
      expect(geri.enlem, isNull);
    });

    test('risk seviyesi eşikleri: 0-33 düşük, 34-66 orta, 67-100 yüksek', () {
      RiskSeviyesi? seviye(int? puan) => Bolge(
            ad: 'Test',
            enlem: 0,
            boylam: 0,
            islemler: const [],
            butceOrani: 0,
            riskPuani: puan,
          ).seviye;

      expect(seviye(0), RiskSeviyesi.dusuk);
      expect(seviye(33), RiskSeviyesi.dusuk);
      expect(seviye(34), RiskSeviyesi.orta);
      expect(seviye(36), RiskSeviyesi.orta); // Önerideki örnek
      expect(seviye(66), RiskSeviyesi.orta);
      expect(seviye(67), RiskSeviyesi.yuksek);
      expect(seviye(100), RiskSeviyesi.yuksek);
      expect(seviye(null), isNull); // 5'ten az harcama: puan yok
    });
  });
}
