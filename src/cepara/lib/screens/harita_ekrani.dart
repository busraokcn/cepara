import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/asistan.dart';
import '../ui_ortak.dart';

/// Kişisel harcama tetikleyici haritası:
/// hangi gün/saatte, hangi yerde ve hangi kategoride çok harcadığını gösterir.
/// Ayrıca konum tabanlı uyarı sistemini içerir.
class HaritaEkrani extends StatefulWidget {
  const HaritaEkrani({super.key});

  @override
  State<HaritaEkrani> createState() => _HaritaEkraniState();
}

class _HaritaEkraniState extends State<HaritaEkrani> {
  String? _konum; // Simüle edilen konum

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final tablo = harcamaTablosu(d.islemler);
    final enCok = tablo.expand((s) => s).fold(0.0, (a, b) => a > b ? a : b);
    final t = enBuyukTetikleyici(d);
    final renk = Theme.of(context).colorScheme;

    // Yer bazında toplamlar (kira/fatura hariç: onlar bir "yer" alışkanlığı değil)
    final yerToplam = <String, double>{};
    for (final e in d.islemler.where((e) => !e.gelirMi && !zorunluMu(e) && e.yer != null)) {
      yerToplam[e.yer!] = (yerToplam[e.yer!] ?? 0) + e.tutar;
    }
    final yerSirali = yerToplam.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final kategoriler = d.kategoriToplamlari(d.islemler);
    final kategoriEnCok = kategoriler.values.fold(0.0, (a, b) => a > b ? a : b);

    return Scaffold(
      appBar: AppBar(title: const Text('Tetikleyici haritası')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (t != null)
            Card(
              margin: const EdgeInsets.all(16),
              color: renk.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.local_fire_department, size: 36),
                title: const Text('En büyük tetikleyicin'),
                subtitle: Text(
                    '${tetikleyiciAdi(t)} • ${paraYaz(t.tutar)} (son 90 gün)'),
              ),
            ),

          BolumKarti(
            baslik: 'Zaman haritası (son 90 gün)',
            child: Column(
              children: [
                Row(children: [
                  const SizedBox(width: 44),
                  for (final dl in dilimAdlari)
                    Expanded(child: Text(dl, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                ]),
                for (var g = 0; g < 7; g++)
                  Row(children: [
                    SizedBox(width: 44, child: Text(gunAdlari[g])),
                    for (var s = 0; s < 4; s++)
                      Expanded(
                        child: Tooltip(
                          message: paraYaz(tablo[g][s]),
                          child: Container(
                            height: 30,
                            margin: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              color: tablo[g][s] == 0
                                  ? renk.surfaceContainerHighest
                                  : Color.lerp(Colors.amber.shade100, Colors.red.shade700,
                                      enCok == 0 ? 0 : tablo[g][s] / enCok),
                            ),
                          ),
                        ),
                      ),
                  ]),
                const SizedBox(height: 8),
                Text('Koyu kırmızı = en çok harcadığın zamanlar. Kira ve faturalar dahil değil.',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),

          BolumKarti(
            baslik: 'Yerlere göre',
            child: yerSirali.isEmpty
                ? const Text('Harcama eklerken "nerede" seçersen burada görünür.')
                : Column(children: [
                    for (final e in yerSirali)
                      _Cubuk(e.key, e.value, yerSirali.first.value,
                          riskli: d.profil.riskliYerler.contains(e.key)),
                    const SizedBox(height: 8),
                    Text('Kira ve faturalar dahil değil.',
                        style: Theme.of(context).textTheme.bodySmall),
                  ]),
          ),

          BolumKarti(
            baslik: 'Kategorilere göre',
            child: kategoriler.isEmpty
                ? const Text('Henüz harcama yok.')
                : Column(children: [
                    for (final e in kategoriler.entries) _Cubuk(e.key, e.value, kategoriEnCok),
                  ]),
          ),

          // Konum tabanlı uyarı sistemi
          BolumKarti(
            baslik: 'Konum tabanlı uyarı',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                    'Riskli bir yere girdiğinde Cepara seni uyarır. Telefona GPS izni eklenene kadar konumu buradan seçerek deneyebilirsin:'),
                const SizedBox(height: 8),
                Wrap(spacing: 6, children: [
                  for (final y in ['Ev', 'İş/Okul', 'AVM', 'Market', 'Kafe', 'Çarşı'])
                    ChoiceChip(
                      label: Text(y),
                      selected: _konum == y,
                      onSelected: (s) {
                        setState(() => _konum = s ? y : null);
                        if (s) _konumUyarisi(context, y);
                      },
                    ),
                ]),
                const SizedBox(height: 8),
                Text('Riskli yerlerin: ${d.profil.riskliYerler.join(', ')} (Ayarlar\'dan değiştir)',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _konumUyarisi(BuildContext context, String yer) {
    final d = Cepara.of(context);
    final gecmis = d.islemler.where((e) => !e.gelirMi && !zorunluMu(e) && e.yer == yer);
    final toplam = gecmis.fold(0.0, (t, e) => t + e.tutar);
    final riskli = d.profil.riskliYerler.contains(yer);
    if (!riskli && toplam == 0) {
      bilgiGoster(context, '$yer: burada bir risk görünmüyor ✅');
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.location_on, color: Colors.red, size: 40),
        title: Text('$yer\'dasın!'),
        content: Text([
          if (riskli) 'Burayı riskli yer olarak işaretledin.',
          if (gecmis.isNotEmpty)
            'Burada bugüne kadar ${gecmis.length} kez toplam ${paraYaz(toplam)} harcadın.',
          'Bugün güvenli limitin: ${paraYaz(d.gunlukGuvenliLimit)}.',
          'Bir şey almak istersen önce istek listene ekle ve 48 saat bekle 🙂',
        ].join('\n\n')),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tamam'))],
      ),
    );
  }
}

class _Cubuk extends StatelessWidget {
  final String ad;
  final double deger, enCok;
  final bool riskli;
  const _Cubuk(this.ad, this.deger, this.enCok, {this.riskli = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          SizedBox(
            width: 110,
            child: Text('${riskli ? '⚠️ ' : ''}$ad', overflow: TextOverflow.ellipsis),
          ),
          Expanded(
            child: LinearProgressIndicator(
              value: enCok == 0 ? 0 : deger / enCok,
              minHeight: 14,
              borderRadius: BorderRadius.circular(7),
              color: riskli ? Colors.red : null,
            ),
          ),
          SizedBox(width: 100, child: Text(paraYaz(deger), textAlign: TextAlign.right)),
        ]),
      );
}
