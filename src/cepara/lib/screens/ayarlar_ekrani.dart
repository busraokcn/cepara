import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../tasarim.dart';
import '../ui_ortak.dart';

/// Kişiselleştirme: gelir tipi, bütçe, tema, riskli yerler, döviz kurları.
class AyarlarEkrani extends StatelessWidget {
  const AyarlarEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final p = d.profil;

    return BolumSayfasi(
      bolum: Bolum.ayarlar,
      baslik: 'Ayarlar',
      altBaslik: 'Cepara\'yı kendine göre ayarla',
      govde: (context) => ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          BolumKarti(
            baslik: 'Profil',
            ikon: Icons.person_rounded,
            child: Column(
              children: [
                _SayiAlani(
                  'Adın',
                  p.ad,
                  metin: true,
                  kaydet: (v) => d.profiliGuncelle(p.copyWith(ad: v)),
                ),
                const SizedBox(height: 12),
                SegmentedButton<GelirTipi>(
                  segments: const [
                    ButtonSegment(
                      value: GelirTipi.sabit,
                      label: Text('Sabit gelir'),
                      icon: Icon(Icons.event_repeat_rounded),
                    ),
                    ButtonSegment(
                      value: GelirTipi.duzensiz,
                      label: Text('Düzensiz gelir'),
                      icon: Icon(Icons.shuffle_rounded),
                    ),
                  ],
                  selected: {p.gelirTipi},
                  onSelectionChanged: (s) =>
                      d.profiliGuncelle(p.copyWith(gelirTipi: s.first)),
                ),
                const SizedBox(height: 12),
                _SayiAlani(
                  'Aylık gelir (₺)',
                  p.aylikGelir.toStringAsFixed(0),
                  kaydet: (v) => d.profiliGuncelle(
                    p.copyWith(aylikGelir: sayiOku(v) ?? 0),
                  ),
                ),
                _SayiAlani(
                  'Aylık bütçe (₺) — boşsa gelirin %80\'i',
                  p.aylikButce.toStringAsFixed(0),
                  kaydet: (v) => d.profiliGuncelle(
                    p.copyWith(aylikButce: sayiOku(v) ?? 0),
                  ),
                ),
                if (p.gelirTipi == GelirTipi.sabit)
                  _SayiAlani(
                    'Maaş günü (1-28)',
                    '${p.maasGunu}',
                    kaydet: (v) => d.profiliGuncelle(
                      p.copyWith(maasGunu: (int.tryParse(v) ?? 1).clamp(1, 28)),
                    ),
                  ),
              ],
            ),
          ),
          BolumKarti(
            baslik: 'Görünüm',
            ikon: Icons.palette_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ana renk', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final r in markaRenkleri.entries)
                      _RenkSecici(
                        renk: Color(r.key),
                        ad: r.value,
                        secili: markaRengi(p.temaRengi).toARGB32() == r.key,
                        onTap: () =>
                            d.profiliGuncelle(p.copyWith(temaRengi: r.key)),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.dark_mode_rounded),
                  title: const Text('Koyu mod'),
                  value: p.koyuMod,
                  onChanged: (v) => d.profiliGuncelle(p.copyWith(koyuMod: v)),
                ),
              ],
            ),
          ),
          BolumKarti(
            baslik: 'Riskli yerler (konum uyarısı)',
            ikon: Icons.wrong_location_rounded,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final y in yerler)
                  FilterChip(
                    label: Text(y),
                    selected: p.riskliYerler.contains(y),
                    onSelected: (s) => d.profiliGuncelle(
                      p.copyWith(
                        riskliYerler: s
                            ? [...p.riskliYerler, y]
                            : p.riskliYerler.where((e) => e != y).toList(),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          BolumKarti(
            baslik: 'Döviz kurları (1 birim = ? ₺)',
            ikon: Icons.currency_exchange_rounded,
            child: Column(
              children: [
                for (final k in p.kurlar.keys.where((k) => k != 'TRY'))
                  _SayiAlani(
                    dovizAdlari[k] ?? k,
                    p.kurlar[k]!.toStringAsFixed(2).replaceAll('.', ','),
                    kaydet: (v) {
                      final s = sayiOku(v);
                      if (s == null || s <= 0) return;
                      d.profiliGuncelle(
                        p.copyWith(kurlar: {...p.kurlar, k: s}),
                      );
                    },
                  ),
              ],
            ),
          ),
          BolumKarti(
            baslik: 'Veriler',
            ikon: Icons.storage_rounded,
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.dataset_rounded),
                  title: const Text('Örnek veri yükle'),
                  onTap: () {
                    d.ornekVeriYukle();
                    bilgiGoster(context, 'Örnek veriler yüklendi.');
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.delete_forever_rounded,
                    color: giderRengi,
                  ),
                  title: const Text(
                    'Tüm verileri sil',
                    style: TextStyle(color: giderRengi),
                  ),
                  onTap: () async {
                    final onay = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Emin misin?'),
                        content: const Text(
                          'Tüm kayıtların silinecek. Bu geri alınamaz.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Hayır'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Sil'),
                          ),
                        ],
                      ),
                    );
                    if (onay == true && context.mounted) {
                      Navigator.of(context).popUntil((r) => r.isFirst);
                      await d.hepsiniSil();
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Ana renk seçimi için yuvarlak renk düğmesi.
class _RenkSecici extends StatelessWidget {
  final Color renk;
  final String ad;
  final bool secili;
  final VoidCallback onTap;
  const _RenkSecici({
    required this.renk,
    required this.ad,
    required this.secili,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: 46,
          height: 46,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: secili ? renk : Colors.transparent,
              width: 2.5,
            ),
          ),
          child: Container(
            decoration: BoxDecoration(color: renk, shape: BoxShape.circle),
            child: secili
                ? const Icon(Icons.check_rounded, color: Colors.white, size: 20)
                : null,
          ),
        ),
        const SizedBox(height: 4),
        Text(ad, style: Theme.of(context).textTheme.labelSmall),
      ],
    ),
  );
}

/// Odaktan çıkınca ya da Enter'a basınca kaydeden metin kutusu.
class _SayiAlani extends StatefulWidget {
  final String etiket, deger;
  final bool metin;
  final void Function(String) kaydet;
  const _SayiAlani(
    this.etiket,
    this.deger, {
    required this.kaydet,
    this.metin = false,
  });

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
    padding: const EdgeInsets.symmetric(vertical: 6),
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
