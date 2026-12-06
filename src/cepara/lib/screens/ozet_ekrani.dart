import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/asistan.dart';
import '../tasarim.dart';
import '../ui_ortak.dart';
import '../widgets/cepi_agaci.dart';

/// Ana sayfa: bakiye, bütçe, akıllı uyarılar, Cepi.
class OzetEkrani extends StatelessWidget {
  final void Function(int sekme) sekmeyeGit;
  const OzetEkrani({super.key, required this.sekmeyeGit});

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final simdi = DateTime.now();
    return BolumSayfasi(
      bolum: Bolum.ozet,
      baslik: '${selamVer(simdi)}, ${d.profil.ad}',
      altBaslik: gunVeAyYaz(simdi),
      govde: (context) {
        final s = Theme.of(context).colorScheme;
        final yazi = Theme.of(context).textTheme;
        final uyarilar = uyarilariUret(d);
        final kullanim = d.butceKullanimi;
        final butceRengi = kullanim >= 1
            ? giderRengi
            : kullanim >= 0.8
            ? const Color(0xFFD08A2C)
            : s.primary;

        return ListView(
          key: const PageStorageKey('ozet'),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            // Bakiye: koyu yeşil vurgu kartı
            VurguKarti(
              desen: Icons.spa_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Toplam bakiye',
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
                      paraYaz(d.bakiye),
                      style: yazi.displaySmall?.copyWith(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: CamHap(
                          ikon: Icons.south_west_rounded,
                          baslik: 'Bu ay gelir',
                          deger: paraYaz(d.buAyGelir),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: CamHap(
                          ikon: Icons.north_east_rounded,
                          baslik: 'Bu ay gider',
                          deger: paraYaz(d.buAyGider),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Bütçe: halka gösterge, gelir tipine göre kişiselleşir
            BolumKarti(
              baslik: 'Bu ayın bütçesi',
              ikon: Icons.donut_large_rounded,
              sag: Etiket(
                d.profil.gelirTipi == GelirTipi.sabit
                    ? 'Maaşa ${d.maasaKalanGun} gün'
                    : 'Düzensiz gelir',
                renk: s.primary,
                ikon: d.profil.gelirTipi == GelirTipi.sabit
                    ? Icons.event_repeat_rounded
                    : Icons.shuffle_rounded,
              ),
              child: Row(
                children: [
                  HalkaIlerleme(
                    deger: kullanim,
                    boyut: 92,
                    kalinlik: 11,
                    renk: butceRengi,
                    orta: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '%${(kullanim * 100).round()}',
                          style: yazi.titleLarge?.copyWith(color: butceRengi),
                        ),
                        Text('kullanıldı', style: yazi.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${paraYaz(d.buAyGider)} / ${paraYaz(d.etkinButce)}',
                          style: yazi.bodyMedium?.copyWith(
                            color: s.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Bugün güvenle harcayabileceğin',
                          style: yazi.bodySmall,
                        ),
                        Text(
                          paraYaz(d.gunlukGuvenliLimit),
                          style: yazi.titleLarge?.copyWith(color: s.primary),
                        ),
                        if (d.profil.gelirTipi == GelirTipi.duzensiz)
                          Text(
                            '3 ay ortalama gelir: ${paraYaz(d.son3AyOrtalamaGelir)}',
                            style: yazi.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Yapay zekâ uyarıları: her biri kendi renginde yumuşak bir kutu
            BolumKarti(
              baslik: 'Akıllı uyarılar',
              ikon: Icons.auto_awesome_rounded,
              child: uyarilar.isEmpty
                  ? Text('Her şey yolunda 🎉', style: yazi.bodyLarge)
                  : Column(
                      children: [for (final u in uyarilar) _UyariSatiri(u)],
                    ),
            ),

            // Cepi özeti: küçük ağaç
            _CepiKarti(onTap: () => sekmeyeGit(3)),

            // Son işlemler
            BolumKarti(
              baslik: 'Son işlemler',
              ikon: Icons.receipt_long_rounded,
              sag: TextButton(
                onPressed: () => sekmeyeGit(1),
                child: const Text('Tümü'),
              ),
              child: d.islemler.isEmpty
                  ? const Text('Henüz kayıt yok.')
                  : Column(
                      children: [
                        for (final i in d.islemler.take(4)) IslemSatiri(i),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _UyariSatiri extends StatelessWidget {
  final Uyari u;
  const _UyariSatiri(this.u);

  @override
  Widget build(BuildContext context) {
    final (renk, ikon) = switch (u.seviye) {
      UyariSeviyesi.tehlike => (giderRengi, Icons.error_rounded),
      UyariSeviyesi.dikkat => (const Color(0xFFC07D1E), Icons.warning_rounded),
      UyariSeviyesi.bilgi => (
        Theme.of(context).colorScheme.primary,
        Icons.lightbulb_rounded,
      ),
    };
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: renk.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IkonKutusu(ikon, renk: renk, boyut: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(u.mesaj),
            ),
          ),
        ],
      ),
    );
  }
}

class _CepiKarti extends StatelessWidget {
  final VoidCallback onTap;
  const _CepiKarti({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final yazi = Theme.of(context).textTheme;
    final asama = cepiAsamalari[cepiAsamasi(d.cepiXp)];
    final m = d.cepiMutluluk;
    const yaprak = Color(0xFF3A7D32);
    final kutu = yumusakKutu(context);
    // Gölge dışarıda, renk ve dokunma efekti Material'da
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
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFE3F1F7), Color(0xFFEAF4E4)],
                      ),
                    ),
                    child: CepiAgaci(
                      buyume: cepiBuyume(d.cepiXp),
                      mutluluk: m,
                      meyveler: [for (final h in d.hedefler) h.oran],
                      boyut: 92,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Cepi', style: yazi.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          '${asama.ad} • Mutluluk %$m',
                          style: yazi.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        YumusakCubuk(deger: m / 100, renk: yaprak, kalinlik: 8),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gelir/gider satırı: kategori renginde simge kutusu, açıklama, tutar.
class IslemSatiri extends StatelessWidget {
  final Islem i;
  final bool tarihli;
  const IslemSatiri(this.i, {super.key, this.tarihli = true});

  @override
  Widget build(BuildContext context) {
    final yazi = Theme.of(context).textTheme;
    final alt = [
      if (i.aciklama.isNotEmpty) i.kategori,
      tarihli ? gunBasligi(i.tarih) : saatYaz(i.tarih),
      ?i.yer,
      if (i.kaynak == 'fis') 'fiş',
      if (i.kaynak == 'sms') 'SMS',
    ].join(' • ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          IkonKutusu(
            kategoriIkonu(i.kategori),
            renk: kategoriRengi(i.kategori),
            boyut: 42,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  i.aciklama.isEmpty ? i.kategori : i.aciklama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: yazi.titleSmall,
                ),
                Text(
                  alt,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: yazi.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${i.gelirMi ? '+' : '-'}${paraYaz(i.tutar)}',
            style: yazi.titleSmall?.copyWith(
              color: i.gelirMi ? gelirRengi : giderRengi,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
