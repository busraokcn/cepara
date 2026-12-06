// Fiş (OCR) ve banka SMS'i metinlerinden tutar, mağaza ve kategori çıkarır.
//
// Not: Fotoğraftan metne çevirme (OCR) işi telefonda Google ML Kit gibi bir
// kütüphaneyle yapılır. Bu dosya o metni anlamlandıran kısımdır; OCR eklenince
// fotoğraftan çıkan metin doğrudan buraya verilecek.

import '../models.dart';

class AyrisanIslem {
  final IslemTuru tur;
  final double tutar;
  final String kategori;
  final String aciklama;
  final DateTime? tarih;
  final String? yer;

  const AyrisanIslem({
    required this.tur,
    required this.tutar,
    required this.kategori,
    required this.aciklama,
    this.tarih,
    this.yer,
  });
}

/// "1.234,56" veya "1234.56" gibi yazılmış tutarı sayıya çevirir.
double? tutarCevir(String metin) {
  var s = metin.trim().replaceAll(' ', '');
  if (s.contains(',')) {
    s = s.replaceAll('.', '').replaceAll(',', '.');
  } else if (RegExp(r'\.\d{3}$').hasMatch(s)) {
    s = s.replaceAll('.', ''); // "1.250" = bin iki yüz elli
  }
  return double.tryParse(s);
}

DateTime? _tarihBul(String metin) {
  final m = RegExp(r'(\d{2})[./-](\d{2})[./-](\d{4})').firstMatch(metin);
  if (m == null) return null;
  return DateTime.tryParse('${m[3]}-${m[2]}-${m[1]}');
}

const _kategoriAnahtarlari = {
  'Market': ['MIGROS', 'MİGROS', 'A101', 'BIM', 'BİM', 'SOK', 'ŞOK', 'CARREFOUR', 'MARKET', 'FILE', 'MACRO'],
  'Ulaşım': ['SHELL', 'OPET', 'BP ', 'PETROL', 'TAKSI', 'TAKSİ', 'ISTANBULKART', 'BILET', 'BİLET', 'UBER'],
  'Kafe/Restoran': ['STARBUCKS', 'KAHVE', 'CAFE', 'KAFE', 'RESTORAN', 'BURGER', 'PIZZA', 'DONER', 'DÖNER', 'YEMEKSEPETI', 'GETIR'],
  'Giyim': ['LCW', 'WAIKIKI', 'ZARA', 'H&M', 'DEFACTO', 'KOTON', 'MAVI', 'MAVİ'],
  'Fatura': ['TURKCELL', 'VODAFONE', 'TURK TELEKOM', 'ELEKTRIK', 'ELEKTRİK', 'IGDAS', 'İGDAŞ', 'SU ', 'DOGALGAZ', 'DOĞALGAZ'],
  'Eğlence': ['SINEMA', 'SİNEMA', 'NETFLIX', 'SPOTIFY', 'STEAM', 'KONSER'],
  'Sağlık': ['ECZANE', 'HASTANE', 'KLINIK', 'KLİNİK'],
  'Eğitim': ['KITAP', 'KİTAP', 'KIRTASIYE', 'KIRTASİYE', 'UDEMY'],
};

const _yerAnahtarlari = {
  'AVM': ['AVM', 'ZARA', 'LCW', 'H&M', 'KOTON', 'DEFACTO', 'SINEMA', 'SİNEMA'],
  'Market': ['MIGROS', 'MİGROS', 'A101', 'BIM', 'BİM', 'ŞOK', 'SOK', 'CARREFOUR'],
  'Kafe': ['STARBUCKS', 'KAHVE', 'CAFE', 'KAFE'],
  'İnternet': ['NETFLIX', 'SPOTIFY', 'STEAM', 'YEMEKSEPETI', 'GETIR', 'TRENDYOL', 'HEPSIBURADA', 'AMAZON'],
};

