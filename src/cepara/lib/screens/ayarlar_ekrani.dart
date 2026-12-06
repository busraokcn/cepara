import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../ui_ortak.dart';

/// Kişiselleştirme: gelir tipi, bütçe, tema, riskli yerler, döviz kurları.
class AyarlarEkrani extends StatelessWidget {
  const AyarlarEkrani({super.key});

  static const _renkler = [
    0xFF00897B, // turkuaz
    0xFF3949AB, // lacivert
    0xFF8E24AA, // mor
    0xFFE53935, // kırmızı
    0xFFFB8C00, // turuncu
    0xFF43A047, // yeşil
    0xFF546E7A, // gri
  ];

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final p = d.profil;

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          BolumKarti(
            baslik: 'Profil',
            child: Column(children: [
              _SayiAlani('Adın', p.ad, metin: true,
                  kaydet: (v) => d.profiliGuncelle(p.copyWith(ad: v))),
              const SizedBox(height: 12),
              SegmentedButton<GelirTipi>(
                segments: const [
                  ButtonSegment(value: GelirTipi.sabit, label: Text('Sabit gelir')),
                  ButtonSegment(value: GelirTipi.duzensiz, label: Text('Düzensiz gelir')),
                ],
                selected: {p.gelirTipi},
                onSelectionChanged: (s) => d.profiliGuncelle(p.copyWith(gelirTipi: s.first)),
              ),
              const SizedBox(height: 12),
              _SayiAlani('Aylık gelir (₺)', p.aylikGelir.toStringAsFixed(0),
                  kaydet: (v) => d.profiliGuncelle(p.copyWith(aylikGelir: sayiOku(v) ?? 0))),
              _SayiAlani('Aylık bütçe (₺) — boşsa gelirin %80\'i', p.aylikButce.toStringAsFixed(0),
                  kaydet: (v) => d.profiliGuncelle(p.copyWith(aylikButce: sayiOku(v) ?? 0))),
              if (p.gelirTipi == GelirTipi.sabit)
                _SayiAlani('Maaş günü (1-28)', '${p.maasGunu}',
                    kaydet: (v) => d.profiliGuncelle(
                        p.copyWith(maasGunu: (int.tryParse(v) ?? 1).clamp(1, 28)))),
            ]),
          ),
          BolumKarti(
            baslik: 'Görünüm',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final r in _renkler)
                    GestureDetector(
                      onTap: () => d.profiliGuncelle(p.copyWith(temaRengi: r)),
                      child: CircleAvatar(
                        backgroundColor: Color(r),
                        child: p.temaRengi == r ? const Icon(Icons.check, color: Colors.white) : null,
                      ),
                    ),
                ]),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Koyu mod'),
                  value: p.koyuMod,
                  onChanged: (v) => d.profiliGuncelle(p.copyWith(koyuMod: v)),
                ),
              ],
            ),
          ),
          BolumKarti(
            baslik: 'Riskli yerler (konum uyarısı)',
            child: Wrap(spacing: 6, children: [
              for (final y in yerler)
                FilterChip(
                  label: Text(y),
                  selected: p.riskliYerler.contains(y),
                  onSelected: (s) => d.profiliGuncelle(p.copyWith(
                    riskliYerler: s
                        ? [...p.riskliYerler, y]
                        : p.riskliYerler.where((e) => e != y).toList(),
                  )),
                ),
            ]),
          ),
          BolumKarti(
            baslik: 'Döviz kurları (1 birim = ? ₺)',
            child: Column(children: [
              for (final k in p.kurlar.keys.where((k) => k != 'TRY'))
                _SayiAlani(dovizAdlari[k] ?? k, p.kurlar[k]!.toStringAsFixed(2).replaceAll('.', ','),
                    kaydet: (v) {
                  final s = sayiOku(v);
                  if (s == null || s <= 0) return;
                  d.profiliGuncelle(p.copyWith(kurlar: {...p.kurlar, k: s}));
                }),
            ]),
          ),
          BolumKarti(
            baslik: 'Veriler',
            child: Column(children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.dataset),
                title: const Text('Örnek veri yükle'),
                onTap: () {
                  d.ornekVeriYukle();
                  bilgiGoster(context, 'Örnek veriler yüklendi.');
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_forever, color: Colors.red),
                title: const Text('Tüm verileri sil'),
                onTap: () async {
                  final onay = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Emin misin?'),
                      content: const Text('Tüm kayıtların silinecek. Bu geri alınamaz.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hayır')),
                        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sil')),
                      ],
                    ),
                  );
                  if (onay == true && context.mounted) {
                    Navigator.of(context).popUntil((r) => r.isFirst);
                    await d.hepsiniSil();
                  }
                },
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

/// Odaktan çıkınca ya da Enter'a basınca kaydeden metin kutusu.
class _SayiAlani extends StatefulWidget {
  final String etiket, deger;
  final bool metin;
  final void Function(String) kaydet;
  const _SayiAlani(this.etiket, this.deger, {required this.kaydet, this.metin = false});

  @override
  State<_SayiAlani> createState() => _SayiAlaniState();
}

class _SayiAlaniState extends State<_SayiAlani> {
  late final _k = TextEditingController(text: widget.deger);
  final _odak = FocusNode();

  @override
  void initState() {
    super.initState();
    _odak.addListener(() {
      if (!_odak.hasFocus && _k.text != widget.deger) widget.kaydet(_k.text);
    });
  }

  @override
  void dispose() {
    _k.dispose();
    _odak.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: TextField(
          controller: _k,
          focusNode: _odak,
          keyboardType: widget.metin
              ? TextInputType.text
              : const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: widget.etiket),
          onSubmitted: widget.kaydet,
        ),
      );
}
