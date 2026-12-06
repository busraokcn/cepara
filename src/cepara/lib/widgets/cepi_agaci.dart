// Cepi: küçük bir fidan olarak başlar, her kayıtta, her birikimde ve
// vazgeçilen her istekte biraz büyür, sonunda koca bir çınara dönüşür.
// Birikim hedefleri ağaçta meyve olur; hedefe yaklaştıkça meyve olgunlaşır.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Büyüme aşamaları ve her birine ulaşmak için gereken toplam XP.
const cepiAsamalari = <({String ad, int xp})>[
  (ad: 'Fidan', xp: 0),
  (ad: 'Genç fidan', xp: 40),
  (ad: 'Küçük ağaç', xp: 120),
  (ad: 'Ağaç', xp: 280),
  (ad: 'Ulu ağaç', xp: 550),
  (ad: 'Koca çınar', xp: 1000),
];

/// 0 (fidan) ile 5 (koca çınar) arasında sürekli büyüme değeri:
/// her XP ağacı biraz daha büyütür.
double cepiBuyume(int xp) {
  for (var i = cepiAsamalari.length - 1; i >= 0; i--) {
    final a = cepiAsamalari[i];
    if (xp < a.xp) continue;
    if (i == cepiAsamalari.length - 1) return i.toDouble();
    final b = cepiAsamalari[i + 1];
    return i + (xp - a.xp) / (b.xp - a.xp);
  }
  return 0;
}

int cepiAsamasi(int xp) => cepiBuyume(xp).floor();

/// Mutluluğa göre Cepi'nin söylediği söz.
String cepiSozu(int mutluluk) => mutluluk >= 80
    ? 'Yapraklarım parlıyor! Harika gidiyorsun.'
    : mutluluk >= 60
    ? 'Güneş yüzümü görüyor, böyle devam!'
    : mutluluk >= 40
    ? 'Biraz susadım, bütçeye dikkat edelim.'
    : mutluluk >= 20
    ? 'Yapraklarım sararıyor... Birikime biraz para ekler misin?'
    : 'Kuruyorum! Bütçe alarmı, bana yardım et!';

/// Hedefin doluluğuna göre meyve rengi: ham yeşil → sarı → olgun kırmızı;
/// tamamlanan hedef altın sarısı.
Color meyveRengi(double oran) {
  if (oran >= 1) return const Color(0xFFF2B53A);
  if (oran < 0.5) {
    return Color.lerp(
      const Color(0xFF8CC657),
      const Color(0xFFF0B640),
      oran * 2,
    )!;
  }
  return Color.lerp(
    const Color(0xFFF0B640),
    const Color(0xFFE4574B),
    (oran - 0.5) * 2,
  )!;
}

/// Ağacın çizimi. [buyume] değiştiğinde ağaç yumuşakça büyür.
class CepiAgaci extends StatelessWidget {
  final double buyume; // 0..5
  final int mutluluk; // 0..100: yaprakların rengi, güneş ya da bulut
  final List<double> meyveler; // hedeflerin doluluk oranları (0..1)
  final bool sahne; // gökyüzü (güneş/bulut) ve geniş çimen çizilsin mi
  final double boyut;
  final bool animasyon;

  const CepiAgaci({
    super.key,
    required this.buyume,
    this.mutluluk = 80,
    this.meyveler = const [],
    this.sahne = false,
    this.boyut = 200,
    this.animasyon = true,
  });

  @override
  Widget build(BuildContext context) {
    Widget ciz(double g) => CustomPaint(
      size: Size.square(boyut),
      painter: _AgacRessami(g, mutluluk, meyveler, sahne),
    );
    if (!animasyon) return ciz(buyume);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: math.max(0, buyume - 0.5), end: buyume),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOutCubic,
      builder: (_, g, _) => ciz(g),
    );
  }
}

class _AgacRessami extends CustomPainter {
  final double g;
  final int mutluluk;
  final List<double> meyveler;
  final bool sahne;
  _AgacRessami(this.g, this.mutluluk, this.meyveler, this.sahne);

