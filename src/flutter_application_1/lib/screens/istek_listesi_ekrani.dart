import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../ui_ortak.dart';

/// İstek listesi takibi: almak istediklerini ekle, 48 saat bekle,
/// sonra al ya da vazgeç. Birikimin ve günlük limitin ile karşılaştırır.
class IstekListesiEkrani extends StatelessWidget {
  const IstekListesiEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final aktif = d.istekler.where((e) => !e.alindi && !e.vazgecildi).toList();
    final biten = d.istekler.where((e) => e.alindi || e.vazgecildi).toList();
    final kurtarilan = d.istekler.where((e) => e.vazgecildi).fold(0.0, (t, e) => t + e.fiyat);

    return Scaffold(
      appBar: AppBar(title: const Text('İstek listesi')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _ekle(context),
        icon: const Icon(Icons.add),
        label: const Text('İstek ekle'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 88),
        children: [
          BolumKarti(
            child: Text(
              'Vazgeçerek kurtardığın para: ${paraYaz(kurtarilan)} 💪\n'
              'Kural: Bir şey almak istediğinde 48 saat bekle. Hâlâ istiyorsan ve bütçen uygunsa al.',
            ),
          ),
          if (aktif.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Bekleyen istek yok.', textAlign: TextAlign.center),
            ),
          for (final o in aktif) _IstekKarti(o),
          if (biten.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text('Geçmiş'),
            ),
            for (final o in biten)
              ListTile(
                leading: Icon(o.alindi ? Icons.shopping_bag : Icons.block,
                    color: o.alindi ? null : Colors.green),
                title: Text(o.ad),
                subtitle: Text(o.alindi ? 'Alındı' : 'Vazgeçildi'),
                trailing: Text(paraYaz(o.fiyat)),
                onLongPress: () => d.istekSil(o.id),
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _ekle(BuildContext context) async {
    final d = Cepara.of(context);
    final ad = TextEditingController();
    final fiyat = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ne almak istiyorsun?'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: ad, decoration: const InputDecoration(labelText: 'Ürün')),
          TextField(
            controller: fiyat,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Fiyat (₺)'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () {
              final f = sayiOku(fiyat.text);
              if (ad.text.trim().isEmpty || f == null || f <= 0) return;
              d.istekEkle(IstekOgesi(ad: ad.text.trim(), fiyat: f));
              Navigator.pop(ctx);
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
  }
}

class _IstekKarti extends StatelessWidget {
  final IstekOgesi o;
  const _IstekKarti(this.o);

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final kalan = o.kalanBekleme;
    final bekliyor = kalan > Duration.zero;
    final gunlukLimit = d.gunlukGuvenliLimit;
    final gun = gunlukLimit <= 0 ? null : (o.fiyat / gunlukLimit).ceil();

    return BolumKarti(
      baslik: o.ad,
      sag: Text(paraYaz(o.fiyat), style: const TextStyle(fontWeight: FontWeight.bold)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(bekliyor
              ? '⏳ ${kalan.inHours} saat ${kalan.inMinutes % 60} dk daha bekle'
              : '✅ Bekleme süresi doldu. Hâlâ istiyor musun?'),
          if (gun != null)
            Text('Bu, günlük güvenli limitinin $gun günlük karşılığı.',
                style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () {
                  d.istekGuncelle(o.copyWith(vazgecildi: true));
                  bilgiGoster(context, 'Aferin! ${paraYaz(o.fiyat)} cebinde kaldı. +20 XP');
                },
                child: const Text('Vazgeç'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: bekliyor
                    ? null
                    : () {
                        d.istekGuncelle(o.copyWith(alindi: true));
                        d.islemEkle(Islem(
                          tur: IslemTuru.gider,
                          tutar: o.fiyat,
                          kategori: 'Diğer',
                          aciklama: o.ad,
                        ));
                        bilgiGoster(context, 'Gider olarak kaydedildi.');
                      },
                child: const Text('Aldım'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
