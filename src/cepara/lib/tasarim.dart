// Cepara'nın görünümü: renkler, yazı tipi, yumuşak köşeler ve
// her bölümün kendine özgü teması.
//
// Kural: Ana renk koyu yeşil, zemin açık. Her bölüm (Birikim, Harita,
// Asistan...) kendi adına yakışan bir renk ve desen alır; yapı aynı kalır,
// böylece uygulama hem tutarlı hem de her yerde farklı hissettirir.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';

/// Varsayılan ana renk: orman yeşili.
const ormanYesili = Color(0xFF1F5E3B);

/// Ayarlar'da seçilebilen ana renkler (hepsi koyu yeşil tonları).
const markaRenkleri = <int, String>{
  0xFF1F5E3B: 'Orman',
  0xFF24584A: 'Çam',
  0xFF475A22: 'Zeytin',
  0xFF2C6A5C: 'Okaliptüs',
  0xFF173F2B: 'Gece',
};

/// Profildeki renk listede yoksa (eski sürümden kalma) orman yeşili kullanılır.
Color markaRengi(int deger) =>
    markaRenkleri.containsKey(deger) ? Color(deger) : ormanYesili;

/// Tutar renkleri: kırmızı/yeşil yerine daha yumuşak tonlar.
const gelirRengi = Color(0xFF2E7D4F);
const giderRengi = Color(0xFFC0533A);

/// Uygulamanın bölümleri: her birinin kendi rengi, simgesi ve deseni var.
enum Bolum {
  ozet(ormanYesili, Icons.spa_rounded, [
    Icons.spa_rounded,
    Icons.eco_rounded,
    Icons.grass_rounded,
  ]),
  gelirGider(Color(0xFF1D6466), Icons.swap_vert_rounded, [
    Icons.receipt_long_rounded,
    Icons.north_east_rounded,
    Icons.south_west_rounded,
  ]),
  birikim(Color(0xFF8A6214), Icons.savings_rounded, [
    Icons.savings_rounded,
    Icons.toll_rounded,
    Icons.monetization_on_rounded,
  ]),
  cepi(Color(0xFF3A7D32), Icons.park_rounded, [
    Icons.park_rounded,
    Icons.eco_rounded,
    Icons.wb_sunny_rounded,
  ]),
  dahaFazla(Color(0xFF4F5D47), Icons.grid_view_rounded, [
    Icons.widgets_rounded,
    Icons.auto_awesome_rounded,
    Icons.favorite_rounded,
  ]),
  harita(Color(0xFFA34B26), Icons.local_fire_department_rounded, [
    Icons.local_fire_department_rounded,
    Icons.place_rounded,
    Icons.schedule_rounded,
  ]),
  asistan(Color(0xFF5B4E9C), Icons.auto_awesome_rounded, [
    Icons.auto_awesome_rounded,
    Icons.chat_bubble_rounded,
    Icons.lightbulb_rounded,
  ]),
  istek(Color(0xFF9B3F60), Icons.favorite_rounded, [
    Icons.favorite_rounded,
    Icons.hourglass_bottom_rounded,
    Icons.shopping_bag_rounded,
  ]),
  katilim(Color(0xFF1F4E6E), Icons.account_balance_rounded, [
    Icons.account_balance_rounded,
    Icons.handshake_rounded,
    Icons.verified_rounded,
  ]),
  ayarlar(Color(0xFF55605A), Icons.tune_rounded, [
    Icons.tune_rounded,
    Icons.palette_rounded,
    Icons.settings_rounded,
  ]);

  final Color renk;
  final IconData ikon;
  final List<IconData> desen;
  const Bolum(this.renk, this.ikon, this.desen);
}

// ---------------------------------------------------------------------------
// Tema
// ---------------------------------------------------------------------------

final _temaOnbellegi = <String, ThemeData>{};

/// [tohum] renginden yumuşak, köşesiz bir tema üretir (aynı renk için bir kez).
ThemeData temaOlustur(Color tohum, Brightness parlaklik) =>
    _temaOnbellegi.putIfAbsent(
      '${tohum.toARGB32()}-${parlaklik.name}',
      () => _temaKur(tohum, parlaklik),
    );

