// Birden çok ekranda kullanılan küçük yardımcılar.

import 'package:material_ui/material_ui.dart';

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
String paraYaz(double tutar, {String simge = '₺'}) => '${sayiYaz(tutar)} $simge';

const dovizSimgeleri = {'TRY': '₺', 'USD': '\$', 'EUR': '€', 'ALTIN': 'gr'};
const dovizAdlari = {
  'TRY': 'Türk Lirası',
  'USD': 'Dolar',
  'EUR': 'Euro',
  'ALTIN': 'Gram altın'
};

String tarihYaz(DateTime t) =>
    '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}.${t.year} '
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

const kategoriIkonlari = <String, IconData>{
  'Market': Icons.shopping_cart,
  'Kafe/Restoran': Icons.local_cafe,
  'Ulaşım': Icons.directions_bus,
  'Fatura': Icons.receipt_long,
  'Kira': Icons.home,
  'Giyim': Icons.checkroom,
  'Eğlence': Icons.celebration,
  'Sağlık': Icons.local_hospital,
  'Eğitim': Icons.school,
  'Maaş': Icons.work,
  'Serbest iş': Icons.laptop,
  'Burs': Icons.school,
  'Harçlık': Icons.wallet,
};

IconData kategoriIkonu(String k) => kategoriIkonlari[k] ?? Icons.category;

/// Başlıklı, yuvarlak köşeli kart.
class BolumKarti extends StatelessWidget {
  final String? baslik;
  final Widget child;
  final Widget? sag;
  const BolumKarti({super.key, this.baslik, required this.child, this.sag});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (baslik != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(baslik!,
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                    ?sag,
                  ],
                ),
              ),
            child,
          ],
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
