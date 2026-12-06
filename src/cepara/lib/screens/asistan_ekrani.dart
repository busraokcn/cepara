import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../services/asistan.dart';
import '../tasarim.dart';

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
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _enAltaKaydir(animasyon: false),
    );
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
      _kaydirma.animateTo(
        hedef,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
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
    final d = Cepara.of(context);
    // Karşılama mesajı her zaman en üstte, sonra kayıtlı sohbet
    final mesajlar = [
      (ben: false, metin: _karsilama),
      for (final m in d.sohbet) (ben: m['ben'] == true, metin: '${m['metin']}'),
    ];
    return BolumSayfasi(
      bolum: Bolum.asistan,
      baslik: 'Akıllı asistan',
      altBaslik: 'Paranla ilgili her şeyi sor',
      eylemler: [
        if (d.sohbet.isNotEmpty)
          IconButton(
            tooltip: 'Sohbeti temizle',
            icon: const Icon(Icons.delete_sweep_rounded),
            onPressed: d.sohbetiTemizle,
          ),
      ],
      govde: (context) {
        final s = Theme.of(context).colorScheme;
        final acik = Theme.of(context).brightness == Brightness.light;
        return Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _kaydirma,
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                itemCount: mesajlar.length,
                itemBuilder: (_, i) {
                  final m = mesajlar[i];
                  final balon = Container(
                    constraints: const BoxConstraints(maxWidth: 300),
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: m.ben
                          ? s.primary
                          : (acik
                                ? s.surfaceContainerLowest
                                : s.surfaceContainerHigh),
                      // Konuşanın tarafındaki köşe daha az yuvarlak: balon "kuyruğu"
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(22),
                        topRight: const Radius.circular(22),
                        bottomLeft: Radius.circular(m.ben ? 22 : 6),
                        bottomRight: Radius.circular(m.ben ? 6 : 22),
                      ),
                      boxShadow: acik
                          ? [
                              BoxShadow(
                                color: s.primary.withValues(alpha: 0.08),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      m.metin,
                      style: TextStyle(
                        color: m.ben ? s.onPrimary : s.onSurface,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                  if (m.ben) {
                    return Align(
                      alignment: Alignment.centerRight,
                      child: balon,
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        margin: const EdgeInsets.only(right: 8, bottom: 6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              Color.lerp(s.primary, Colors.white, 0.3)!,
                              s.primary,
                            ],
                          ),
                        ),
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          size: 16,
                          color: s.onPrimary,
                        ),
                      ),
                      Flexible(child: balon),
                    ],
                  );
                },
              ),
            ),
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  for (final o in _oneriler)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ActionChip(
                        avatar: Icon(
                          Icons.bolt_rounded,
                          size: 16,
                          color: s.primary,
                        ),
                        label: Text(o),
                        onPressed: () => _gonder(o),
                      ),
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _kontrol,
                        decoration: InputDecoration(
                          hintText: 'Bir şey sor...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(28),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(28),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(28),
                            borderSide: BorderSide(
                              color: s.primary,
                              width: 1.6,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                        ),
                        onSubmitted: _gonder,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        minimumSize: const Size(52, 52),
                      ),
                      onPressed: () => _gonder(_kontrol.text),
                      icon: const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