/// Bir bölümün teması: Özet ana rengi, diğerleri kendi rengini kullanır.
ThemeData bolumTemasi(BuildContext context, Bolum bolum) {
  final tohum = bolum == Bolum.ozet
      ? markaRengi(Cepara.of(context).profil.temaRengi)
      : bolum.renk;
  return temaOlustur(tohum, Theme.of(context).brightness);
}

ThemeData _temaKur(Color tohum, Brightness parlaklik) {
  final acik = parlaklik == Brightness.light;
  final s = ColorScheme.fromSeed(
    seedColor: tohum,
    brightness: parlaklik,
    // Açık temada rengi olduğu gibi kullan (koyu yeşil gerçekten koyu kalsın)
    primary: acik ? tohum : null,
    onPrimary: acik ? Colors.white : null,
  );
  final temel = ThemeData(colorScheme: s, fontFamily: 'Nunito');
  final y = temel.textTheme;
  final yazi = y.copyWith(
    displaySmall: y.displaySmall?.copyWith(
      fontWeight: FontWeight.w900,
      letterSpacing: -0.5,
    ),
    headlineLarge: y.headlineLarge?.copyWith(
      fontWeight: FontWeight.w900,
      letterSpacing: -0.5,
    ),
    headlineMedium: y.headlineMedium?.copyWith(
      fontWeight: FontWeight.w900,
      letterSpacing: -0.4,
    ),
    headlineSmall: y.headlineSmall?.copyWith(
      fontWeight: FontWeight.w900,
      letterSpacing: -0.3,
    ),
    titleLarge: y.titleLarge?.copyWith(fontWeight: FontWeight.w800),
    titleMedium: y.titleMedium?.copyWith(fontWeight: FontWeight.w800),
    titleSmall: y.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    labelLarge: y.labelLarge?.copyWith(
      fontWeight: FontWeight.w800,
      letterSpacing: 0.2,
    ),
    labelMedium: y.labelMedium?.copyWith(fontWeight: FontWeight.w700),
    bodyLarge: y.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
    bodyMedium: y.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
    bodySmall: y.bodySmall?.copyWith(
      fontWeight: FontWeight.w600,
      color: s.onSurfaceVariant,
    ),
  );
  final kart = acik ? s.surfaceContainerLowest : s.surfaceContainerHigh;
  RoundedRectangleBorder yuvarlak(double r) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));
  const hap = StadiumBorder(); // "hap" biçimli, keskin köşesi olmayan düğme

  return temel.copyWith(
    textTheme: yazi,
    scaffoldBackgroundColor: s.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: s.surface,
      foregroundColor: s.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: yazi.titleLarge?.copyWith(color: s.onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: kart,
      margin: EdgeInsets.zero,
      shape: yuvarlak(24),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: hap,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        textStyle: yazi.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: hap,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        side: BorderSide(color: s.outlineVariant),
        textStyle: yazi.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: hap, textStyle: yazi.labelLarge),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        shape: hap,
        elevation: 0,
        textStyle: yazi.labelLarge,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: s.primary,
      foregroundColor: s.onPrimary,
      elevation: 3,
      highlightElevation: 5,
      shape: hap,
      extendedTextStyle: yazi.labelLarge,
      extendedPadding: const EdgeInsets.symmetric(horizontal: 22),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: acik
          ? Color.alphaBlend(
              s.primary.withValues(alpha: 0.05),
              s.surfaceContainerLow,
            )
          : s.surfaceContainerHighest,
      // Başlık kutunun içinde kalır; odaklanınca altta yumuşak, kavisli bir çizgi
      contentPadding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
      border: UnderlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      enabledBorder: UnderlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      focusedBorder: UnderlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: s.primary, width: 2.4),
      ),
      floatingLabelStyle: TextStyle(
        color: s.primary,
        fontWeight: FontWeight.w800,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: s.primary,
        selectedForegroundColor: s.onPrimary,
        side: BorderSide(color: s.outlineVariant),
        textStyle: yazi.labelLarge,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: hap,
      side: BorderSide.none,
      backgroundColor: acik
          ? Color.alphaBlend(s.primary.withValues(alpha: 0.07), kart)
          : s.surfaceContainerHighest,
      selectedColor: s.primary,
      checkmarkColor: s.onPrimary,
      // Seçili çipte yazı beyaz, seçili olmayanda koyu
      labelStyle: yazi.labelLarge?.copyWith(
        color: WidgetStateColor.resolveWith(
          (d) => d.contains(WidgetState.selected) ? s.onPrimary : s.onSurface,
        ),
      ),
      secondaryLabelStyle: yazi.labelLarge?.copyWith(color: s.onPrimary),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: kart,
      shape: yuvarlak(30),
      titleTextStyle: yazi.titleLarge?.copyWith(color: s.onSurface),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: kart,
      showDragHandle: true,
      dragHandleColor: s.outlineVariant,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: yuvarlak(18),
      backgroundColor: acik
          ? Color.lerp(s.primary, Colors.black, 0.35)
          : s.inverseSurface,
      contentTextStyle: yazi.bodyMedium?.copyWith(
        color: acik ? Colors.white : s.onInverseSurface,
        fontWeight: FontWeight.w700,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: kart,
      elevation: 0,
      height: 74,
      indicatorColor: s.primary.withValues(alpha: acik ? 0.14 : 0.3),
      indicatorShape: hap,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (d) => TextStyle(
          fontFamily: 'Nunito',
          fontSize: 12,
          fontWeight: d.contains(WidgetState.selected)
              ? FontWeight.w900
              : FontWeight.w700,
          color: d.contains(WidgetState.selected)
              ? s.primary
              : s.onSurfaceVariant,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (d) => IconThemeData(
          color: d.contains(WidgetState.selected)
              ? s.primary
              : s.onSurfaceVariant,
        ),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      indicator: BoxDecoration(
        color: s.primary,
        borderRadius: BorderRadius.circular(99),
      ),
      indicatorSize: TabBarIndicatorSize.tab,
      labelColor: s.onPrimary,
      unselectedLabelColor: s.onSurfaceVariant,
      labelStyle: yazi.labelLarge,
      unselectedLabelStyle: yazi.labelLarge,
      dividerHeight: 0,
      splashBorderRadius: BorderRadius.circular(99),
    ),
    listTileTheme: ListTileThemeData(shape: yuvarlak(16)),
    popupMenuTheme: PopupMenuThemeData(color: kart, shape: yuvarlak(18)),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: Color.lerp(s.primary, Colors.black, 0.4),
        borderRadius: BorderRadius.circular(10),
      ),
      textStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w700,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: s.outlineVariant.withValues(alpha: 0.5),
      space: 20,
    ),
  );
}

