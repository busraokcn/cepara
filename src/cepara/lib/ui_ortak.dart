// Birden çok ekranda kullanılan küçük yardımcılar.

import 'package:material_ui/material_ui.dart';

import 'tasarim.dart';

/// Türkçe sayı yazımı: 1234.5 -> "1.234,50" (binlik nokta, ondalık virgül)
String sayiYaz(double sayi, {int basamak = 2}) {
  final negatif = sayi < 0;
  final parcalar = sayi.abs().toStringAsFixed(basamak).split('.');
  final tam = parcalar[0];
  final b = StringBuffer();
  for (var i = 0; i < tam.length; i++) {
    if (i > 0 && (tam.length - i) % 3 == 0) b.write('.');
    b.write(tam[i]);
  }
  final ondalik = parcalar.length > 1 ? ',${parcalar[1]}' : '';
  return '${negatif ? '-' : ''}$b$ondalik';
}

/// 1234.5 -> "1.234,50 ₺"
String paraYaz(double tutar, {String simge = '₺'}) =>
    '${sayiYaz(tutar)} $simge';

const dovizSimgeleri = {'TRY': '₺', 'USD': '\$', 'EUR': '€', 'ALTIN': 'gr'};
const dovizAdlari = {
  'TRY': 'Türk Lirası',
  'USD': 'Dolar',
  'EUR': 'Euro',
  'ALTIN': 'Gram altın',
};

String tarihYaz(DateTime t) =>
    '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}.${t.year} '
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

const kategoriIkonlari = <String, IconData>{
  'Market': Icons.shopping_basket_rounded,
  'Kafe/Restoran': Icons.local_cafe_rounded,
  'Ulaşım': Icons.directions_bus_rounded,
  'Fatura': Icons.receipt_long_rounded,
  'Kira': Icons.home_rounded,
  'Giyim': Icons.checkroom_rounded,
  'Eğlence': Icons.celebration_rounded,
  'Sağlık': Icons.favorite_rounded,
  'Eğitim': Icons.school_rounded,
  'Maaş': Icons.work_rounded,
  'Serbest iş': Icons.laptop_mac_rounded,
  'Burs': Icons.auto_stories_rounded,
  'Harçlık': Icons.wallet_rounded,
};

IconData kategoriIkonu(String k) =>
    kategoriIkonlari[k] ?? Icons.category_rounded;

/// Her kategorinin kendine ait yumuşak bir rengi var.
const kategoriRenkleri = <String, Color>{
  'Market': Color(0xFF3E8E5A),
  'Kafe/Restoran': Color(0xFFB0683A),
  'Ulaşım': Color(0xFF3F74A8),
  'Fatura': Color(0xFF5E6B78),
  'Kira': Color(0xFF5A5AA0),
  'Giyim': Color(0xFFB04A72),
  'Eğlence': Color(0xFF8A4FB0),
  'Sağlık': Color(0xFFC0473F),
  'Eğitim': Color(0xFF2E8A8A),
  'Maaş': Color(0xFF2F7D4A),
  'Serbest iş': Color(0xFF3A8A70),
  'Burs': Color(0xFF4F7FA8),
  'Harçlık': Color(0xFF8A7A2F),
};

Color kategoriRengi(String k) => kategoriRenkleri[k] ?? const Color(0xFF7A847C);

const ayAdlari = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];
const tamGunAdlari = [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
];

/// "Cumartesi, 6 Aralık"
String gunVeAyYaz(DateTime t) =>
    '${tamGunAdlari[t.weekday - 1]}, ${t.day} ${ayAdlari[t.month - 1]}';

/// Liste başlıkları için: "Bugün", "Dün" ya da "4 Aralık Perşembe".
String gunBasligi(DateTime t) {
  final simdi = DateTime.now();
  final bugun = DateTime(simdi.year, simdi.month, simdi.day);
  final gun = DateTime(t.year, t.month, t.day);
  final fark = bugun.difference(gun).inDays;
  if (fark == 0) return 'Bugün';
  if (fark == 1) return 'Dün';
  final yil = t.year == simdi.year ? '' : ' ${t.year}';
  return '${t.day} ${ayAdlari[t.month - 1]}$yil ${tamGunAdlari[t.weekday - 1]}';
}

String saatYaz(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Günün saatine göre selam.
String selamVer(DateTime t) => t.hour >= 5 && t.hour < 11
    ? 'Günaydın'
    : t.hour >= 11 && t.hour < 17
    ? 'İyi günler'
    : t.hour >= 17 && t.hour < 22
    ? 'İyi akşamlar'
    : 'İyi geceler';

/// Başlıklı, yuvarlak köşeli, hafif gölgeli kart.
class BolumKarti extends StatelessWidget {
  final String? baslik;
  final IconData? ikon;
  final Widget child;
  final Widget? sag;
  final Color? renk;
  const BolumKarti({
    super.key,
    this.baslik,
    this.ikon,
    required this.child,
    this.sag,
    this.renk,
  });

  @override
  Widget build(BuildContext context) {
    final kutu = yumusakKutu(context, renk: renk);
    // Gölge dışarıda, renk Material'da: içteki satırların dokunma efektleri görünsün
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: kutu.borderRadius,
          boxShadow: kutu.boxShadow,
        ),
        child: Material(
          color: kutu.color,
          borderRadius: kutu.borderRadius,
          clipBehavior: Clip.antiAlias,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (baslik != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        if (ikon != null) ...[
                          IkonKutusu(ikon!, boyut: 34),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Text(
                            baslik!,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        ?sag,
                      ],
                    ),
                  ),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sayı girme kutusu ("1.250,50" yazılabilir).
double? sayiOku(String s) {
  var t = s.trim().replaceAll(' ', '');
  if (t.contains(',')) t = t.replaceAll('.', '').replaceAll(',', '.');
  return double.tryParse(t);
}

void bilgiGoster(BuildContext context, String mesaj) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(mesaj)));
}
