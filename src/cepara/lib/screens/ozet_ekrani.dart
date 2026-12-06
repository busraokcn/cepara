import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/asistan.dart';
import '../ui_ortak.dart';
import 'cepi_ekrani.dart';

/// Ana sayfa: bakiye, bütçe, akıllı uyarılar, Cepi.
class OzetEkrani extends StatelessWidget {
  final void Function(int sekme) sekmeyeGit;
  const OzetEkrani({super.key, required this.sekmeyeGit});

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final renk = Theme.of(context).colorScheme;
    final uyarilar = uyarilariUret(d);

    return Scaffold(
      appBar: AppBar(title: Text('Merhaba ${d.profil.ad} 👋')),
      body: ListView(
        key: const PageStorageKey('ozet'),
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // Bakiye kartı
          Card(
            margin: const EdgeInsets.all(16),
            color: renk.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Toplam bakiye'),
                  Text(paraYaz(d.bakiye),
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _MiniBilgi('Bu ay gelir', paraYaz(d.buAyGelir), Colors.green)),
                    Expanded(child: _MiniBilgi('Bu ay gider', paraYaz(d.buAyGider), Colors.red)),
                  ]),
                ],
              ),
            ),
          ),

          // Bütçe kartı: sabit ve düzensiz gelire göre kişiselleşir
          BolumKarti(
            baslik: d.profil.gelirTipi == GelirTipi.sabit
                ? 'Bütçe (maaşa ${d.maasaKalanGun} gün)'
                : 'Bütçe (düzensiz gelir modu)',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(
                  value: d.butceKullanimi.clamp(0, 1),
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(5),
                  color: d.butceKullanimi >= 1
                      ? Colors.red
                      : d.butceKullanimi >= 0.8
                          ? Colors.orange
                          : renk.primary,
                ),
                const SizedBox(height: 8),
                Text('${paraYaz(d.buAyGider)} / ${paraYaz(d.etkinButce)}'),
                const SizedBox(height: 4),
                Text('Bugün güvenle harcayabileceğin: ${paraYaz(d.gunlukGuvenliLimit)}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                if (d.profil.gelirTipi == GelirTipi.duzensiz)
                  Text('Son 3 ay ortalama gelirin: ${paraYaz(d.son3AyOrtalamaGelir)}'),
              ],
            ),
          ),

          // Yapay zekâ uyarıları
          BolumKarti(
            baslik: 'Akıllı uyarılar',
            child: uyarilar.isEmpty
                ? const Text('Her şey yolunda 🎉')
                : Column(
                    children: [
                      for (final u in uyarilar)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            switch (u.seviye) {
                              UyariSeviyesi.tehlike => Icons.error,
                              UyariSeviyesi.dikkat => Icons.warning_amber,
                              UyariSeviyesi.bilgi => Icons.lightbulb_outline,
                            },
                            color: switch (u.seviye) {
                              UyariSeviyesi.tehlike => Colors.red,
                              UyariSeviyesi.dikkat => Colors.orange,
                              UyariSeviyesi.bilgi => renk.primary,
                            },
                          ),
                          title: Text(u.mesaj),
                        ),
                    ],
                  ),
          ),

          // Cepi özeti
          BolumKarti(
            baslik: 'Cepi',
            sag: TextButton(onPressed: () => sekmeyeGit(3), child: const Text('Git')),
            child: Row(
              children: [
                Text(cepiYuzu(d.cepiMutluluk), style: const TextStyle(fontSize: 44)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Seviye ${d.cepiSeviye} • Mutluluk %${d.cepiMutluluk}'),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(value: d.cepiMutluluk / 100),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Son işlemler
          BolumKarti(
            baslik: 'Son işlemler',
            sag: TextButton(onPressed: () => sekmeyeGit(1), child: const Text('Tümü')),
            child: d.islemler.isEmpty
                ? const Text('Henüz kayıt yok.')
                : Column(
                    children: [
                      for (final i in d.islemler.take(4))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(kategoriIkonu(i.kategori)),
                          title: Text(i.aciklama.isEmpty ? i.kategori : i.aciklama),
                          trailing: Text(
                            '${i.gelirMi ? '+' : '-'}${paraYaz(i.tutar)}',
                            style: TextStyle(color: i.gelirMi ? Colors.green : Colors.red),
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

class _MiniBilgi extends StatelessWidget {
  final String baslik, deger;
  final Color renk;
  const _MiniBilgi(this.baslik, this.deger, this.renk);

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(baslik, style: Theme.of(context).textTheme.bodySmall),
          Text(deger, style: TextStyle(color: renk, fontWeight: FontWeight.bold)),
        ],
      );
}