// ---------------------------------------------------------------------------
// Bölüm sayfası ve başlığı
// ---------------------------------------------------------------------------

/// Her bölümün iskeleti: kendi teması, kendi rengiyle yuvarlak başlık.
///
/// [govde] ve [fab], bölüm temasının içinde kurulur; bu yüzden ikisi de
/// `context` alan birer fonksiyondur (açılan pencereler de bölüm rengini alır).
class BolumSayfasi extends StatelessWidget {
  final Bolum bolum;
  final String baslik;
  final String? altBaslik;
  final List<Widget>? eylemler;
  final PreferredSizeWidget? alt;
  final Widget Function(BuildContext context) govde;
  final Widget Function(BuildContext context)? fab;

  const BolumSayfasi({
    super.key,
    required this.bolum,
    required this.baslik,
    required this.govde,
    this.altBaslik,
    this.eylemler,
    this.alt,
    this.fab,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: bolumTemasi(context, bolum),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: BolumBasligi(
            bolum: bolum,
            baslik: baslik,
            altBaslik: altBaslik,
            eylemler: eylemler,
            alt: alt,
          ),
          floatingActionButton: fab?.call(context),
          body: govde(context),
        ),
      ),
    );
  }
}

/// Bölüm rengine boyanmış, alt köşeleri yuvarlak, desenli başlık.
class BolumBasligi extends StatelessWidget implements PreferredSizeWidget {
  final Bolum bolum;
  final String baslik;
  final String? altBaslik;
  final List<Widget>? eylemler;
  final PreferredSizeWidget? alt;

