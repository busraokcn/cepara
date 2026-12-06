import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../tasarim.dart';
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

    return BolumSayfasi(
      bolum: Bolum.birikim,
      baslik: 'Birikim',
      altBaslik: 'Her para eklediğinde Cepi büyür 🌱',
      fab: (context) => FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _hedefEkle(context),
        icon: const Icon(Icons.flag_rounded),
        label: const Text('Hedef ekle'),
      ),
      govde: (context) {
        final yazi = Theme.of(context).textTheme;
        final s = Theme.of(context).colorScheme;
        final tamamlanan = d.hedefler.where((h) => h.oran >= 1).length;
        return ListView(
          key: const PageStorageKey('birikim'),
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            VurguKarti(
              desen: Icons.savings_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Toplam birikim',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      paraYaz(d.toplamBirikimTl),
                      style: yazi.displaySmall?.copyWith(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: CamHap(
                          ikon: Icons.flag_rounded,
                          baslik: 'Hedefler',
                          deger: '${d.hedefler.length} hedef',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: CamHap(
                          ikon: Icons.emoji_events_rounded,
                          baslik: 'Tamamlanan',
                          deger: '$tamamlanan hedef',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (d.hedefler.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(
                      Icons.flag_rounded,
                      size: 52,
                      color: s.primary.withValues(alpha: 0.4),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Henüz hedef yok. Örn: "Acil durum fonu", "Tatil için 1000 €"',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            for (final h in d.hedefler) _hedefKarti(context, h),
            BolumKarti(
              baslik: 'Döviz çevirici',
              ikon: Icons.currency_exchange_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _ceviriTutar,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Türk lirası',
                            suffixText: '₺',
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(Icons.arrow_forward_rounded),
                      ),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _ceviriDoviz,
                          borderRadius: BorderRadius.circular(18),
                          decoration: const InputDecoration(labelText: 'Birim'),
                          items: [
                            for (final k in kurlar.keys.where(
                              (k) => k != 'TRY',
                            ))
                              DropdownMenuItem(
                                value: k,
                                child: Text(dovizAdlari[k] ?? k),
                              ),
                          ],
                          onChanged: (v) => setState(() => _ceviriDoviz = v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 18,
                    ),
                    decoration: BoxDecoration(
                      color: s.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _miktarYaz(
                        tl / (kurlar[_ceviriDoviz] ?? 1),
                        _ceviriDoviz,
                      ),
                      textAlign: TextAlign.center,
                      style: yazi.headlineSmall?.copyWith(color: s.primary),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final e in kurlar.entries.where(
                        (e) => e.key != 'TRY',
                      ))
                        Etiket(
                          '1 ${dovizSimgeleri[e.key]} = ${paraYaz(e.value)}',
                          renk: s.primary,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Kurları Ayarlar\'dan güncelleyebilirsin.',
                    style: yazi.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// Bir birikim hedefi: halka gösterge, miktarlar ve "Para ekle".
  Widget _hedefKarti(BuildContext context, BirikimHedefi h) {
    final d = Cepara.of(context);
    final yazi = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final tamam = h.oran >= 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 14),
        decoration: yumusakKutu(context),
        child: Column(
          children: [
            Row(
              children: [
                HalkaIlerleme(
                  deger: h.oran,
                  boyut: 70,
                  kalinlik: 9,
                  renk: tamam ? gelirRengi : s.primary,
                  orta: tamam
                      ? const Icon(
                          Icons.check_rounded,
                          color: gelirRengi,
                          size: 30,
                        )
                      : Text(
                          '%${(h.oran * 100).round()}',
                          style: yazi.titleMedium,
                        ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(h.ad, style: yazi.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        '${_miktarYaz(h.biriken, h.doviz)} / ${_miktarYaz(h.hedef, h.doviz)}',
                        style: yazi.bodyMedium,
                      ),
                      if (h.doviz != 'TRY')
                        Text(
                          '≈ ${paraYaz(d.tlKarsiligi(h.doviz, h.biriken))}',
                          style: yazi.bodySmall,
                        ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected: (secim) {
                    if (secim == 'sil') d.hedefSil(h.id);
                    if (secim == 'cek') _paraHareketi(context, h, cekme: true);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'cek', child: Text('Para çek')),
                    PopupMenuItem(value: 'sil', child: Text('Hedefi sil')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Etiket(
                  dovizAdlari[h.doviz] ?? h.doviz,
                  renk: s.primary,
                  ikon: Icons.toll_rounded,
                ),
                const Spacer(),
                FilledButton.tonalIcon(
                  onPressed: () => _paraHareketi(context, h),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Para ekle'),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _miktarYaz(double m, String doviz) =>
      paraYaz(m, simge: dovizSimgeleri[doviz] ?? doviz);

  Future<void> _hedefEkle(BuildContext context) async {
    final d = Cepara.of(context);
    final ad = TextEditingController();
    final hedef = TextEditingController();
    var doviz = 'TRY';
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          icon: const Icon(Icons.flag_rounded),
          title: const Text('Yeni birikim hedefi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ad,
                decoration: const InputDecoration(labelText: 'Hedefin adı'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: doviz,
                borderRadius: BorderRadius.circular(18),
                decoration: const InputDecoration(labelText: 'Para birimi'),
                items: [
                  for (final k in dovizAdlari.keys)
                    DropdownMenuItem(value: k, child: Text(dovizAdlari[k]!)),
                ],
                onChanged: (v) => setS(() => doviz = v!),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: hedef,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Hedef miktar (${dovizSimgeleri[doviz]})',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () {
                final h = sayiOku(hedef.text);
                if (ad.text.trim().isEmpty || h == null || h <= 0) return;
                d.hedefEkle(
                  BirikimHedefi(ad: ad.text.trim(), doviz: doviz, hedef: h),
                );
                Navigator.pop(ctx);
              },
              child: const Text('Ekle'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _paraHareketi(
    BuildContext context,
    BirikimHedefi h, {
    bool cekme = false,
  }) async {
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
          decoration: InputDecoration(
            labelText: 'Miktar (${dovizSimgeleri[h.doviz]})',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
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
              if (!cekme) {
                bilgiGoster(
                  context,
                  '🌱 Cepi beslendi ve biraz büyüdü! +10 XP',
                );
              }
            },
            child: Text(cekme ? 'Çek' : 'Ekle'),
          ),
        ],
      ),
    );
  }
}
