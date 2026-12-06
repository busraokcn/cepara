import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/metin_ayristirici.dart';
import '../tasarim.dart';
import '../ui_ortak.dart';
import 'ozet_ekrani.dart';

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
    final simdi = DateTime.now();
    final liste = d.islemler
        .where((e) => _filtre == null || e.tur == _filtre)
        .toList();

    // Kayıtları günlere ayır (liste zaten yeniden eskiye sıralı)
    final gunler = <DateTime, List<Islem>>{};
    for (final e in liste) {
      gunler
          .putIfAbsent(
            DateTime(e.tarih.year, e.tarih.month, e.tarih.day),
            () => [],
          )
          .add(e);
    }

    return BolumSayfasi(
      bolum: Bolum.gelirGider,
      baslik: 'Gelir-Gider',
      altBaslik:
          '${ayAdlari[simdi.month - 1]} ayı • ${d.aydakiIslemler(simdi).length} kayıt',
      fab: (context) => FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => islemFormuAc(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ekle'),
      ),
      govde: (context) {
        final yazi = Theme.of(context).textTheme;
        return ListView(
          key: const PageStorageKey('islemler'),
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            // Fiş ve SMS ile hızlı ekleme
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _metindenEkle(context, fis: true),
                      icon: const Icon(Icons.document_scanner_rounded),
                      label: const Text('Fiş tara'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => _metindenEkle(context, fis: false),
                      icon: const Icon(Icons.sms_rounded),
                      label: const Text('SMS oku'),
                    ),
                  ),
                ],
              ),
            ),
            // Bu ayın özeti
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: _AyOzeti(
                      'Bu ay gelir',
                      d.buAyGelir,
                      gelirRengi,
                      Icons.south_west_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AyOzeti(
                      'Bu ay gider',
                      d.buAyGider,
                      giderRengi,
                      Icons.north_east_rounded,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: SegmentedButton<IslemTuru?>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: null, label: Text('Hepsi')),
                  ButtonSegment(value: IslemTuru.gelir, label: Text('Gelir')),
                  ButtonSegment(value: IslemTuru.gider, label: Text('Gider')),
                ],
                selected: {_filtre},
                onSelectionChanged: (s) => setState(() => _filtre = s.first),
              ),
            ),
            if (liste.isEmpty)
              Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  children: [
                    Icon(
                      Icons.receipt_long_rounded,
                      size: 56,
                      color: Theme.of(context).colorScheme.primary
                          .withValues(alpha: 0.4),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Kayıt yok. "Ekle" ile başla.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            for (final gun in gunler.entries) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(gunBasligi(gun.key), style: yazi.titleSmall),
                    ),
                    Text(_gunToplami(gun.value), style: yazi.bodySmall),
                  ],
                ),
              ),
              BolumKarti(
                child: Column(
                  children: [
                    for (final e in gun.value)
                      Dismissible(
                        key: ObjectKey(e),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          decoration: BoxDecoration(
                            color: giderRengi.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 16),
                          child: const Icon(
                            Icons.delete_rounded,
                            color: giderRengi,
                          ),
                        ),
                        onDismissed: (_) {
                          d.islemSil(e.id);
                          bilgiGoster(context, 'Kayıt silindi');
                        },
                        child: IslemSatiri(e, tarihli: false),
                      ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  /// Bir günün net toplamı: "+35.000,00 ₺" ya da "-1.165,50 ₺"
  String _gunToplami(List<Islem> l) {
    final net = l.fold(0.0, (t, e) => t + (e.gelirMi ? e.tutar : -e.tutar));
    return '${net >= 0 ? '+' : '-'}${paraYaz(net.abs())}';
  }

  /// Fiş veya SMS metnini okuyup forma dolduran pencere.
  Future<void> _metindenEkle(BuildContext context, {required bool fis}) async {
    final kontrol = TextEditingController();
    final sonuc = await showDialog<AyrisanIslem>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(fis ? Icons.document_scanner_rounded : Icons.sms_rounded),
        title: Text(fis ? 'Fiş oku (OCR)' : 'Banka SMS\'i oku'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                fis
                    ? 'Fişin üzerindeki yazıyı buraya yapıştır. (Kamera ile okuma telefona eklendiğinde bu adım otomatik olacak.)'
                    : 'Bankadan gelen harcama/gelir SMS\'ini buraya yapıştır.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: kontrol,
                maxLines: 8,
                decoration: const InputDecoration(
                  hintText: 'Metni buraya yapıştır',
                ),
              ),
              TextButton.icon(
                onPressed: () => kontrol.text = fis ? ornekFis : ornekSms,
                icon: const Icon(Icons.auto_fix_high_rounded),
                label: const Text('Örnek doldur'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () {
              final r = fis
                  ? fisCozumle(kontrol.text)
                  : smsCozumle(kontrol.text);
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
Future<void> islemFormuAc(
  BuildContext context, {
  AyrisanIslem? onBilgi,
  String kaynak = 'elle',
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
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
    text: widget.onBilgi?.tutar.toStringAsFixed(2).replaceAll('.', ',') ?? '',
  );
  late final _aciklama = TextEditingController(
    text: widget.onBilgi?.aciklama ?? '',
  );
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
        20,
        0,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.onBilgi == null
                  ? 'Yeni kayıt'
                  : 'Okunan bilgileri kontrol et',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SegmentedButton<IslemTuru>(
              segments: const [
                ButtonSegment(
                  value: IslemTuru.gider,
                  label: Text('Gider'),
                  icon: Icon(Icons.north_east_rounded),
                ),
                ButtonSegment(
                  value: IslemTuru.gelir,
                  label: Text('Gelir'),
                  icon: Icon(Icons.south_west_rounded),
                ),
              ],
              selected: {_tur},
              onSelectionChanged: (s) => setState(() => _tur = s.first),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tutar,
              autofocus: widget.onBilgi == null,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Tutar (₺)',
                prefixIcon: Icon(Icons.payments_rounded),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey(_tur),
              isExpanded: true,
              initialValue: _kategori,
              decoration: InputDecoration(
                labelText: 'Kategori',
                prefixIcon: Icon(kategoriIkonu(_kategori)),
              ),
              borderRadius: BorderRadius.circular(18),
              items: [
                for (final k in _kategoriler)
                  DropdownMenuItem(value: k, child: Text(k)),
              ],
              onChanged: (v) => setState(() => _kategori = v!),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _aciklama,
              decoration: const InputDecoration(
                labelText: 'Açıklama (isteğe bağlı)',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
            ),
            if (_tur == IslemTuru.gider) ...[
              const SizedBox(height: 12),
              Text(
                'Nerede harcadın? (harcama haritası için)',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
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
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              leading: const Icon(Icons.calendar_month_rounded),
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
                  setState(
                    () => _tarih = DateTime(
                      t.year,
                      t.month,
                      t.day,
                      _tarih.hour,
                      _tarih.minute,
                    ),
                  );
                }
              },
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 18),
              ),
              onPressed: () {
                final tutar = sayiOku(_tutar.text);
                if (tutar == null || tutar <= 0) {
                  bilgiGoster(context, 'Geçerli bir tutar gir.');
                  return;
                }
                d.islemEkle(
                  Islem(
                    tur: _tur,
                    tutar: tutar,
                    kategori: _kategori,
                    aciklama: _aciklama.text.trim(),
                    tarih: _tarih,
                    yer: _tur == IslemTuru.gider ? _yer : null,
                    kaynak: widget.kaynak,
                  ),
                );
                Navigator.pop(context);
                // Uyarı sistemi: riskli bir yerde harcama yapıldıysa hatırlat
                if (_tur == IslemTuru.gider &&
                    _yer != null &&
                    d.profil.riskliYerler.contains(_yer)) {
                  bilgiGoster(
                    context,
                    '⚠️ "$_yer" senin için riskli bir yer olarak işaretli.',
                  );
                } else if (d.butceKullanimi >= 1) {
                  bilgiGoster(context, '⚠️ Bu ayki bütçeni aştın!');
                } else {
                  bilgiGoster(
                    context,
                    '🌱 Kaydedildi, Cepi biraz büyüdü (+5 XP)',
                  );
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

/// Gelir-Gider ekranının üstündeki küçük ay özeti kutusu.
class _AyOzeti extends StatelessWidget {
  final String baslik;
  final double tutar;
  final Color renk;
  final IconData ikon;
  const _AyOzeti(this.baslik, this.tutar, this.renk, this.ikon);

  @override
  Widget build(BuildContext context) {
    final yazi = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: yumusakKutu(context, yaricap: 22),
      child: Row(
        children: [
          IkonKutusu(ikon, renk: renk, boyut: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(baslik, style: yazi.bodySmall),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    paraYaz(tutar),
                    style: yazi.titleSmall?.copyWith(
                      color: renk,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