String kategoriTahminEt(String metin) {
  final b = metin.toUpperCase();
  for (final e in _kategoriAnahtarlari.entries) {
    if (e.value.any(b.contains)) return e.key;
  }
  return 'Diğer';
}

String? yerTahminEt(String metin) {
  final b = metin.toUpperCase();
  for (final e in _yerAnahtarlari.entries) {
    if (e.value.any(b.contains)) return e.key;
  }
  return null;
}

/// Fiş metnini çözümler. "TOPLAM" satırındaki tutarı bulur.
AyrisanIslem? fisCozumle(String metin) {
  final satirlar = metin
      .split('\n')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  if (satirlar.isEmpty) return null;

  final sayi = RegExp(r'(\d{1,3}(?:[.\s]\d{3})*(?:,\d{2})|\d+(?:[.,]\d{2})?)');
  double? tutar;
  // Önce "TOPLAM" geçen satıra bak (KDV TOPLAM'ı atla)
  for (final s in satirlar.reversed) {
    final b = s.toUpperCase();
    if ((b.contains('TOPLAM') || b.contains('TOTAL')) && !b.contains('KDV')) {
      final eslesmeler = sayi.allMatches(s).toList();
      if (eslesmeler.isNotEmpty) {
        tutar = tutarCevir(eslesmeler.last.group(0)!);
        break;
      }
    }
  }
  if (tutar == null) return null;

  final magaza = satirlar.first;
  return AyrisanIslem(
    tur: IslemTuru.gider,
    tutar: tutar,
    kategori: kategoriTahminEt(metin),
    aciklama: magaza,
    tarih: _tarihBul(metin),
    yer: yerTahminEt(metin),
  );
}

/// Banka SMS'ini çözümler. Harcama mı yoksa gelen para mı olduğunu anlar.
AyrisanIslem? smsCozumle(String metin) {
  final tutarEslesme =
      RegExp(r'(\d{1,3}(?:\.\d{3})*,\d{2}|\d+(?:[.,]\d{1,2})?)\s*(TL|TRY|₺)',
              caseSensitive: false)
          .firstMatch(metin);
  if (tutarEslesme == null) return null;
  final tutar = tutarCevir(tutarEslesme.group(1)!);
  if (tutar == null) return null;

  final kucuk = metin.toLowerCase();
  final gelirMi = ['yatırıl', 'yatiril', 'gelen', 'havale gel', 'eft gel', 'maaş', 'maas', 'alacak']
      .any(kucuk.contains);

  // "MIGROS işyerinden" / "MIGROS isyerinde" kalıbından işyeri adını al
  final isyeri = RegExp(r'([A-ZÇĞİÖŞÜ0-9&.\- ]{2,})\s+(?:işyeri|isyeri)',
          caseSensitive: true)
      .firstMatch(metin)
      ?.group(1)
      ?.trim();

  return AyrisanIslem(
    tur: gelirMi ? IslemTuru.gelir : IslemTuru.gider,
    tutar: tutar,
    kategori: gelirMi
        ? (kucuk.contains('maa') ? 'Maaş' : 'Diğer')
        : kategoriTahminEt(metin),
    aciklama: isyeri ?? (gelirMi ? 'Gelen para (SMS)' : 'Kart harcaması (SMS)'),
    tarih: _tarihBul(metin),
    yer: gelirMi ? null : yerTahminEt(metin),
  );
}

const ornekFis = '''MİGROS TİCARET A.Ş.
KADIKÖY ŞUBESİ
TARİH: 06.12.2026  SAAT: 19:42
SÜT 1L              42,50
EKMEK               15,00
PEYNİR 500G        189,90
DETERJAN           229,00
KDV TOPLAM          38,12
TOPLAM             476,40
NAKİT/KART         476,40''';

const ornekSms =
    'Sayin musterimiz, 1234 ile biten kartinizla 06.12.2026 tarihinde STARBUCKS KADIKOY isyerinden 185,50 TL harcama yapilmistir.';
