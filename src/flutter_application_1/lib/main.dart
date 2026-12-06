import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'models.dart';
import 'screens/birikim_ekrani.dart';
import 'screens/cepi_ekrani.dart';
import 'screens/daha_fazla_ekrani.dart';
import 'screens/islemler_ekrani.dart';
import 'screens/ozet_ekrani.dart';
import 'ui_ortak.dart';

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
          final renk = Color(durum.profil.temaRengi);
          return MaterialApp(
            title: 'Cepara',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: renk),
            ),
            darkTheme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                  seedColor: renk, brightness: Brightness.dark),
            ),
            themeMode: durum.profil.koyuMod ? ThemeMode.dark : ThemeMode.light,
            home: !durum.yuklendi
                ? const Scaffold(body: Center(child: CircularProgressIndicator()))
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _sekme,
        onDestinationSelected: (i) => setState(() => _sekme = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Özet'),
          NavigationDestination(icon: Icon(Icons.swap_vert), label: 'Gelir-Gider'),
          NavigationDestination(icon: Icon(Icons.savings_outlined), selectedIcon: Icon(Icons.savings), label: 'Birikim'),
          NavigationDestination(icon: Icon(Icons.pets_outlined), selectedIcon: Icon(Icons.pets), label: 'Cepi'),
          NavigationDestination(icon: Icon(Icons.apps), label: 'Daha fazla'),
        ],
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
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          key: const PageStorageKey('karsilama'),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),
            const Text('👛', style: TextStyle(fontSize: 64), textAlign: TextAlign.center),
            Text('Cepara\'ya hoş geldin',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text('Kişisel harcama tetikleyici haritan ve finans yardımcın.',
                textAlign: TextAlign.center),
            const SizedBox(height: 32),
            TextField(
              controller: _ad,
              decoration: const InputDecoration(labelText: 'Adın', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            const Text('Gelirin nasıl?'),
            const SizedBox(height: 8),
            SegmentedButton<GelirTipi>(
              segments: const [
                ButtonSegment(value: GelirTipi.sabit, label: Text('Sabit (maaş)'), icon: Icon(Icons.event_repeat)),
                ButtonSegment(value: GelirTipi.duzensiz, label: Text('Düzensiz'), icon: Icon(Icons.shuffle)),
              ],
              selected: {_tip},
              onSelectionChanged: (s) => setState(() => _tip = s.first),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _gelir,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: _tip == GelirTipi.sabit
                    ? 'Aylık gelirin (₺)'
                    : 'Tahmini aylık ortalama gelirin (₺)',
                border: const OutlineInputBorder(),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Denemek için örnek veri yükle'),
              value: _ornekVeri,
              onChanged: (v) => setState(() => _ornekVeri = v),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                if (_ad.text.trim().isEmpty) {
                  bilgiGoster(context, 'Lütfen adını yaz.');
                  return;
                }
                final gelir = sayiOku(_gelir.text) ?? 0;
                d.profiliGuncelle(d.profil.copyWith(
                  ad: _ad.text.trim(),
                  gelirTipi: _tip,
                  aylikGelir: gelir,
                  aylikButce: gelir * 0.8,
                ));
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
