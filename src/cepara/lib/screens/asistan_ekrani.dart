import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../services/asistan.dart';

/// Akıllı asistan: verilerine bakarak sorularını cevaplar.
class AsistanEkrani extends StatefulWidget {
  const AsistanEkrani({super.key});

  @override
  State<AsistanEkrani> createState() => _AsistanEkraniState();
}

class _AsistanEkraniState extends State<AsistanEkrani> {
  static const _karsilama =
      'Merhaba! Ben Cepara asistanı 🤖 Paranla ilgili ne sormak istersin?';
  final _kontrol = TextEditingController();
  final _kaydirma = ScrollController();

  static const _oneriler = [
    'Bu ay ne kadar harcadım?',
    'En çok nereye harcıyorum?',
    'Tasarruf önerisi ver',
    'Birikimlerim',
    'Bakiyem ne?',
  ];

  @override
  void initState() {
    super.initState();
    // Önceki sohbet varsa en alttan başla
    WidgetsBinding.instance.addPostFrameCallback((_) => _enAltaKaydir(animasyon: false));
  }

  @override
  void dispose() {
    _kontrol.dispose();
    _kaydirma.dispose();
    super.dispose();
  }

  void _enAltaKaydir({bool animasyon = true}) {
    if (!_kaydirma.hasClients) return;
    final hedef = _kaydirma.position.maxScrollExtent;
    if (animasyon) {
      _kaydirma.animateTo(hedef,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    } else {
      _kaydirma.jumpTo(hedef);
    }
  }

  void _gonder(String metin) {
    if (metin.trim().isEmpty) return;
    final d = Cepara.of(context);
    d.sohbeteEkle(metin.trim(), asistanCevapla(d, metin));
    _kontrol.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) => _enAltaKaydir());
  }

  @override
  Widget build(BuildContext context) {
    final renk = Theme.of(context).colorScheme;
    final d = Cepara.of(context);
    // Karşılama mesajı her zaman en üstte, sonra kayıtlı sohbet
    final mesajlar = [
      (ben: false, metin: _karsilama),
      for (final m in d.sohbet) (ben: m['ben'] == true, metin: '${m['metin']}'),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Akıllı asistan'),
        actions: [
          if (d.sohbet.isNotEmpty)
            IconButton(
              tooltip: 'Sohbeti temizle',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: d.sohbetiTemizle,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _kaydirma,
              padding: const EdgeInsets.all(12),
              itemCount: mesajlar.length,
              itemBuilder: (_, i) {
                final m = mesajlar[i];
                return Align(
                  alignment: m.ben ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 320),
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: m.ben ? renk.primaryContainer : renk.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(m.metin),
                  ),
                );
              },
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                for (final o in _oneriler)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ActionChip(label: Text(o), onPressed: () => _gonder(o)),
                  ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _kontrol,
                    decoration: const InputDecoration(
                        hintText: 'Bir şey sor...', border: OutlineInputBorder()),
                    onSubmitted: _gonder,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                    onPressed: () => _gonder(_kontrol.text), icon: const Icon(Icons.send)),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
