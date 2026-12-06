import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../ui_ortak.dart';

/// Birikim arayüzü: TL, dolar, euro ve altın hedefleri + döviz çevirici.
class BirikimEkrani extends StatefulWidget {
  const BirikimEkrani({super.key});

  @override
  State<BirikimEkrani> createState() => _BirikimEkraniState();
}

class _BirikimEkraniState extends State<BirikimEkrani> {
  final _ceviriTutar = TextEditingController(text: '1000');
  String _ceviriDoviz = 'USD';

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final kurlar = d.profil.kurlar;
    final tl = sayiOku(_ceviriTutar.text) ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Birikim')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _hedefEkle(context),
        icon: const Icon(Icons.flag),
        label: const Text('Hedef ekle'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 88),
        children: [
          BolumKarti(
            baslik: 'Toplam birikim',
            child: Text(paraYaz(d.toplamBirikimTl),
                style: Theme.of(context).textTheme.headlineMedium),
          ),
          if (d.hedefler.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Henüz hedef yok. Örn: "Acil durum fonu", "Tatil için 1000 €"',
                  textAlign: TextAlign.center),
            ),
          for (final h in d.hedefler)
            BolumKarti(
              baslik: h.ad,
              sag: PopupMenuButton<String>(
                onSelected: (s) {
                  if (s == 'sil') d.hedefSil(h.id);
                  if (s == 'cek') _paraHareketi(context, h, cekme: true);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'cek', child: Text('Para çek')),
                  PopupMenuItem(value: 'sil', child: Text('Hedefi sil')),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LinearProgressIndicator(value: h.oran, minHeight: 10, borderRadius: BorderRadius.circular(5)),
                  const SizedBox(height: 8),
                  Text('${_miktarYaz(h.biriken, h.doviz)} / ${_miktarYaz(h.hedef, h.doviz)}  (%${(h.oran * 100).round()})'),
                  if (h.doviz != 'TRY')
                    Text('≈ ${paraYaz(d.tlKarsiligi(h.doviz, h.biriken))}',
                        style: Theme.of(context).textTheme.bodySmall),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonalIcon(
                      onPressed: () => _paraHareketi(context, h),
                      icon: const Icon(Icons.add),
                      label: const Text('Para ekle'),
                    ),
                  ),
                ],
              ),
            ),
          BolumKarti(
            baslik: 'Döviz çevirici',
            child: Column(
              children: [
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _ceviriTutar,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'TL', border: OutlineInputBorder()),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.arrow_forward)),
                  DropdownButton<String>(
                    value: _ceviriDoviz,
                    items: [
                      for (final k in kurlar.keys.where((k) => k != 'TRY'))
                        DropdownMenuItem(value: k, child: Text(dovizAdlari[k] ?? k)),
                    ],
                    onChanged: (v) => setState(() => _ceviriDoviz = v!),
                  ),
                ]),
                const SizedBox(height: 12),
                Text(_miktarYaz(tl / (kurlar[_ceviriDoviz] ?? 1), _ceviriDoviz),
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  'Kurlar: ${kurlar.entries.where((e) => e.key != 'TRY').map((e) => '${dovizSimgeleri[e.key]} ${e.value.toStringAsFixed(2)}').join('  •  ')}\n'
                  'Kurları Ayarlar\'dan güncelleyebilirsin.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _miktarYaz(double m, String doviz) => doviz == 'TRY'
      ? paraYaz(m)
      : '${m.toStringAsFixed(2).replaceAll('.', ',')} ${dovizSimgeleri[doviz]}';

  Future<void> _hedefEkle(BuildContext context) async {
    final d = Cepara.of(context);
    final ad = TextEditingController();
    final hedef = TextEditingController();
    var doviz = 'TRY';
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Yeni birikim hedefi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: ad, decoration: const InputDecoration(labelText: 'Hedefin adı')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: doviz,
                decoration: const InputDecoration(labelText: 'Para birimi'),
                items: [
                  for (final k in dovizAdlari.keys)
                    DropdownMenuItem(value: k, child: Text(dovizAdlari[k]!)),
                ],
                onChanged: (v) => setS(() => doviz = v!),
              ),
              TextField(
                controller: hedef,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Hedef miktar (${dovizSimgeleri[doviz]})'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
            FilledButton(
              onPressed: () {
                final h = sayiOku(hedef.text);
                if (ad.text.trim().isEmpty || h == null || h <= 0) return;
                d.hedefEkle(BirikimHedefi(ad: ad.text.trim(), doviz: doviz, hedef: h));
                Navigator.pop(ctx);
              },
              child: const Text('Ekle'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _paraHareketi(BuildContext context, BirikimHedefi h, {bool cekme = false}) async {
    final d = Cepara.of(context);
    final miktar = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(cekme ? 'Para çek: ${h.ad}' : 'Para ekle: ${h.ad}'),
        content: TextField(
          controller: miktar,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Miktar (${dovizSimgeleri[h.doviz]})'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () {
              final m = sayiOku(miktar.text);
              if (m == null || m <= 0) return;
              if (cekme && m > h.biriken) {
                bilgiGoster(ctx, 'Birikimden fazla çekemezsin.');
                return;
              }
              d.birikimeEkle(h.id, cekme ? -m : m);
              Navigator.pop(ctx);
              if (!cekme) bilgiGoster(context, 'Cepi beslendi! 🍎 +10 XP');
            },
            child: Text(cekme ? 'Çek' : 'Ekle'),
          ),
        ],
      ),
    );
  }
}
