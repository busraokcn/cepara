import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../tasarim.dart';
import '../ui_ortak.dart';
import '../widgets/cepi_agaci.dart';

/// Finansal tamagotchi: Cepi bir fidan olarak başlar; her kayıt, her
/// birikim ve vazgeçilen her istekle büyüyüp koca bir ağaca dönüşür.
class CepiEkrani extends StatelessWidget {
  const CepiEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final m = d.cepiMutluluk;
    final xp = d.cepiXp;
    final asama = cepiAsamasi(xp);

    return BolumSayfasi(
      bolum: Bolum.cepi,
      baslik: 'Cepi',
      altBaslik: '${cepiAsamalari[asama].ad} • Mutluluk %$m',
      govde: (context) {
        final yazi = Theme.of(context).textTheme;
        final s = Theme.of(context).colorScheme;
        final simdi = DateTime.now();
        final bugunKayit = d.islemler.any(
          (e) =>
              e.tarih.year == simdi.year &&
              e.tarih.month == simdi.month &&
              e.tarih.day == simdi.day,
        );
        final haftaBesleme =
            d.sonBesleme != null && simdi.difference(d.sonBesleme!).inDays < 7;
        final istekVazgecme = d.istekler.any((e) => e.vazgecildi);
        final sonAsama = asama == cepiAsamalari.length - 1;

        return ListView(
          key: const PageStorageKey('cepi'),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _Sahne(xp: xp, mutluluk: m),

            // Büyüme: bir sonraki aşamaya ne kadar kaldı?
            BolumKarti(
              baslik: sonAsama
                  ? 'Cepi koca bir çınar oldu!'
                  : 'Sonraki aşama: ${cepiAsamalari[asama + 1].ad}',
              ikon: Icons.trending_up_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  YumusakCubuk(
                    deger: sonAsama ? 1 : cepiBuyume(xp) - asama,
                    kalinlik: 12,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    sonAsama
                        ? 'Toplam $xp XP. Harika bir yolculuk!'
                        : '$xp / ${cepiAsamalari[asama + 1].xp} XP • '
                              '${cepiAsamalari[asama + 1].xp - xp} XP kaldı',
                    style: yazi.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  // Büyüme yolculuğu: fidandan çınara
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < cepiAsamalari.length; i++)
                        _YolculukAdimi(
                          sira: i,
                          ulasildi: i <= asama,
                          simdiki: i == asama,
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Birikim hedefleri ağaçtaki meyveler
            BolumKarti(
              baslik: 'Meyveler: birikim hedeflerin',
              ikon: Icons.spa_rounded,
              child: d.hedefler.isEmpty
                  ? const Text(
                      'Birikim sekmesinden bir hedef ekle; ağacında meyve olarak büyüsün.',
                    )
                  : Column(
                      children: [
                        for (final h in d.hedefler)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                _Meyve(oran: h.oran),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(h.ad, style: yazi.titleSmall),
                                ),
                                Text(
                                  h.oran >= 1
                                      ? 'Olgunlaştı!'
                                      : '%${(h.oran * 100).round()}',
                                  style: yazi.titleSmall?.copyWith(
                                    color: s.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          'Hedefe yaklaştıkça meyve yeşilden kırmızıya döner; '
                          'tamamlanan hedef altın meyve olur. Meyveler, Cepi küçük ağaç olunca görünür.',
                          style: yazi.bodySmall,
                        ),
                      ],
                    ),
            ),

            BolumKarti(
              baslik: 'Görevler',
              ikon: Icons.task_alt_rounded,
              child: Column(
                children: [
                  _Gorev('Bugün bir harcama/gelir kaydet', '+5 XP', bugunKayit),
                  _Gorev(
                    'Bu hafta birikime para ekle (Cepi\'yi sula)',
                    '+10 XP',
                    haftaBesleme,
                  ),
                  _Gorev(
                    'Bu ay bütçeni aşma',
                    'Mutluluk',
                    d.etkinButce > 0 && d.butceKullanimi < 1,
                  ),
                  _Gorev(
                    'İstek listesinden bir şeyden vazgeç',
                    '+20 XP',
                    istekVazgecme,
                  ),
                ],
              ),
            ),

            BolumKarti(
              baslik: 'Cepi nasıl büyür?',
              ikon: Icons.help_outline_rounded,
              child: Text(
                '• Her kayıt +5, birikime eklediğin her para +10, vazgeçtiğin her istek +20 XP kazandırır. '
                'XP biriktikçe Cepi fidandan koca bir çınara dönüşür.\n'
                '• Ayın gerisinde harcarsan, düzenli kayıt tutarsan ve haftada bir birikime para eklersen '
                'Cepi mutlu olur: yaprakları yeşerir, güneş açar.\n'
                '• Unutursan ya da bütçeyi aşarsan yaprakları sararır, gökyüzü bulutlanır.',
                style: yazi.bodyMedium?.copyWith(height: 1.5),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Gökyüzü, çimenli tepe ve ağaç; altta Cepi'nin sözü.
class _Sahne extends StatelessWidget {
  final int xp, mutluluk;
  const _Sahne({required this.xp, required this.mutluluk});

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final yazi = Theme.of(context).textTheme;
    final acik = Theme.of(context).brightness == Brightness.light;
    final saglik = mutluluk / 100;
    final gokyuzu = acik
        ? [
            Color.lerp(
              const Color(0xFFDADDE2),
              const Color(0xFFD4ECF7),
              saglik,
            )!,
            Color.lerp(
              const Color(0xFFEDEEE9),
              const Color(0xFFF0F8EA),
              saglik,
            )!,
          ]
        : [const Color(0xFF1E2B34), const Color(0xFF1B2620)];
    final asama = cepiAsamalari[cepiAsamasi(xp)];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Container(
        height: 360,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: gokyuzu,
          ),
          boxShadow: acik
              ? [
                  BoxShadow(
                    color: const Color(0xFF3A7D32).withValues(alpha: 0.12),
                    blurRadius: 26,
                    offset: const Offset(0, 12),
                  ),
                ]
              : null,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              top: 10,
              bottom: 30,
              child: Center(
                child: CepiAgaci(
                  buyume: cepiBuyume(xp),
                  mutluluk: mutluluk,
                  meyveler: [for (final h in d.hedefler) h.oran],
                  sahne: true,
                  boyut: 320,
                ),
              ),
            ),
            Positioned(
              left: 16,
              top: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.park_rounded,
                      size: 16,
                      color: Color(0xFF3A7D32),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      asama.ad,
                      style: yazi.labelLarge?.copyWith(
                        color: const Color(0xFF2B5E26),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '"${cepiSozu(mutluluk)}"',
                  textAlign: TextAlign.center,
                  style: yazi.titleSmall?.copyWith(
                    color: const Color(0xFF2B3A2E),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Büyüme yolculuğundaki bir aşama: ulaşılmadıysa soluk görünür.
class _YolculukAdimi extends StatelessWidget {
  final int sira;
  final bool ulasildi, simdiki;
  const _YolculukAdimi({
    required this.sira,
    required this.ulasildi,
    required this.simdiki,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final yazi = Theme.of(context).textTheme;
    final agac = CepiAgaci(
      buyume: sira.toDouble(),
      boyut: 48,
      animasyon: false,
    );
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: simdiki ? s.primary.withValues(alpha: 0.12) : null,
              borderRadius: BorderRadius.circular(16),
            ),
            child: ulasildi
                ? agac
                : Opacity(
                    opacity: 0.35,
                    child: ColorFiltered(
                      // Ulaşılmamış aşamalar gri görünür
                      colorFilter: const ColorFilter.matrix([
                        0.33,
                        0.33,
                        0.33,
                        0,
                        0,
                        0.33,
                        0.33,
                        0.33,
                        0,
                        0,
                        0.33,
                        0.33,
                        0.33,
                        0,
                        0,
                        0,
                        0,
                        0,
                        1,
                        0,
                      ]),
                      child: agac,
                    ),
                  ),
          ),
          const SizedBox(height: 4),
          Text(
            cepiAsamalari[sira].ad.replaceAll(' ', '\n'),
            textAlign: TextAlign.center,
            maxLines: 2,
            style: yazi.labelSmall?.copyWith(
              fontWeight: simdiki ? FontWeight.w900 : FontWeight.w600,
              color: simdiki ? s.primary : s.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Hedef listesindeki küçük meyve: yeşilden kırmızıya, bitince altın.
class _Meyve extends StatelessWidget {
  final double oran;
  const _Meyve({required this.oran});

  @override
  Widget build(BuildContext context) {
    final renk = meyveRengi(oran);
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: [Color.lerp(renk, Colors.white, 0.45)!, renk],
        ),
      ),
    );
  }
}

class _Gorev extends StatelessWidget {
  final String ad, odul;
  final bool tamam;
  const _Gorev(this.ad, this.odul, this.tamam);

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final yazi = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: tamam ? s.primary : s.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              tamam ? Icons.eco_rounded : Icons.circle_outlined,
              size: 18,
              color: tamam ? s.onPrimary : s.primary.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              ad,
              style: yazi.bodyMedium?.copyWith(
                decoration: tamam ? TextDecoration.lineThrough : null,
                color: tamam ? s.onSurfaceVariant : null,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Etiket(odul, renk: s.primary),
        ],
      ),
    );
  }
}
