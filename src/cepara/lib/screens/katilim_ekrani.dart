import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/katilim.dart';
import '../tasarim.dart';
import '../ui_ortak.dart';

/// Katılım bankacılığı sistemi:
/// - Faizsiz (murabaha) finansman hesaplayıcı ve başvuru
/// - Kredi (finansman) onay durumu takibi
/// - Tahmini KKB kredi notu
class KatilimEkrani extends StatelessWidget {
  const KatilimEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: BolumSayfasi(
        bolum: Bolum.katilim,
        baslik: 'Katılım bankacılığı',
        altBaslik: 'Faizsiz finansman, başvuru ve kredi notu',
        alt: const _HapSekmeler(),
        govde: (context) => const TabBarView(
          children: [
            _FinansmanSekmesi(),
            _BasvurularSekmesi(),
            _KrediNotuSekmesi(),
          ],
        ),
      ),
    );
  }
}

/// Başlığın altında, hap biçimli üç sekme.
class _HapSekmeler extends StatelessWidget implements PreferredSizeWidget {
  const _HapSekmeler();

  @override
  Size get preferredSize => const Size.fromHeight(62);

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Container(
        height: 48,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: s.surface.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(99),
        ),
        child: const TabBar(
          tabs: [
            Tab(text: 'Finansman'),
            Tab(text: 'Başvurularım'),
            Tab(text: 'Kredi notu'),
          ],
        ),
      ),
    );
  }
}

class _FinansmanSekmesi extends StatefulWidget {
  const _FinansmanSekmesi();

  @override
  State<_FinansmanSekmesi> createState() => _FinansmanSekmesiState();
}

