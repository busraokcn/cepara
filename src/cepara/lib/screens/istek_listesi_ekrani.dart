import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../tasarim.dart';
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
    final kurtarilan = d.istekler
        .where((e) => e.vazgecildi)
        .fold(0.0, (t, e) => t + e.fiyat);

    return BolumSayfasi(
      bolum: Bolum.istek,
      baslik: 'İstek listesi',
      altBaslik: '48 saat kuralı: önce bekle, sonra karar ver',
      fab: (context) => FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _ekle(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('İstek ekle'),
      ),
      govde: (context) {
        final yazi = Theme.of(context).textTheme;
        final s = Theme.of(context).colorScheme;
        return ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            VurguKarti(
              desen: Icons.favorite_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Vazgeçerek cebinde kalan',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${paraYaz(kurtarilan)} 💪',
                      style: yazi.displaySmall?.copyWith(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Bir şey almak istediğinde buraya ekle ve 48 saat bekle. '
                    'Hâlâ istiyorsan ve bütçen uygunsa al.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            if (aktif.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(
                      Icons.favorite_border_rounded,
                      size: 52,
                      color: s.primary.withValues(alpha: 0.4),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Bekleyen istek yok.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            for (final o in aktif) _IstekKarti(o),
            if (biten.isNotEmpty)
              BolumKarti(
                baslik: 'Geçmiş',
                ikon: Icons.history_rounded,
                child: Column(
                  children: [
                    for (final o in biten)
                      InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onLongPress: () => d.istekSil(o.id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              IkonKutusu(
                                o.alindi
                                    ? Icons.shopping_bag_rounded
                                    : Icons.block_rounded,
                                renk: o.alindi
                                    ? s.onSurfaceVariant
                                    : gelirRengi,
                                boyut: 38,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(o.ad, style: yazi.titleSmall),
                                    Text(
                                      o.alindi ? 'Alındı' : 'Vazgeçildi',
                                      style: yazi.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                paraYaz(o.fiyat),
                                style: yazi.titleSmall?.copyWith(
                                  color: o.alindi ? null : gelirRengi,
                                  decoration: o.alindi
                                      ? null
                                      : TextDecoration.lineThrough,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _ekle(BuildContext context) async {
    final d = Cepara.of(context);
    final ad = TextEditingController();
    final fiyat = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.favorite_rounded),
        title: const Text('Ne almak istiyorsun?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ad,
              decoration: const InputDecoration(labelText: 'Ürün'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: fiyat,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Fiyat (₺)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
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
    final yazi = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final kalan = o.kalanBekleme;
    final bekliyor = kalan > Duration.zero;
    final gecen = 1 - kalan.inMinutes / (48 * 60);
    final gunlukLimit = d.gunlukGuvenliLimit;
    final gun = gunlukLimit <= 0 ? null : (o.fiyat / gunlukLimit).ceil();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: yumusakKutu(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // 48 saatlik bekleme halkası
                HalkaIlerleme(
                  deger: bekliyor ? gecen : 1,
                  boyut: 62,
                  kalinlik: 8,
                  renk: bekliyor ? s.primary : gelirRengi,
                  orta: bekliyor
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${kalan.inHours}',
                              style: yazi.titleMedium?.copyWith(height: 1),
                            ),
                            Text('saat', style: yazi.labelSmall),
                          ],
                        )
                      : const Icon(Icons.check_rounded, color: gelirRengi),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(o.ad, style: yazi.titleMedium),
                      Text(
                        paraYaz(o.fiyat),
                        style: yazi.titleSmall?.copyWith(color: s.primary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        bekliyor
                            ? '${kalan.inHours} saat ${kalan.inMinutes % 60} dk daha bekle'
                            : 'Bekleme bitti. Hâlâ istiyor musun?',
                        style: yazi.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (gun != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: s.primary.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'Bu, günlük güvenli limitinin $gun günlük karşılığı.',
                  style: yazi.bodySmall?.copyWith(color: s.primary),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      d.istekGuncelle(o.copyWith(vazgecildi: true));
                      bilgiGoster(
                        context,
                        '🌱 Aferin! ${paraYaz(o.fiyat)} cebinde kaldı. Cepi büyüdü (+20 XP)',
                      );
                    },
                    child: const Text('Vazgeç'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: bekliyor
                        ? null
                        : () {
                            d.istekGuncelle(o.copyWith(alindi: true));
                            d.islemEkle(
                              Islem(
                                tur: IslemTuru.gider,
                                tutar: o.fiyat,
                                kategori: 'Diğer',
                                aciklama: o.ad,
                              ),
                            );
                            bilgiGoster(context, 'Gider olarak kaydedildi.');
                          },
                    child: const Text('Aldım'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
