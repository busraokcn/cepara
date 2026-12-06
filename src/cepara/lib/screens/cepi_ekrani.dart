import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui_ortak.dart';

/// Mutluluğa göre Cepi'nin yüzü.
String cepiYuzu(int mutluluk) => mutluluk >= 80
    ? '🤩'
    : mutluluk >= 60
        ? '😊'
        : mutluluk >= 40
            ? '😐'
            : mutluluk >= 20
                ? '😟'
                : '😵';

String cepiSozu(int mutluluk) => mutluluk >= 80
    ? 'Harikasın! Cüzdanımız çok sağlıklı.'
    : mutluluk >= 60
        ? 'İyi gidiyoruz, böyle devam!'
        : mutluluk >= 40
            ? 'Fena değil ama biraz dikkat edelim.'
            : mutluluk >= 20
                ? 'Karnım aç... Birikime biraz para ekler misin?'
                : 'Bütçe alarmı! Bana yardım et!';

/// Finansal tamagotchi: iyi para alışkanlıklarıyla büyüyen sanal dost.
class CepiEkrani extends StatelessWidget {
  const CepiEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final d = Cepara.of(context);
    final m = d.cepiMutluluk;
    final simdi = DateTime.now();
    final bugunKayit = d.islemler.any((e) =>
        e.tarih.year == simdi.year && e.tarih.month == simdi.month && e.tarih.day == simdi.day);
    final haftaBesleme = d.sonBesleme != null && simdi.difference(d.sonBesleme!).inDays < 7;
    final istekVazgecme = d.istekler.any((e) => e.vazgecildi);

    return Scaffold(
      appBar: AppBar(title: const Text('Cepi')),
      body: ListView(
        key: const PageStorageKey('cepi'),
        children: [
          const SizedBox(height: 16),
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.8, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: Curves.elasticOut,
              builder: (_, olcek, child) => Transform.scale(scale: olcek, child: child),
              child: Text(cepiYuzu(m), style: const TextStyle(fontSize: 110)),
            ),
          ),
          Center(
            child: Text('"${cepiSozu(m)}"',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
          ),
          BolumKarti(
            baslik: 'Durum',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Seviye ${d.cepiSeviye}'),
                const SizedBox(height: 4),
                LinearProgressIndicator(value: (d.cepiXp % 100) / 100, minHeight: 8),
                Text('${d.cepiXp % 100} / 100 XP', style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
                Text('Mutluluk %$m'),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: m / 100,
                  minHeight: 8,
                  color: m >= 60 ? Colors.green : m >= 35 ? Colors.orange : Colors.red,
                ),
              ],
            ),
          ),
          BolumKarti(
            baslik: 'Görevler',
            child: Column(
              children: [
                _Gorev('Bugün bir harcama/gelir kaydet', '+5 XP', bugunKayit),
                _Gorev('Bu hafta birikime para ekle (Cepi\'yi besle)', '+10 XP', haftaBesleme),
                _Gorev('Bu ay bütçeni aşma', 'Mutluluk', d.etkinButce > 0 && d.butceKullanimi < 1),
                _Gorev('İstek listesinden bir şeyden vazgeç', '+20 XP', istekVazgecme),
              ],
            ),
          ),
          const BolumKarti(
            baslik: 'Cepi nasıl mutlu olur?',
            child: Text(
              '• Ayın gerisinde harcarsan (ör. ayın yarısında bütçenin yarısından azı) mutlu olur.\n'
              '• Son 3 gün içinde kayıt tutarsan sevinir, unutursan üzülür.\n'
              '• Haftada en az bir kez birikime para eklemek onu doyurur.\n'
              '• Her kayıt, birikim ve vazgeçilen istek XP kazandırır; 100 XP = 1 seviye.',
            ),
          ),
        ],
      ),
    );
  }
}

class _Gorev extends StatelessWidget {
  final String ad, odul;
  final bool tamam;
  const _Gorev(this.ad, this.odul, this.tamam);

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(tamam ? Icons.check_circle : Icons.radio_button_unchecked,
            color: tamam ? Colors.green : null),
        title: Text(ad, style: TextStyle(decoration: tamam ? TextDecoration.lineThrough : null)),
        trailing: Text(odul),
      );
}