  const BolumBasligi({
    super.key,
    required this.bolum,
    required this.baslik,
    this.altBaslik,
    this.eylemler,
    this.alt,
  });

  double get _yukseklik => altBaslik == null ? 76 : 92;

  @override
  Size get preferredSize =>
      Size.fromHeight(_yukseklik + (alt?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final acik = Theme.of(context).brightness == Brightness.light;
    final zemin = acik
        ? Color.alphaBlend(s.primary.withValues(alpha: 0.13), s.surface)
        : Color.alphaBlend(
            s.primary.withValues(alpha: 0.16),
            s.surfaceContainer,
          );
    final yaziRengi = acik
        ? Color.lerp(s.primary, Colors.black, 0.3)!
        : s.onSurface;
    final geriVar = Navigator.of(context).canPop();

    return AppBar(
      toolbarHeight: _yukseklik,
      backgroundColor: zemin,
      foregroundColor: yaziRengi,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      titleSpacing: geriVar ? 4 : 22,
      flexibleSpace: _BaslikDeseni(bolum: bolum, renk: s.primary),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            baslik,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: yaziRengi),
          ),
          if (altBaslik != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                altBaslik!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: yaziRengi.withValues(alpha: 0.72),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      actions: [...?eylemler, const SizedBox(width: 8)],
      bottom: alt,
    );
  }
}

/// Başlığın sağında, bölümün adına uygun soluk simgelerden desen.
class _BaslikDeseni extends StatelessWidget {
  final Bolum bolum;
  final Color renk;
  const _BaslikDeseni({required this.bolum, required this.renk});

