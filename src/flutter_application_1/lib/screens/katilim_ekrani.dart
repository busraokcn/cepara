import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/katilim.dart';
import '../ui_ortak.dart';

/// Katılım bankacılığı sistemi:
/// - Faizsiz (murabaha) finansman hesaplayıcı ve başvuru
/// - Kredi (finansman) onay durumu takibi
/// - Tahmini KKB kredi notu
class KatilimEkrani extends StatelessWidget {
  const KatilimEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Katılım bankacılığı'),
          bottom: const TabBar(tabs: [
            Tab(text: 'Finansman'),
            Tab(text: 'Başvurularım'),
            Tab(text: 'Kredi notu'),
          ]),
        ),
        body: const TabBarView(children: [
          _FinansmanSekmesi(),
          _BasvurularSekmesi(),
          _KrediNotuSekmesi(),
        ]),
      ),
    );
  }
}

class _FinansmanSekmesi extends StatefulWidget {
  const _FinansmanSekmesi();

  @override
  State<_FinansmanSekmesi> createState() => _FinansmanSekmesiState();
}

class _FinansmanSekmesiState extends State<_FinansmanSekmesi> {
  final _urun = TextEditingController(text: 'Telefon');
  final _tutar = TextEditingController(text: '30000');
  final _oran = TextEditingController(text: '2,5');
  double _vade = 12;

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final tutar = sayiOku(_tutar.text) ?? 0;
    final oran = sayiOku(_oran.text) ?? 0;
    final h = murabahaHesapla(tutar: tutar, vadeAy: _vade.round(), aylikKarOrani: oran);

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const BolumKarti(
          baslik: 'Nasıl çalışır?',
          child: Text(
            'Katılım bankacılığında faiz yoktur. Banka almak istediğin ürünü satın alır ve '
            'üzerine baştan belli, SABİT bir kâr payı ekleyerek sana taksitle satar (murabaha). '
            'Toplam borcun sözleşmede belirlenir, sonradan artmaz.',
          ),
        ),
        BolumKarti(
          baslik: 'Finansman hesapla',
          child: Column(children: [
            TextField(controller: _urun, decoration: const InputDecoration(labelText: 'Ürün / amaç')),
            TextField(
              controller: _tutar,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Ürün bedeli (₺)'),
              onChanged: (_) => setState(() {}),
            ),
            TextField(
              controller: _oran,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Aylık kâr payı oranı (%)'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            Row(children: [
              const Text('Vade'),
              Expanded(
                child: Slider(
                  value: _vade,
                  min: 3,
                  max: 48,
                  divisions: 15,
                  label: '${_vade.round()} ay',
                  onChanged: (v) => setState(() => _vade = v),
                ),
              ),
              Text('${_vade.round()} ay'),
            ]),
            const Divider(),
            _Satir('Ürün bedeli', paraYaz(h.maliyet)),
            _Satir('Sabit kâr payı', paraYaz(h.toplamKar)),
            _Satir('Toplam geri ödeme', paraYaz(h.toplamBorc)),
            _Satir('Aylık taksit', paraYaz(h.aylikTaksit), kalin: true),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.send),
                label: const Text('Ön başvuru yap'),
                onPressed: tutar <= 0
                    ? null
                    : () {
                        final b = KrediBasvurusu(
                          urun: _urun.text.trim().isEmpty ? 'Finansman' : _urun.text.trim(),
                          tutar: tutar,
                          vadeAy: _vade.round(),
                          aylikKarOrani: oran,
                        );
                        d.basvuruEkle(b);
                        bilgiGoster(context, 'Başvuru alındı, inceleniyor... "Başvurularım" sekmesine bak.');
                        // Bankanın değerlendirmesini taklit et (birkaç saniye sonra)
                        Future.delayed(const Duration(seconds: 3), () {
                          d.basvuruGuncelle(basvuruDegerlendir(d, b));
                        });
                      },
              ),
            ),
          ]),
        ),
      ],
    );
  }
}

