import '../models.dart';
import 'islem_deposu.dart';
import 'veritabani.dart';

/// IslemDeposu'nun SQLite ile çalışan hali.
/// İşlemler telefondaki cepara.db dosyasının "islemler" tablosunda tutulur.
class SqliteIslemDeposu implements IslemDeposu {
  static const _tablo = 'islemler';

  @override
  Future<List<Islem>> hepsi() async {
    final db = await Veritabani.ornek.db;
    final satirlar = await db.query(_tablo, orderBy: 'tarih DESC');
    return satirlar.map(Islem.fromJson).toList();
  }

  @override
  Future<void> ekle(Islem islem) async {
    final db = await Veritabani.ornek.db;
    await db.insert(_tablo, islem.toJson());
  }

  @override
  Future<void> guncelle(Islem islem) async {
    final db = await Veritabani.ornek.db;
    await db.update(
      _tablo,
      islem.toJson(),
      where: 'id = ?',
      whereArgs: [islem.id],
    );
  }

  @override
  Future<void> sil(String id) async {
    final db = await Veritabani.ornek.db;
    await db.delete(_tablo, where: 'id = ?', whereArgs: [id]);
  }
}