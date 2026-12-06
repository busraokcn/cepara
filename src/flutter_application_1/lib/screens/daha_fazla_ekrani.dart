import 'package:material_ui/material_ui.dart';

import 'asistan_ekrani.dart';
import 'ayarlar_ekrani.dart';
import 'harita_ekrani.dart';
import 'istek_listesi_ekrani.dart';
import 'katilim_ekrani.dart';

/// Diğer modüllere giriş menüsü.
class DahaFazlaEkrani extends StatelessWidget {
  const DahaFazlaEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    void git(Widget ekran) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => ekran));

    Widget oge(IconData ikon, String baslik, String alt, Widget ekran) => Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: ListTile(
            leading: Icon(ikon, size: 32),
            title: Text(baslik),
            subtitle: Text(alt),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => git(ekran),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Daha fazla')),
      body: ListView(
        key: const PageStorageKey('dahaFazla'),
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          oge(Icons.map, 'Harcama tetikleyici haritası',
              'Ne zaman ve nerede harcıyorsun? + Konum uyarısı', const HaritaEkrani()),
          oge(Icons.smart_toy, 'Akıllı asistan', 'Paranla ilgili soru sor', const AsistanEkrani()),
          oge(Icons.favorite_border, 'İstek listesi', '48 saat kuralıyla dürtüsel alışverişe dur de',
              const IstekListesiEkrani()),
          oge(Icons.account_balance, 'Katılım bankacılığı',
              'Faizsiz finansman, başvuru durumu, kredi notu', const KatilimEkrani()),
          oge(Icons.tune, 'Ayarlar ve kişiselleştirme', 'Gelir tipi, bütçe, tema, kurlar',
              const AyarlarEkrani()),
        ],
      ),
    );
  }
}
