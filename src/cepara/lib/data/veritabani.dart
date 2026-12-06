import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Uygulamanın tek SQLite veritabanı.
/// Her yerden aynı bağlantıyı kullanmak için: Veritabani.ornek.db
class Veritabani {
  Veritabani._();
  static final Veritabani ornek = Veritabani._();

  static const _dosyaAdi = 'cepara.db';
  static const _surum = 1;

  Future<Database>? _acilis;

  /// Veritabanını ilk istendiğinde açar, sonra hep aynısını döndürür.
  Future<Database> get db => _acilis ??= _ac();

  Future<Database> _ac() async {
    final klasor = await getDatabasesPath();
    final yol = join(klasor, _dosyaAdi);
    return openDatabase(yol, version: _surum, onCreate: _olustur);
  }

  /// Sadece uygulama telefona ilk kurulduğunda bir kez çalışır.
  Future<void> _olustur(Database db, int surum) async {
    await db.execute('''
      CREATE TABLE islemler (
        id        TEXT PRIMARY KEY,
        tur       TEXT NOT NULL,
        tutar     REAL NOT NULL,
        kategori  TEXT NOT NULL,
        aciklama  TEXT NOT NULL DEFAULT '',
        tarih     TEXT NOT NULL,
        yer       TEXT,
        kaynak    TEXT NOT NULL DEFAULT 'elle',
        enlem     REAL,
        boylam    REAL
      )
    ''');
    await db.execute('CREATE INDEX idx_islemler_tarih ON islemler(tarih)');
  }
}