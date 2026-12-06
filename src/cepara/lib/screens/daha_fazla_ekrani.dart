import 'package:material_ui/material_ui.dart';

import '../tasarim.dart';
import 'asistan_ekrani.dart';
import 'ayarlar_ekrani.dart';
import 'harita_ekrani.dart';
import 'istek_listesi_ekrani.dart';
import 'katilim_ekrani.dart';

/// Diğer modüllere giriş: her biri kendi bölüm renginde bir kutu.
class DahaFazlaEkrani extends StatelessWidget {
  const DahaFazlaEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return BolumSayfasi(
      bolum: Bolum.dahaFazla,
      baslik: 'Daha fazla',
      altBaslik: 'Paranı yönetmek için diğer araçların',
      govde: (context) {
        void git(Widget ekran) =>
            Navigator.push(context, MaterialPageRoute(builder: (_) => ekran));

        Widget kutu(Bolum b, String baslik, String alt, Widget ekran) =>
            _AracKutusu(
              bolum: b,
              baslik: baslik,
              alt: alt,
              onTap: () => git(ekran),
            );

        return ListView(
          key: const PageStorageKey('dahaFazla'),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: kutu(
                      Bolum.harita,
                      'Tetikleyici haritası',
                      'Ne zaman, nerede harcıyorsun?',
                      const HaritaEkrani(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: kutu(
                      Bolum.asistan,
                      'Akıllı asistan',
                      'Paranla ilgili soru sor',
                      const AsistanEkrani(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: kutu(
                      Bolum.istek,
                      'İstek listesi',
                      '48 saat bekle, sonra karar ver',
                      const IstekListesiEkrani(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: kutu(
                      Bolum.katilim,
                      'Katılım bankacılığı',
                      'Faizsiz finansman ve kredi notu',
                      const KatilimEkrani(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _AracKutusu(
              bolum: Bolum.ayarlar,
              baslik: 'Ayarlar',
              alt: 'Gelir tipi, bütçe, renk, kurlar',
              yatay: true,
              onTap: () => git(const AyarlarEkrani()),
            ),
          ],
        );
      },
    );
  }
}

class _AracKutusu extends StatelessWidget {
  final Bolum bolum;
  final String baslik, alt;
  final VoidCallback onTap;
  final bool yatay;
  const _AracKutusu({
    required this.bolum,
    required this.baslik,
    required this.alt,
    required this.onTap,
    this.yatay = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final acik = Theme.of(context).brightness == Brightness.light;
    final yazi = Theme.of(context).textTheme;
    final renk = acik
        ? bolum.renk
        : Color.lerp(bolum.renk, Colors.white, 0.45)!;
    final zemin = Color.alphaBlend(
      bolum.renk.withValues(alpha: acik ? 0.11 : 0.22),
      acik ? s.surfaceContainerLowest : s.surfaceContainer,
    );

    final simge = IkonKutusu(bolum.ikon, renk: renk, boyut: 48);
    final yazilar = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(baslik, style: yazi.titleMedium?.copyWith(color: renk)),
        const SizedBox(height: 2),
        Text(alt, style: yazi.bodySmall),
      ],
    );

    return Material(
      color: zemin,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            // Köşede bölümün soluk deseni
            Positioned(
              right: -14,
              bottom: -18,
              child: Transform.rotate(
                angle: -0.3,
                child: Icon(
                  bolum.desen.first,
                  size: 84,
                  color: renk.withValues(alpha: 0.09),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: yatay
                  ? Row(
                      children: [
                        simge,
                        const SizedBox(width: 14),
                        Expanded(child: yazilar),
                        Icon(Icons.chevron_right_rounded, color: renk),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [simge, const SizedBox(height: 28), yazilar],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