  static const _govde = Color(0xFF8A5A3C);
  static const _govdeKoyu = Color(0xFF6B432C);
  static const _filizYesili = Color(0xFF6E9A4A);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final t = (g / 5).clamp(0.0, 1.0); // olgunluk 0..1
    final saglik = mutluluk / 100;
    final zeminY = h * 0.84;
    final mx = w / 2;

    final acikYaprak = Color.lerp(
      const Color(0xFFCBC266),
      const Color(0xFF63B259),
      saglik,
    )!;
    final koyuYaprak = Color.lerp(
      const Color(0xFF9E9541),
      const Color(0xFF2F7A3E),
      saglik,
    )!;

    // ---- Gökyüzü: mutluysa güneş, üzgünse bulut ----
    if (sahne) {
      if (mutluluk >= 45) {
        final gunes = Offset(w * 0.82, h * 0.17);
        canvas.drawCircle(
          gunes,
          w * 0.11,
          Paint()..color = const Color(0xFFFFD36E).withValues(alpha: 0.25),
        );
        canvas.drawCircle(
          gunes,
          w * 0.065,
          Paint()..color = const Color(0xFFFFCF5C),
        );
      } else {
        final bulut = Paint()..color = Colors.white.withValues(alpha: 0.92);
        final b = Offset(w * 0.78, h * 0.18);
        canvas.drawCircle(b, w * 0.06, bulut);
        canvas.drawCircle(b + Offset(-w * 0.065, w * 0.02), w * 0.045, bulut);
        canvas.drawCircle(b + Offset(w * 0.065, w * 0.025), w * 0.042, bulut);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              b.dx - w * 0.11,
              b.dy + w * 0.01,
              w * 0.22,
              w * 0.055,
            ),
            Radius.circular(w * 0.03),
          ),
          bulut,
        );
      }
    }

    // ---- Çimenli tepe ----
    final cimen = Color.lerp(
      const Color(0xFFC9C58A),
      const Color(0xFFA6D094),
      saglik,
    )!;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(mx, zeminY + h * (sahne ? 0.14 : 0.1)),
        width: w * (sahne ? 1.7 : 0.82),
        height: h * (sahne ? 0.34 : 0.26),
      ),
      Paint()..color = cimen,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(mx, zeminY + h * 0.085),
        width: w * (sahne ? 1.0 : 0.6),
        height: h * 0.16,
      ),
      Paint()..color = Color.lerp(cimen, Colors.white, 0.18)!,
    );

    // ---- Gövde ----
    final govdeH = h * (0.2 + 0.3 * t);
    final govdeW = w * (0.016 + 0.044 * t);
    final tepeY = zeminY - govdeH;
    final govdeRengi = Color.lerp(
      _filizYesili,
      _govde,
      (t * 3).clamp(0.0, 1.0),
    )!;
    // Ağacın altındaki gölge
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(mx, zeminY + 2),
        width: govdeW * 7 + w * 0.08,
        height: h * 0.035,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.08),
    );
    final govde = Path()
      ..moveTo(mx - govdeW * 1.25, zeminY)
      ..quadraticBezierTo(
        mx - govdeW * 0.5,
        zeminY - govdeH * 0.35,
        mx - govdeW * 0.32,
        tepeY,
      )
      ..lineTo(mx + govdeW * 0.32, tepeY)
      ..quadraticBezierTo(
        mx + govdeW * 0.5,
        zeminY - govdeH * 0.35,
        mx + govdeW * 1.25,
        zeminY,
      )
      ..close();
    canvas.drawPath(govde, Paint()..color = govdeRengi);
    if (t > 0.25) {
      // Kabuk çizgisi
      canvas.drawLine(
        Offset(mx + govdeW * 0.15, zeminY - govdeH * 0.08),
        Offset(mx + govdeW * 0.05, zeminY - govdeH * 0.55),
        Paint()
          ..color = _govdeKoyu.withValues(alpha: 0.5)
          ..strokeWidth = govdeW * 0.18
          ..strokeCap = StrokeCap.round,
      );
    }

    // ---- Dallar ----
    final dalUclari = <({Offset uc, double aci})>[];
    if (t > 0.12) {
      final dalSayisi = 1 + (t * 3.2).floor();
      for (var i = 0; i < dalSayisi; i++) {
        final oran = 0.48 + i * (0.42 / dalSayisi);
        final y = zeminY - govdeH * oran;
        final uzunluk = govdeH * (0.42 - i * 0.05) * (0.55 + 0.45 * t);
        final aci = 0.78 - i * 0.1;
        for (final yon in [-1.0, 1.0]) {
          final uc = Offset(
            mx + yon * math.sin(aci) * uzunluk,
            y - math.cos(aci) * uzunluk,
          );
          final dal = Path()
            ..moveTo(mx, y)
            ..quadraticBezierTo(
              mx + yon * uzunluk * 0.55,
              y - uzunluk * 0.1,
              uc.dx,
              uc.dy,
            );
          canvas.drawPath(
            dal,
            Paint()
              ..style = PaintingStyle.stroke
              ..color = govdeRengi
              ..strokeWidth = math.max(1.5, govdeW * 0.55 * (1 - i * 0.15))
              ..strokeCap = StrokeCap.round,
          );
          dalUclari.add((uc: uc, aci: yon * aci));
        }
      }
    }

    // ---- Fidan yaprakları (taç çıkınca yavaşça kaybolur) ----
    final yaprakAlfa = (1 - (t - 0.24) / 0.12).clamp(0.0, 1.0);
    if (yaprakAlfa > 0) {
      final boy = w * (0.11 + 0.04 * t);
      final ac = acikYaprak.withValues(alpha: yaprakAlfa);
      final ko = koyuYaprak.withValues(alpha: yaprakAlfa);
      // Gövdenin tepesinde iki yaprak
      _yaprak(canvas, Offset(mx, tepeY), -math.pi / 2 - 0.65, boy, ac, ko);
      _yaprak(canvas, Offset(mx, tepeY), -math.pi / 2 + 0.65, boy, ko, ac);
      // Fidan dönemindeki küçük yan yapraklar (büyüdükçe sayısı artar)
      final yanSayisi = math.min(3, 1 + (t * 18).floor());
      for (var i = 0; i < yanSayisi; i++) {
        final y = zeminY - govdeH * (0.35 + i * 0.18);
        final yon = i.isEven ? -1.0 : 1.0;
        _yaprak(
          canvas,
          Offset(mx, y),
          -math.pi / 2 + yon * 1.05,
          boy * 0.75,
          i.isEven ? ko : ac,
          i.isEven ? ac : ko,
        );
      }
      for (final d in dalUclari) {
        _yaprak(canvas, d.uc, -math.pi / 2 + d.aci * 1.2, boy * 0.85, ac, ko);
      }
    }

    // ---- Taç: yumuşak, iç içe yaprak bulutları ----
    final tacAlfa = ((t - 0.24) / 0.12).clamp(0.0, 1.0);
    final R = w * (0.12 + 0.21 * t);
    final tacMerkez = Offset(mx, tepeY + R * 0.12);
    if (tacAlfa > 0) {
      const toplar = [
        (0.0, -0.05, 0.62),
        (-0.5, 0.12, 0.48),
        (0.5, 0.12, 0.48),
        (-0.27, -0.4, 0.46),
        (0.29, -0.38, 0.46),
        (0.0, 0.32, 0.5),
        (-0.74, 0.36, 0.36),
        (0.74, 0.36, 0.36),
        (0.0, -0.66, 0.38),
      ];
      final adet = (4 + t * 6).round().clamp(4, toplar.length);
      final koyu = Paint()..color = koyuYaprak;
      final acik = Paint()..color = acikYaprak;
      final parlak = Paint()
        ..color = Color.lerp(
          acikYaprak,
          Colors.white,
          0.35,
        )!.withValues(alpha: 0.55);
      // Tacı ayrı bir katmanda çizip bütün olarak saydamlaştır
      if (tacAlfa < 1) {
        canvas.saveLayer(
          null,
          Paint()..color = Colors.white.withValues(alpha: tacAlfa),
        );
      }
      for (var i = 0; i < adet; i++) {
        final (dx, dy, r) = toplar[i];
        canvas.drawCircle(
          tacMerkez + Offset(dx * R, dy * R + R * 0.08),
          r * R,
          koyu,
        );
      }
      for (var i = 0; i < adet; i++) {
        final (dx, dy, r) = toplar[i];
        canvas.drawCircle(
          tacMerkez + Offset(dx * R - R * 0.04, dy * R - R * 0.05),
          r * R * 0.84,
          acik,
        );
      }
      for (var i = 0; i < math.min(adet, 5); i++) {
        final (dx, dy, r) = toplar[i];
        canvas.drawCircle(
          tacMerkez + Offset(dx * R - r * R * 0.35, dy * R - r * R * 0.4),
          r * R * 0.22,
          parlak,
        );
      }
      if (tacAlfa < 1) canvas.restore();
    }

    // ---- Meyveler: her birikim hedefi bir meyve ----
    if (tacAlfa > 0.5 && meyveler.isNotEmpty) {
      const yerler = [
        (-0.42, 0.12),
        (0.42, 0.02),
        (0.04, 0.34),
        (-0.16, -0.3),
        (0.5, 0.4),
        (-0.62, 0.44),
        (0.22, -0.16),
        (-0.04, -0.02),
      ];
      for (var i = 0; i < math.min(meyveler.length, yerler.length); i++) {
        final oran = meyveler[i].clamp(0.0, 1.0);
        final (dx, dy) = yerler[i];
        final p = tacMerkez + Offset(dx * R, dy * R);
        final r = w * (0.02 + 0.016 * oran) * (0.65 + 0.35 * t);
        final renk = meyveRengi(oran);
        canvas.drawLine(
          p + Offset(0, -r * 0.8),
          p + Offset(r * 0.25, -r * 1.5),
          Paint()
            ..color = _govdeKoyu
            ..strokeWidth = math.max(1, r * 0.22)
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          p + Offset(0, r * 0.25),
          r,
          Paint()..color = Colors.black.withValues(alpha: 0.12),
        );
        canvas.drawCircle(p, r, Paint()..color = renk);
        canvas.drawCircle(
          p + Offset(-r * 0.35, -r * 0.35),
          r * 0.3,
          Paint()..color = Colors.white.withValues(alpha: 0.5),
        );
        if (oran >= 1) _parilti(canvas, p + Offset(r * 1.3, -r * 1.1), r * 0.9);
      }
    }
  }

  /// Dört köşeli küçük beyaz parıltı.
  void _parilti(Canvas c, Offset m, double b) {
    final p = Path()
      ..moveTo(m.dx, m.dy - b)
      ..quadraticBezierTo(m.dx, m.dy, m.dx + b, m.dy)
      ..quadraticBezierTo(m.dx, m.dy, m.dx, m.dy + b)
      ..quadraticBezierTo(m.dx, m.dy, m.dx - b, m.dy)
      ..quadraticBezierTo(m.dx, m.dy, m.dx, m.dy - b)
      ..close();
    c.drawPath(p, Paint()..color = Colors.white.withValues(alpha: 0.95));
  }

  /// Badem biçiminde, ortası damarlı bir yaprak.
  void _yaprak(
    Canvas c,
    Offset kok,
    double aci,
    double boy,
    Color renk,
    Color damar,
  ) {
    c.save();
    c.translate(kok.dx, kok.dy);
    c.rotate(aci);
    final p = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(boy * 0.45, -boy * 0.38, boy, 0)
      ..quadraticBezierTo(boy * 0.45, boy * 0.38, 0, 0)
      ..close();
    c.drawPath(p, Paint()..color = renk);
    c.drawLine(
      Offset(boy * 0.1, 0),
      Offset(boy * 0.8, 0),
      Paint()
        ..color = damar.withValues(alpha: damar.a * 0.6)
        ..strokeWidth = math.max(0.8, boy * 0.05)
        ..strokeCap = StrokeCap.round,
    );
    c.restore();
  }

  @override
  bool shouldRepaint(_AgacRessami e) =>
      e.g != g ||
      e.mutluluk != mutluluk ||
      e.sahne != sahne ||
      !_ayniListe(e.meyveler, meyveler);

  static bool _ayniListe(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