class _BasvurularSekmesi extends StatelessWidget {
  const _BasvurularSekmesi();

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    if (d.basvurular.isEmpty) {
      return const Center(child: Text('Henüz başvurun yok.'));
    }
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        if (d.aylikTaksitYuku > 0)
          BolumKarti(child: Text('Aktif aylık taksit yükün: ${paraYaz(d.aylikTaksitYuku)}')),
        for (final b in d.basvurular)
          BolumKarti(
            baslik: '${b.urun} • ${paraYaz(b.tutar)}',
            sag: Chip(
              avatar: Icon(
                switch (b.durum) {
                  BasvuruDurumu.inceleniyor => Icons.hourglass_top,
                  BasvuruDurumu.onaylandi => Icons.check_circle,
                  BasvuruDurumu.reddedildi => Icons.cancel,
                },
                color: switch (b.durum) {
                  BasvuruDurumu.inceleniyor => Colors.orange,
                  BasvuruDurumu.onaylandi => Colors.green,
                  BasvuruDurumu.reddedildi => Colors.red,
                },
              ),
              label: Text(switch (b.durum) {
                BasvuruDurumu.inceleniyor => 'İnceleniyor',
                BasvuruDurumu.onaylandi => 'Onaylandı',
                BasvuruDurumu.reddedildi => 'Reddedildi',
              }),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Durum adımları
                Row(children: [
                  _Adim('Başvuru', true),
                  _Adim('İnceleme', true),
                  _Adim('Sonuç', b.durum != BasvuruDurumu.inceleniyor),
                ]),
                const SizedBox(height: 8),
                Text('${b.vadeAy} ay • aylık %${b.aylikKarOrani.toStringAsFixed(2)} kâr payı • ${tarihYaz(b.tarih)}'),
                if (b.aciklama.isNotEmpty) Text(b.aciklama),
                if (b.durum == BasvuruDurumu.inceleniyor)
                  TextButton(
                    onPressed: () => d.basvuruGuncelle(basvuruDegerlendir(d, b)),
                    child: const Text('Durumu yenile'),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _KrediNotuSekmesi extends StatelessWidget {
  const _KrediNotuSekmesi();

  @override
  Widget build(BuildContext context) {
    final n = krediNotuTahminEt(Cepara.of(context));
    final renk = n.puan >= 1200 ? Colors.green : n.puan >= 900 ? Colors.orange : Colors.red;
    return ListView(
      children: [
        BolumKarti(
          baslik: 'Tahmini kredi notun',
          child: Column(children: [
            Text('${n.puan}', style: TextStyle(fontSize: 56, fontWeight: FontWeight.bold, color: renk)),
            Text('/ 1900 • ${n.seviye}'),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: n.puan / 1900, minHeight: 12, color: renk, borderRadius: BorderRadius.circular(6)),
          ]),
        ),
        BolumKarti(
          baslik: 'Notunu etkileyenler',
          child: Text(n.etkenler.isEmpty ? 'Yeterli veri yok.' : n.etkenler.join('\n')),
        ),
        const BolumKarti(
          baslik: 'Önemli',
          child: Text(
            'Bu not, uygulamaya girdiğin verilerden hesaplanan bir TAHMİNDİR. '
            'Resmi KKB / Findeks notunu sorgulamak için bankanın ya da Findeks\'in kendi '
            'uygulamasını kullanman gerekir. Cepara\'ya resmi sorgulama ileride, kurum '
            'anlaşması ve senin açık onayınla eklenebilir.',
          ),
        ),
      ],
    );
  }
}

class _Satir extends StatelessWidget {
  final String sol, sag;
  final bool kalin;
  const _Satir(this.sol, this.sag, {this.kalin = false});

  @override
  Widget build(BuildContext context) {
    final stil = TextStyle(fontWeight: kalin ? FontWeight.bold : null);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [
        Expanded(child: Text(sol, style: stil)),
        Text(sag, style: stil),
      ]),
    );
  }
}

class _Adim extends StatelessWidget {
  final String ad;
  final bool tamam;
  const _Adim(this.ad, this.tamam);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          Icon(tamam ? Icons.check_circle : Icons.circle_outlined,
              color: tamam ? Theme.of(context).colorScheme.primary : null, size: 20),
          Text(ad, style: Theme.of(context).textTheme.bodySmall),
        ]),
      );
}
