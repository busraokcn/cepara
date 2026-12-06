import '../models.dart';

/// İşlemlerin nerede saklandığını uygulamanın geri kalanından gizleyen arayüz.
/// Ekranlar yalnızca bu fonksiyonları bilir; verinin SQLite'ta mı başka bir
/// yerde mi durduğunu bilmek zorunda kalmaz.
///
/// SqliteIslemDeposu bu arayüzü "veri/veritabani" dalında SQLite ile dolduracak.
abstract class IslemDeposu {
  /// Bütün işlemler, en yeni en üstte.
  Future<List<Islem>> hepsi();

  Future<void> ekle(Islem islem);

  /// [islem]'in id'si ile kayıtlı olanı yenisiyle değiştirir.
  Future<void> guncelle(Islem islem);

  Future<void> sil(String id);
}
