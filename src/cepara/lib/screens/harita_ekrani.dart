import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/asistan.dart';
import '../tasarim.dart';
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

    // Yer bazında toplamlar (kira/fatura hariç: onlar bir "yer" alışkanlığı değil)
    final yerToplam = <String, double>{};
    for (final e in d.islemler.where(
      (e) => !e.gelirMi && !zorunluMu(e) && e.yer != null,
    )) {
      yerToplam[e.yer!] = (yerToplam[e.yer!] ?? 0) + e.tutar;
    }
    final yerSirali = yerToplam.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final kategoriler = d.kategoriToplamlari(d.islemler);
    final kategoriEnCok = kategoriler.values.fold(0.0, (a, b) => a > b ? a : b);

    return BolumSayfasi(
      bolum: Bolum.harita,
      baslik: 'Tetikleyici haritası',
      altBaslik: 'Ne zaman, nerede harcıyorsun?',
      govde: (context) {
        final s = Theme.of(context).colorScheme;
        final yazi = Theme.of(context).textTheme;
        // Isı renkleri: kum rengi → bal → kiremit
        Color isi(double oran) => oran <= 0.5
            ? Color.lerp(
                const Color(0xFFF6E7C8),
                const Color(0xFFE9A65A),
                oran * 2,
              )!
            : Color.lerp(const Color(0xFFE9A65A), s.primary, (oran - 0.5) * 2)!;

        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (t != null)
              VurguKarti(
                desen: Icons.local_fire_department_rounded,
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.local_fire_department_rounded,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'En büyük tetikleyicin',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            tetikleyiciAdi(t),
                            style: yazi.headlineSmall?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '${paraYaz(t.tutar)} • son 90 gün',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            BolumKarti(
              baslik: 'Zaman haritası',
              ikon: Icons.calendar_view_week_rounded,
              sag: Text('son 90 gün', style: yazi.bodySmall),
              child: Column(
                children: [
                  Row(
                    children: [
                      const SizedBox(width: 44),
                      for (final dl in dilimAdlari)
                        Expanded(
                          child: Text(
                            dl,
                            textAlign: TextAlign.center,
                            style: yazi.labelSmall,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  for (var g = 0; g < 7; g++)
                    Row(
                      children: [
                        SizedBox(
                          width: 44,
                          child: Text(gunAdlari[g], style: yazi.labelMedium),
                        ),
                        for (var sl = 0; sl < 4; sl++)
                          Expanded(
                            child: Tooltip(
                              message: paraYaz(tablo[g][sl]),
                              child: Container(
                                height: 32,
                                margin: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(11),
                                  color: tablo[g][sl] == 0
                                      ? s.primary.withValues(alpha: 0.05)
                                      : isi(
                                          enCok == 0 ? 0 : tablo[g][sl] / enCok,
                                        ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text('Az', style: yazi.bodySmall),
                      const SizedBox(width: 6),
                      for (final o in [0.1, 0.4, 0.7, 1.0])
                        Container(
                          width: 18,
                          height: 12,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: isi(o),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      const SizedBox(width: 6),
                      Text('Çok', style: yazi.bodySmall),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Kira ve faturalar dahil değil.',
                      style: yazi.bodySmall,
                    ),
                  ),
                ],
              ),
            ),

            BolumKarti(
              baslik: 'Yerlere göre',
              ikon: Icons.place_rounded,
              child: yerSirali.isEmpty
                  ? const Text(
                      'Harcama eklerken "nerede" seçersen burada görünür.',
                    )
                  : Column(
                      children: [
                        for (final e in yerSirali)
                          _Cubuk(
                            e.key,
                            e.value,
                            yerSirali.first.value,
                            riskli: d.profil.riskliYerler.contains(e.key),
                          ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Kira ve faturalar dahil değil.',
                            style: yazi.bodySmall,
                          ),
                        ),
                      ],
                    ),
            ),

            BolumKarti(
              baslik: 'Kategorilere göre',
              ikon: Icons.category_rounded,
              child: kategoriler.isEmpty
                  ? const Text('Henüz harcama yok.')
                  : Column(
                      children: [
                        for (final e in kategoriler.entries)
                          _Cubuk(
                            e.key,
                            e.value,
                            kategoriEnCok,
                            renk: kategoriRengi(e.key),
                            ikon: kategoriIkonu(e.key),
                          ),
                      ],
                    ),
            ),

            // Konum tabanlı uyarı sistemi
            BolumKarti(
              baslik: 'Konum tabanlı uyarı',
              ikon: Icons.my_location_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Riskli bir yere girdiğinde Cepara seni uyarır. Telefona GPS izni eklenene kadar konumu buradan seçerek deneyebilirsin:',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final y in [
                        'Ev',
                        'İş/Okul',
                        'AVM',
                        'Market',
                        'Kafe',
                        'Çarşı',
                      ])
                        ChoiceChip(
                          label: Text(y),
                          selected: _konum == y,
                          onSelected: (secili) {
                            setState(() => _konum = secili ? y : null);
                            if (secili) _konumUyarisi(context, y);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Riskli yerlerin: ${d.profil.riskliYerler.join(', ')} (Ayarlar\'dan değiştir)',
                    style: yazi.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _konumUyarisi(BuildContext context, String yer) {
    final d = Cepara.of(context);
    final gecmis = d.islemler.where(
      (e) => !e.gelirMi && !zorunluMu(e) && e.yer == yer,
    );
    final toplam = gecmis.fold(0.0, (t, e) => t + e.tutar);
    final riskli = d.profil.riskliYerler.contains(yer);
    if (!riskli && toplam == 0) {
      bilgiGoster(context, '$yer: burada bir risk görünmüyor ✅');
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.location_on_rounded,
          color: giderRengi,
          size: 40,
        ),
        title: Text('$yer\'dasın!'),
        content: Text(
          [
            if (riskli) 'Burayı riskli yer olarak işaretledin.',
            if (gecmis.isNotEmpty)
              'Burada bugüne kadar ${gecmis.length} kez toplam ${paraYaz(toplam)} harcadın.',
            'Bugün güvenli limitin: ${paraYaz(d.gunlukGuvenliLimit)}.',
            'Bir şey almak istersen önce istek listene ekle ve 48 saat bekle 🙂',
          ].join('\n\n'),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }
}

class _Cubuk extends StatelessWidget {
  final String ad;
  final double deger, enCok;
  final bool riskli;
  final Color? renk;
  final IconData? ikon;
  const _Cubuk(
    this.ad,
    this.deger,
    this.enCok, {
    this.riskli = false,
    this.renk,
    this.ikon,
  });

  @override
  Widget build(BuildContext context) {
    final yazi = Theme.of(context).textTheme;
    final r = riskli
        ? giderRengi
        : renk ?? Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (ikon != null) ...[
                IkonKutusu(ikon!, renk: r, boyut: 28),
                const SizedBox(width: 8),
              ],
              // Ad ve "Riskli" etiketi solda, tutar en sağda
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        ad,
                        overflow: TextOverflow.ellipsis,
                        style: yazi.titleSmall,
                      ),
                    ),
                    if (riskli) ...[
                      const SizedBox(width: 6),
                      const Etiket(
                        'Riskli',
                        renk: giderRengi,
                        ikon: Icons.warning_rounded,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(paraYaz(deger), style: yazi.titleSmall?.copyWith(color: r)),
            ],
          ),
          const SizedBox(height: 6),
          YumusakCubuk(
            deger: enCok == 0 ? 0 : deger / enCok,
            renk: r,
            kalinlik: 10,
          ),
        ],
      ),
    );
  }
}
