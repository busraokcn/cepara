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
  final _mesajlar = <({bool ben, String metin})>[
    (ben: false, metin: 'Merhaba! Ben Cepara asistanı 🤖 Paranla ilgili ne sormak istersin?'),
  ];
  final _kontrol = TextEditingController();
  final _kaydirma = ScrollController();

  static const _oneriler = [
    'Bu ay ne kadar harcadım?',
    'En çok nereye harcıyorum?',
    'Tasarruf önerisi ver',
    'Birikimlerim',
    'Bakiyem ne?',
  ];

  void _gonder(String metin) {
    if (metin.trim().isEmpty) return;
    final cevap = asistanCevapla(Cepara.of(context), metin);
    setState(() {
      _mesajlar.add((ben: true, metin: metin.trim()));
      _mesajlar.add((ben: false, metin: cevap));
    });
    _kontrol.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_kaydirma.hasClients) {
        _kaydirma.animateTo(_kaydirma.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final renk = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Akıllı asistan')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _kaydirma,
              padding: const EdgeInsets.all(12),
              itemCount: _mesajlar.length,
              itemBuilder: (_, i) {
                final m = _mesajlar[i];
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
