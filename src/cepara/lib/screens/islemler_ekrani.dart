import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/metin_ayristirici.dart';
import '../ui_ortak.dart';

/// Gelir-gider takibi: liste, elle ekleme, fiş okuma (OCR) ve SMS okuma.
class IslemlerEkrani extends StatefulWidget {
  const IslemlerEkrani({super.key});

  @override
  State<IslemlerEkrani> createState() => _IslemlerEkraniState();
}

class _IslemlerEkraniState extends State<IslemlerEkrani> {
  IslemTuru? _filtre; // null = hepsi

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final liste = d.islemler.where((e) => _filtre == null || e.tur == _filtre).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gelir-Gider'),
        actions: [
          IconButton(
            tooltip: 'Fiş tara (OCR)',
            icon: const Icon(Icons.document_scanner),
            onPressed: () => _metindenEkle(context, fis: true),
          ),
          IconButton(
            tooltip: 'SMS\'ten oku',
            icon: const Icon(Icons.sms),
            onPressed: () => _metindenEkle(context, fis: false),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => islemFormuAc(context),
        icon: const Icon(Icons.add),
        label: const Text('Ekle'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<IslemTuru?>(
              segments: const [
                ButtonSegment(value: null, label: Text('Hepsi')),
                ButtonSegment(value: IslemTuru.gelir, label: Text('Gelir')),
                ButtonSegment(value: IslemTuru.gider, label: Text('Gider')),
              ],
              selected: {_filtre},
              onSelectionChanged: (s) => setState(() => _filtre = s.first),
            ),
          ),
          Expanded(
            child: liste.isEmpty
                ? const Center(child: Text('Kayıt yok. "Ekle" ile başla.'))
                : ListView.builder(
                    key: const PageStorageKey('islemler'),
                    padding: const EdgeInsets.only(bottom: 88),
                    itemCount: liste.length,
                    itemBuilder: (context, i) {
                      final e = liste[i];
                      return Dismissible(
                        key: ValueKey(e.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) {
                          d.islemSil(e.id);
                          bilgiGoster(context, 'Kayıt silindi');
                        },
                        child: ListTile(
                          leading: CircleAvatar(child: Icon(kategoriIkonu(e.kategori))),
                          title: Text(e.aciklama.isEmpty ? e.kategori : e.aciklama),
                          subtitle: Text([
                            // Açıklama boşsa başlıkta zaten kategori yazıyor
                            if (e.aciklama.isNotEmpty) e.kategori,
                            tarihYaz(e.tarih),
                            ?e.yer,
                            if (e.kaynak == 'fis') 'fiş',
                            if (e.kaynak == 'sms') 'SMS',
                          ].join(' • ')),
                          trailing: Text(
                            '${e.gelirMi ? '+' : '-'}${paraYaz(e.tutar)}',
                            style: TextStyle(
                              color: e.gelirMi ? Colors.green : Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  /// Fiş veya SMS metnini okuyup forma dolduran pencere.
  Future<void> _metindenEkle(BuildContext context, {required bool fis}) async {
    final kontrol = TextEditingController();
    final sonuc = await showDialog<AyrisanIslem>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(fis ? 'Fiş oku (OCR)' : 'Banka SMS\'i oku'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(fis
                  ? 'Fişin üzerindeki yazıyı buraya yapıştır. (Kamera ile okuma telefona eklendiğinde bu adım otomatik olacak.)'
                  : 'Bankadan gelen harcama/gelir SMS\'ini buraya yapıştır.'),
              const SizedBox(height: 12),
              TextField(
                controller: kontrol,
                maxLines: 8,
                decoration: const InputDecoration(border: OutlineInputBorder()),
              ),
              TextButton.icon(
                onPressed: () => kontrol.text = fis ? ornekFis : ornekSms,
                icon: const Icon(Icons.auto_fix_high),
                label: const Text('Örnek doldur'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () {
              final r = fis ? fisCozumle(kontrol.text) : smsCozumle(kontrol.text);
              if (r == null) {
                bilgiGoster(ctx, 'Tutar bulunamadı. Metni kontrol et.');
                return;
              }
              Navigator.pop(ctx, r);
            },
            child: const Text('Oku'),
          ),
        ],
      ),
    );
    if (sonuc == null || !context.mounted) return;
    await islemFormuAc(context, onBilgi: sonuc, kaynak: fis ? 'fis' : 'sms');
  }
}

/// Gelir/gider ekleme formu. [onBilgi] verilirse alanlar onunla dolar.
Future<void> islemFormuAc(BuildContext context,
    {AyrisanIslem? onBilgi, String kaynak = 'elle'}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _IslemFormu(onBilgi: onBilgi, kaynak: kaynak),
  );
}

class _IslemFormu extends StatefulWidget {
  final AyrisanIslem? onBilgi;
  final String kaynak;
  const _IslemFormu({this.onBilgi, required this.kaynak});

  @override
  State<_IslemFormu> createState() => _IslemFormuState();
}

class _IslemFormuState extends State<_IslemFormu> {
  late IslemTuru _tur = widget.onBilgi?.tur ?? IslemTuru.gider;
  late final _tutar = TextEditingController(
      text: widget.onBilgi?.tutar.toStringAsFixed(2).replaceAll('.', ',') ?? '');
  late final _aciklama = TextEditingController(text: widget.onBilgi?.aciklama ?? '');
  late String _kategori = widget.onBilgi?.kategori ?? giderKategorileri.first;
  late String? _yer = widget.onBilgi?.yer;
  late DateTime _tarih = widget.onBilgi?.tarih ?? DateTime.now();

  List<String> get _kategoriler =>
      _tur == IslemTuru.gelir ? gelirKategorileri : giderKategorileri;

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    if (!_kategoriler.contains(_kategori)) _kategori = _kategoriler.first;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.onBilgi == null ? 'Yeni kayıt' : 'Okunan bilgileri kontrol et',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            SegmentedButton<IslemTuru>(
              segments: const [
                ButtonSegment(value: IslemTuru.gider, label: Text('Gider'), icon: Icon(Icons.remove)),
                ButtonSegment(value: IslemTuru.gelir, label: Text('Gelir'), icon: Icon(Icons.add)),
              ],
              selected: {_tur},
              onSelectionChanged: (s) => setState(() => _tur = s.first),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tutar,
              autofocus: widget.onBilgi == null,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Tutar (₺)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey(_tur),
              initialValue: _kategori,
              decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
              items: [
                for (final k in _kategoriler)
                  DropdownMenuItem(value: k, child: Text(k)),
              ],
              onChanged: (v) => setState(() => _kategori = v!),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _aciklama,
              decoration: const InputDecoration(labelText: 'Açıklama (isteğe bağlı)', border: OutlineInputBorder()),
            ),
            if (_tur == IslemTuru.gider) ...[
              const SizedBox(height: 12),
              const Text('Nerede harcadın? (harcama haritası için)'),
              Wrap(
                spacing: 6,
                children: [
                  for (final y in yerler)
                    ChoiceChip(
                      label: Text(y),
                      selected: _yer == y,
                      onSelected: (s) => setState(() => _yer = s ? y : null),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today),
              title: Text(tarihYaz(_tarih)),
              trailing: const Text('Değiştir'),
              onTap: () async {
                final t = await showDatePicker(
                  context: context,
                  initialDate: _tarih,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (t != null) {
                  setState(() => _tarih = DateTime(t.year, t.month, t.day, _tarih.hour, _tarih.minute));
                }
              },
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () {
                final tutar = sayiOku(_tutar.text);
                if (tutar == null || tutar <= 0) {
                  bilgiGoster(context, 'Geçerli bir tutar gir.');
                  return;
                }
                d.islemEkle(Islem(
                  tur: _tur,
                  tutar: tutar,
                  kategori: _kategori,
                  aciklama: _aciklama.text.trim(),
                  tarih: _tarih,
                  yer: _tur == IslemTuru.gider ? _yer : null,
                  kaynak: widget.kaynak,
                ));
                Navigator.pop(context);
                // Uyarı sistemi: riskli bir yerde harcama yapıldıysa hatırlat
                if (_tur == IslemTuru.gider && _yer != null && d.profil.riskliYerler.contains(_yer)) {
                  bilgiGoster(context, '⚠️ "$_yer" senin için riskli bir yer olarak işaretli.');
                } else if (d.butceKullanimi >= 1) {
                  bilgiGoster(context, '⚠️ Bu ayki bütçeni aştın!');
                }
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }
}
