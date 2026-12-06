import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'models.dart';
import 'screens/birikim_ekrani.dart';
import 'screens/cepi_ekrani.dart';
import 'screens/daha_fazla_ekrani.dart';
import 'screens/islemler_ekrani.dart';
import 'screens/ozet_ekrani.dart';
import 'tasarim.dart';
import 'ui_ortak.dart';
import 'widgets/cepi_agaci.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final durum = CeparaDurum()..yukle();
  runApp(CeparaUygulamasi(durum: durum));
}

class CeparaUygulamasi extends StatelessWidget {
  final CeparaDurum durum;
  const CeparaUygulamasi({super.key, required this.durum});

  @override
  Widget build(BuildContext context) {
    return Cepara(
      durum: durum,
      child: ListenableBuilder(
        listenable: durum,
        builder: (context, _) {
          final renk = markaRengi(durum.profil.temaRengi);
          return MaterialApp(
            title: 'Cepara',
            debugShowCheckedModeBanner: false,
            theme: temaOlustur(renk, Brightness.light),
            darkTheme: temaOlustur(renk, Brightness.dark),
            themeMode: durum.profil.koyuMod ? ThemeMode.dark : ThemeMode.light,
            home: !durum.yuklendi
                ? const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  )
                : durum.profil.ad.isEmpty
                ? const KarsilamaEkrani()
                : const AnaIskelet(),
          );
        },
      ),
    );
  }
}

/// Alttaki menü ile 5 ana sekme.
class AnaIskelet extends StatefulWidget {
  const AnaIskelet({super.key});

  @override
  State<AnaIskelet> createState() => _AnaIskeletState();
}

class _AnaIskeletState extends State<AnaIskelet> {
  int _sekme = 0;

  static const _bolumler = [
    Bolum.ozet,
    Bolum.gelirGider,
    Bolum.birikim,
    Bolum.cepi,
    Bolum.dahaFazla,
  ];

  @override
  Widget build(BuildContext context) {
    final sayfalar = [
      OzetEkrani(sekmeyeGit: (i) => setState(() => _sekme = i)),
      const IslemlerEkrani(),
      const BirikimEkrani(),
      const CepiEkrani(),
      const DahaFazlaEkrani(),
    ];
    return Scaffold(
      body: IndexedStack(index: _sekme, children: sayfalar),
      // Menü, açık olan bölümün rengini alır
      bottomNavigationBar: AnimatedTheme(
        data: bolumTemasi(context, _bolumler[_sekme]),
        duration: const Duration(milliseconds: 350),
        child: Builder(
          builder: (context) => DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context).colorScheme.primary
                      .withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, -6),
                ),
              ],
            ),
            child: NavigationBar(
              selectedIndex: _sekme,
              onDestinationSelected: (i) => setState(() => _sekme = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.spa_outlined),
                  selectedIcon: Icon(Icons.spa_rounded),
                  label: 'Özet',
                ),
                NavigationDestination(
                  icon: Icon(Icons.swap_vert_rounded),
                  label: 'Gelir-Gider',
                ),
                NavigationDestination(
                  icon: Icon(Icons.savings_outlined),
                  selectedIcon: Icon(Icons.savings_rounded),
                  label: 'Birikim',
                ),
                NavigationDestination(
                  icon: Icon(Icons.park_outlined),
                  selectedIcon: Icon(Icons.park_rounded),
                  label: 'Cepi',
                ),
                NavigationDestination(
                  icon: Icon(Icons.grid_view_outlined),
                  selectedIcon: Icon(Icons.grid_view_rounded),
                  label: 'Daha fazla',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// İlk açılışta kullanıcıyı tanıyan ekran (kişiselleştirme).
class KarsilamaEkrani extends StatefulWidget {
  const KarsilamaEkrani({super.key});

  @override
  State<KarsilamaEkrani> createState() => _KarsilamaEkraniState();
}

class _KarsilamaEkraniState extends State<KarsilamaEkrani> {
  final _ad = TextEditingController();
  final _gelir = TextEditingController();
  GelirTipi _tip = GelirTipi.sabit;
  bool _ornekVeri = true;

  @override
  void dispose() {
    _ad.dispose();
    _gelir.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final s = Theme.of(context).colorScheme;
    final yazi = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          key: const PageStorageKey('karsilama'),
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          children: [
            // Cepi: küçük bir fidan
            Center(
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFFE3F1F7),
                      s.primary.withValues(alpha: 0.12),
                    ],
                  ),
                ),
                child: const CepiAgaci(buyume: 0.6, boyut: 180),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Cepara\'ya hoş geldin',
              textAlign: TextAlign.center,
              style: yazi.headlineMedium?.copyWith(color: s.primary),
            ),
            const SizedBox(height: 8),
            Text(
              'Bu küçük fidan Cepi. Her kayıtta ve her tasarrufta biraz daha büyüyecek.',
              textAlign: TextAlign.center,
              style: yazi.bodyLarge?.copyWith(color: s.onSurfaceVariant),
            ),
            const SizedBox(height: 28),
            TextField(
              controller: _ad,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Adın',
                prefixIcon: Icon(Icons.person_rounded),
              ),
            ),
            const SizedBox(height: 18),
            Text('Gelirin nasıl?', style: yazi.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<GelirTipi>(
              segments: const [
                ButtonSegment(
                  value: GelirTipi.sabit,
                  label: Text('Sabit (maaş)'),
                  icon: Icon(Icons.event_repeat_rounded),
                ),
                ButtonSegment(
                  value: GelirTipi.duzensiz,
                  label: Text('Düzensiz'),
                  icon: Icon(Icons.shuffle_rounded),
                ),
              ],
              selected: {_tip},
              onSelectionChanged: (s) => setState(() => _tip = s.first),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _gelir,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: _tip == GelirTipi.sabit
                    ? 'Aylık gelirin (₺)'
                    : 'Tahmini aylık ortalama gelirin (₺)',
                prefixIcon: const Icon(Icons.payments_rounded),
              ),
            ),
            const SizedBox(height: 12),
            Material(
              color: s.primary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(20),
              child: SwitchListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                title: Text(
                  'Denemek için örnek veri yükle',
                  style: yazi.bodyLarge,
                ),
                value: _ornekVeri,
                onChanged: (v) => setState(() => _ornekVeri = v),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18),
              ),
              onPressed: () {
                if (_ad.text.trim().isEmpty) {
                  bilgiGoster(context, 'Lütfen adını yaz.');
                  return;
                }
                final gelir = sayiOku(_gelir.text) ?? 0;
                d.profiliGuncelle(
                  d.profil.copyWith(
                    ad: _ad.text.trim(),
                    gelirTipi: _tip,
                    aylikGelir: gelir,
                    aylikButce: gelir * 0.8,
                  ),
                );
                if (_ornekVeri) d.ornekVeriYukle();
              },
              child: const Text('Başlayalım'),
            ),
          ],
        ),
      ),
    );
  }
}