class _FinansmanSekmesiState extends State<_FinansmanSekmesi> {
  final _urun = TextEditingController(text: 'Telefon');
  final _tutar = TextEditingController(text: '30000');
  final _oran = TextEditingController(text: '2,5');
  double _vade = 12;

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final tutar = sayiOku(_tutar.text) ?? 0;
    final oran = sayiOku(_oran.text) ?? 0;
    final h = murabahaHesapla(
      tutar: tutar,
      vadeAy: _vade.round(),
      aylikKarOrani: oran,
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const BolumKarti(
          baslik: 'Nasıl çalışır?',
          ikon: Icons.lightbulb_rounded,
          child: Text(
            'Katılım bankacılığında faiz yoktur. Banka almak istediğin ürünü satın alır ve '
            'üzerine baştan belli, SABİT bir kâr payı ekleyerek sana taksitle satar (murabaha). '
            'Toplam borcun sözleşmede belirlenir, sonradan artmaz.',
          ),
        ),
        BolumKarti(
          baslik: 'Finansman hesapla',
          ikon: Icons.calculate_rounded,
          child: Column(
            children: [
              TextField(
                controller: _urun,
                decoration: const InputDecoration(labelText: 'Ürün / amaç'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _tutar,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Ürün bedeli (₺)'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _oran,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Aylık kâr payı oranı (%)',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('Vade', style: Theme.of(context).textTheme.titleSmall),
                  Expanded(
                    child: Slider(
                      value: _vade,
                      min: 3,
                      max: 48,
                      divisions: 15,
                      label: '${_vade.round()} ay',
                      onChanged: (v) => setState(() => _vade = v),
                    ),
                  ),
                  Etiket(
                    '${_vade.round()} ay',
                    renk: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Sonuç paneli
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary
                      .withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    Text(
                      'Aylık taksit',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      paraYaz(h.aylikTaksit),
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                    const SizedBox(height: 10),
                    _Satir('Ürün bedeli', paraYaz(h.maliyet)),
                    _Satir('Sabit kâr payı', paraYaz(h.toplamKar)),
                    _Satir(
                      'Toplam geri ödeme',
                      paraYaz(h.toplamBorc),
                      kalin: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.send_rounded),
                  label: const Text('Ön başvuru yap'),
                  onPressed: tutar <= 0
                      ? null
                      : () {
                          final b = KrediBasvurusu(
                            urun: _urun.text.trim().isEmpty
                                ? 'Finansman'
                                : _urun.text.trim(),
                            tutar: tutar,
                            vadeAy: _vade.round(),
                            aylikKarOrani: oran,
                          );
                          d.basvuruEkle(b);
                          bilgiGoster(
                            context,
                            'Başvuru alındı, inceleniyor... "Başvurularım" sekmesine bak.',
                          );
                          // Bankanın değerlendirmesini taklit et (birkaç saniye sonra)
                          Future.delayed(const Duration(seconds: 3), () {
                            d.basvuruGuncelle(basvuruDegerlendir(d, b));
                          });
                        },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BasvurularSekmesi extends StatelessWidget {
  const _BasvurularSekmesi();

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    if (d.basvurular.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.description_rounded,
              size: 52,
              color: Theme.of(context).colorScheme.primary
                  .withValues(alpha: 0.4),
            ),
            const SizedBox(height: 8),
            const Text('Henüz başvurun yok.'),
          ],
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        if (d.aylikTaksitYuku > 0)
          BolumKarti(
            child: Text(
              'Aktif aylık taksit yükün: ${paraYaz(d.aylikTaksitYuku)}',
            ),
          ),
        for (final b in d.basvurular)
          BolumKarti(
            baslik: '${b.urun} • ${paraYaz(b.tutar)}',
            sag: switch (b.durum) {
              BasvuruDurumu.inceleniyor => const Etiket(
                'İnceleniyor',
                renk: Color(0xFFC07D1E),
                ikon: Icons.hourglass_top_rounded,
              ),
              BasvuruDurumu.onaylandi => const Etiket(
                'Onaylandı',
                renk: gelirRengi,
                ikon: Icons.check_circle_rounded,
              ),
              BasvuruDurumu.reddedildi => const Etiket(
                'Reddedildi',
                renk: giderRengi,
                ikon: Icons.cancel_rounded,
              ),
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Durum adımları
                Row(
                  children: [
                    const _Adim('Başvuru', true),
                    const _Cizgi(true),
                    const _Adim('İnceleme', true),
                    _Cizgi(b.durum != BasvuruDurumu.inceleniyor),
                    _Adim('Sonuç', b.durum != BasvuruDurumu.inceleniyor),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${b.vadeAy} ay • aylık %${sayiYaz(b.aylikKarOrani)} kâr payı • ${tarihYaz(b.tarih)}',
                ),
                if (b.aciklama.isNotEmpty) Text(b.aciklama),
                if (b.durum == BasvuruDurumu.inceleniyor)
                  TextButton(
                    onPressed: () =>
                        d.basvuruGuncelle(basvuruDegerlendir(d, b)),
                    child: const Text('Durumu yenile'),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _KrediNotuSekmesi extends StatelessWidget {
  const _KrediNotuSekmesi();

  @override
  Widget build(BuildContext context) {
    final n = krediNotuTahminEt(Cepara.of(context));
    final yazi = Theme.of(context).textTheme;
    final renk = n.puan >= 1200
        ? gelirRengi
        : n.puan >= 900
        ? const Color(0xFFC07D1E)
        : giderRengi;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        BolumKarti(
          baslik: 'Tahmini kredi notun',
          ikon: Icons.speed_rounded,
          child: Center(
            child: SizedBox(
              width: 260,
              height: 150,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: n.puan / 1900),
                    duration: const Duration(milliseconds: 1200),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => CustomPaint(
                      size: const Size(260, 150),
                      painter: _NotGostergesi(v),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${n.puan}',
                        style: yazi.displaySmall?.copyWith(color: renk),
                      ),
                      Etiket('/ 1900 • ${n.seviye}', renk: renk),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        BolumKarti(
          baslik: 'Notunu etkileyenler',
          ikon: Icons.insights_rounded,
          child: n.etkenler.isEmpty
              ? const Text('Yeterli veri yok.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in n.etkenler)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          e,
                          style: yazi.bodyMedium?.copyWith(height: 1.4),
                        ),
                      ),
                  ],
                ),
        ),
        const BolumKarti(
          baslik: 'Önemli',
          ikon: Icons.info_rounded,
          child: Text(
            'Bu not, uygulamaya girdiğin verilerden hesaplanan bir TAHMİNDİR. '
            'Resmi KKB / Findeks notunu sorgulamak için bankanın ya da Findeks\'in kendi '
            'uygulamasını kullanman gerekir. Cepara\'ya resmi sorgulama ileride, kurum '
            'anlaşması ve senin açık onayınla eklenebilir.',
          ),
        ),
      ],
    );
  }
}

/// Kırmızıdan yeşile yarım daire kredi notu göstergesi.
class _NotGostergesi extends CustomPainter {
  final double deger; // 0..1
  _NotGostergesi(this.deger);

  @override
  void paint(Canvas canvas, Size size) {
    const kalinlik = 18.0;
    final r = size.width / 2 - kalinlik;
    final merkez = Offset(size.width / 2, size.height - 6);
    final alan = Rect.fromCircle(center: merkez, radius: r);
    final iz = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = kalinlik
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        startAngle: math.pi,
        endAngle: math.pi * 2,
        colors: [giderRengi, Color(0xFFE0A33A), gelirRengi],
      ).createShader(alan);
    // Soluk zemin yayı
    canvas.drawArc(
      alan,
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = kalinlik
        ..strokeCap = StrokeCap.round
        ..color = Colors.black.withValues(alpha: 0.06),
    );
    if (deger > 0) {
      canvas.drawArc(alan, math.pi, math.pi * deger.clamp(0, 1), false, iz);
    }
    // İbre ucu
    final aci = math.pi + math.pi * deger.clamp(0, 1);
    final uc = merkez + Offset(math.cos(aci) * r, math.sin(aci) * r);
    canvas.drawCircle(uc, kalinlik * 0.62, Paint()..color = Colors.white);
    canvas.drawCircle(
      uc,
      kalinlik * 0.36,
      Paint()..color = const Color(0xFF1F4E6E),
    );
  }

  @override
  bool shouldRepaint(_NotGostergesi e) => e.deger != deger;
}

class _Satir extends StatelessWidget {
  final String sol, sag;
  final bool kalin;
  const _Satir(this.sol, this.sag, {this.kalin = false});

  @override
  Widget build(BuildContext context) {
    final stil = TextStyle(fontWeight: kalin ? FontWeight.bold : null);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(sol, style: stil)),
          Text(sag, style: stil),
        ],
      ),
    );
  }
}

class _Adim extends StatelessWidget {
  final String ad;
  final bool tamam;
  const _Adim(this.ad, this.tamam);

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: tamam ? s.primary : s.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: tamam
              ? Icon(Icons.check_rounded, size: 16, color: s.onPrimary)
              : null,
        ),
        const SizedBox(height: 4),
        Text(ad, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _Cizgi extends StatelessWidget {
  final bool tamam;
  const _Cizgi(this.tamam);

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        height: 4,
        margin: const EdgeInsets.only(bottom: 18, left: 4, right: 4),
        decoration: BoxDecoration(
          color: tamam ? s.primary : s.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}