  @override
  Widget build(BuildContext context) {
    Widget simge(int i, double boyut, double alfa, double aci) =>
        Transform.rotate(
          angle: aci,
          child: Icon(
            bolum.desen[i],
            size: boyut,
            color: renk.withValues(alpha: alfa),
          ),
        );
    // Desen saat çubuğunun altında kalsın
    final ust = MediaQuery.paddingOf(context).top;
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned(right: -22, bottom: -30, child: simge(0, 128, 0.14, -0.28)),
        Positioned(right: 104, top: ust + 8, child: simge(1, 30, 0.12, 0.3)),
        Positioned(right: 88, bottom: -10, child: simge(2, 44, 0.09, -0.15)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Yumuşak parçalar
// ---------------------------------------------------------------------------

/// Köşeleri yuvarlak, hafif gölgeli kutu süsü.
BoxDecoration yumusakKutu(
  BuildContext context, {
  Color? renk,
  double yaricap = 26,
}) {
  final s = Theme.of(context).colorScheme;
  final acik = Theme.of(context).brightness == Brightness.light;
  return BoxDecoration(
    color: renk ?? (acik ? s.surfaceContainerLowest : s.surfaceContainerHigh),
    borderRadius: BorderRadius.circular(yaricap),
    boxShadow: acik
        ? [
            BoxShadow(
              color: s.primary.withValues(alpha: 0.07),
              blurRadius: 26,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.025),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ]
        : null,
  );
}

/// Bölüm renginde, yumuşak geçişli büyük vurgu kartı (bakiye, toplam birikim...).
class VurguKarti extends StatelessWidget {
  final Widget child;
  final IconData? desen;
  final Color? renk;
  const VurguKarti({super.key, required this.child, this.desen, this.renk});

  @override
  Widget build(BuildContext context) {
    final r = renk ?? Theme.of(context).colorScheme.primary;
    final acik = Theme.of(context).brightness == Brightness.light;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(r, Colors.white, 0.08)!,
              Color.lerp(r, Colors.black, 0.28)!,
            ],
          ),
          boxShadow: acik
              ? [
                  BoxShadow(
                    color: r.withValues(alpha: 0.28),
                    blurRadius: 26,
                    offset: const Offset(0, 12),
                  ),
                ]
              : null,
        ),
        child: Stack(
          children: [
            if (desen != null)
              Positioned(
                right: -24,
                bottom: -34,
                child: Transform.rotate(
                  angle: -0.25,
                  child: Icon(
                    desen,
                    size: 150,
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Colors.white),
                child: IconTheme.merge(
                  data: const IconThemeData(color: Colors.white),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Vurgu kartının içinde kullanılan yarı saydam küçük bilgi hapı.
class CamHap extends StatelessWidget {
  final IconData ikon;
  final String baslik, deger;
  const CamHap({
    super.key,
    required this.ikon,
    required this.baslik,
    required this.deger,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(ikon, size: 14, color: Colors.white),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                baslik,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  deger,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Yuvarlak köşeli renkli kare içinde simge.
class IkonKutusu extends StatelessWidget {
  final IconData ikon;
  final Color? renk;
  final double boyut;
  const IkonKutusu(this.ikon, {super.key, this.renk, this.boyut = 40});

  @override
  Widget build(BuildContext context) {
    final r = renk ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: boyut,
      height: boyut,
      decoration: BoxDecoration(
        color: r.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(boyut * 0.36),
      ),
      child: Icon(ikon, color: r, size: boyut * 0.55),
    );
  }
}

/// Uçları yuvarlak, açılırken dolan ilerleme çubuğu.
class YumusakCubuk extends StatelessWidget {
  final double deger;
  final Color? renk;
  final double kalinlik;
  const YumusakCubuk({
    super.key,
    required this.deger,
    this.renk,
    this.kalinlik = 10,
  });

  @override
  Widget build(BuildContext context) {
    final r = renk ?? Theme.of(context).colorScheme.primary;
    final hedef = deger.isNaN ? 0.0 : deger.clamp(0.0, 1.0);
    return Container(
      height: kalinlik,
      decoration: BoxDecoration(
        color: r.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(kalinlik),
      ),
      alignment: Alignment.centerLeft,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: hedef),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => FractionallySizedBox(
          widthFactor: v,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(kalinlik),
              gradient: LinearGradient(
                colors: [Color.lerp(r, Colors.white, 0.25)!, r],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Halka biçiminde ilerleme göstergesi; ortasına yazı konabilir.
class HalkaIlerleme extends StatelessWidget {
  final double deger;
  final double boyut;
  final double kalinlik;
  final Color? renk;
  final Widget? orta;
  const HalkaIlerleme({
    super.key,
    required this.deger,
    this.boyut = 64,
    this.kalinlik = 8,
    this.renk,
    this.orta,
  });

  @override
  Widget build(BuildContext context) {
    final r = renk ?? Theme.of(context).colorScheme.primary;
    final hedef = deger.isNaN ? 0.0 : deger.clamp(0.0, 1.0);
    return SizedBox(
      width: boyut,
      height: boyut,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: hedef),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => CustomPaint(
              size: Size.square(boyut),
              painter: _HalkaRessami(v, r, kalinlik),
            ),
          ),
          ?orta,
        ],
      ),
    );
  }
}

class _HalkaRessami extends CustomPainter {
  final double deger;
  final Color renk;
  final double kalinlik;
  _HalkaRessami(this.deger, this.renk, this.kalinlik);

  @override
  void paint(Canvas canvas, Size size) {
    final alan = (Offset.zero & size).deflate(kalinlik / 2);
    final iz = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = kalinlik
      ..color = renk.withValues(alpha: 0.14);
    canvas.drawArc(alan, 0, math.pi * 2, false, iz);
    if (deger <= 0) return;
    final dolu = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = kalinlik
      ..strokeCap = StrokeCap.round
      ..color = renk;
    canvas.drawArc(alan, -math.pi / 2, math.pi * 2 * deger, false, dolu);
  }

  @override
  bool shouldRepaint(_HalkaRessami e) =>
      e.deger != deger || e.renk != renk || e.kalinlik != kalinlik;
}

/// Küçük renkli etiket (ör. "Riskli", "Onaylandı").
class Etiket extends StatelessWidget {
  final String metin;
  final Color renk;
  final IconData? ikon;
  const Etiket(this.metin, {super.key, required this.renk, this.ikon});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: renk.withValues(alpha: 0.13),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (ikon != null) ...[
          Icon(ikon, size: 14, color: renk),
          const SizedBox(width: 4),
        ],
        Text(
          metin,
          style: TextStyle(
            color: renk,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}
