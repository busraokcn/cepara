// Uygulamadaki tüm veri tipleri (modeller) burada.
// Her model, telefona kaydedilebilmesi için toJson / fromJson içerir.

enum IslemTuru { gelir, gider }

enum GelirTipi { sabit, duzensiz }

enum BasvuruDurumu { inceleniyor, onaylandi, reddedildi }

String yeniId() => DateTime.now().microsecondsSinceEpoch.toString();

/// Bir gelir ya da gider kaydı.
class Islem {
  final String id;
  final IslemTuru tur;
  final double tutar;
  final String kategori;
  final String aciklama;
  final DateTime tarih;
  final String? yer; // Harcamanın yapıldığı yer (konum tabanlı uyarılar için)
  final String kaynak; // 'elle', 'fis' (OCR) veya 'sms'
  final double? enlem; // GPS konumu; konum eklenmediyse null
  final double? boylam;

  Islem({
    String? id,
    required this.tur,
    required this.tutar,
    required this.kategori,
    this.aciklama = '',
    DateTime? tarih,
    this.yer,
    this.kaynak = 'elle',
    this.enlem,
    this.boylam,
  })  : id = id ?? yeniId(),
        tarih = tarih ?? DateTime.now();

  bool get gelirMi => tur == IslemTuru.gelir;

  /// Bölgeler ekranında yalnızca konumlu harcamalar kullanılır.
  bool get konumluMu => enlem != null && boylam != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'tur': tur.name,
        'tutar': tutar,
        'kategori': kategori,
        'aciklama': aciklama,
        'tarih': tarih.toIso8601String(),
        'yer': yer,
        'kaynak': kaynak,
        'enlem': enlem,
        'boylam': boylam,
      };

  factory Islem.fromJson(Map<String, dynamic> j) => Islem(
        id: j['id'],
        tur: IslemTuru.values.byName(j['tur']),
        tutar: (j['tutar'] as num).toDouble(),
        kategori: j['kategori'],
        aciklama: j['aciklama'] ?? '',
        tarih: DateTime.parse(j['tarih']),
        yer: j['yer'],
        kaynak: j['kaynak'] ?? 'elle',
        enlem: (j['enlem'] as num?)?.toDouble(),
        boylam: (j['boylam'] as num?)?.toDouble(),
      );
}

enum RiskSeviyesi { dusuk, orta, yuksek }

/// Birbirine 200 m'den yakın harcamaların oluşturduğu bölge.
/// Risk servisi (lib/data/risk_servisi.dart) hesaplar, Bölgeler ekranı gösterir.
class Bolge {
  final String ad; // Bölgedeki en sık "yer" (ör. "AVM"), yoksa "Bölge 1" gibi
  final double enlem; // Bölgenin merkezi
  final double boylam;
  final List<Islem> islemler; // Bölgedeki harcamalar
  final double butceOrani; // Bölgedeki toplam / aylık bütçe (0.33 = bütçenin %33'ü)
  final int? riskPuani; // 0-100; 5'ten az harcama varsa null (yeterli veri yok)

  const Bolge({
    required this.ad,
    required this.enlem,
    required this.boylam,
    required this.islemler,
    required this.butceOrani,
    this.riskPuani,
  });

  int get harcamaSayisi => islemler.length;

  double get toplamTutar => islemler.fold(0.0, (t, e) => t + e.tutar);

  /// 0-33 düşük (yeşil), 34-66 orta (turuncu), 67-100 yüksek (kırmızı).
  /// Puan yoksa (yeterli veri yoksa) null.
  RiskSeviyesi? get seviye {
    final p = riskPuani;
    if (p == null) return null;
    if (p <= 33) return RiskSeviyesi.dusuk;
    if (p <= 66) return RiskSeviyesi.orta;
    return RiskSeviyesi.yuksek;
  }
}

/// Döviz / altın cinsinden birikim hedefi.
class BirikimHedefi {
  final String id;
  final String ad;
  final String doviz; // TRY, USD, EUR, ALTIN (gram)
  final double hedef;
  final double biriken;

  BirikimHedefi({
    String? id,
    required this.ad,
    required this.doviz,
    required this.hedef,
    this.biriken = 0,
  }) : id = id ?? yeniId();

  double get oran => hedef <= 0 ? 0 : (biriken / hedef).clamp(0, 1);

  BirikimHedefi copyWith({double? biriken}) => BirikimHedefi(
        id: id,
        ad: ad,
        doviz: doviz,
        hedef: hedef,
        biriken: biriken ?? this.biriken,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'ad': ad, 'doviz': doviz, 'hedef': hedef, 'biriken': biriken};

  factory BirikimHedefi.fromJson(Map<String, dynamic> j) => BirikimHedefi(
        id: j['id'],
        ad: j['ad'],
        doviz: j['doviz'],
        hedef: (j['hedef'] as num).toDouble(),
        biriken: (j['biriken'] as num).toDouble(),
      );
}

/// İstek listesindeki bir ürün.
class IstekOgesi {
  final String id;
  final String ad;
  final double fiyat;
  final DateTime eklenme;
  final bool alindi;
  final bool vazgecildi;

  IstekOgesi({
    String? id,
    required this.ad,
    required this.fiyat,
    DateTime? eklenme,
    this.alindi = false,
    this.vazgecildi = false,
  })  : id = id ?? yeniId(),
        eklenme = eklenme ?? DateTime.now();

  /// "48 saat kuralı": dürtüsel alışverişi önlemek için bekleme süresi.
  Duration get kalanBekleme {
    final bitis = eklenme.add(const Duration(hours: 48));
    final kalan = bitis.difference(DateTime.now());
    return kalan.isNegative ? Duration.zero : kalan;
  }

  IstekOgesi copyWith({bool? alindi, bool? vazgecildi}) => IstekOgesi(
        id: id,
        ad: ad,
        fiyat: fiyat,
        eklenme: eklenme,
        alindi: alindi ?? this.alindi,
        vazgecildi: vazgecildi ?? this.vazgecildi,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'ad': ad,
        'fiyat': fiyat,
        'eklenme': eklenme.toIso8601String(),
        'alindi': alindi,
        'vazgecildi': vazgecildi,
      };

  factory IstekOgesi.fromJson(Map<String, dynamic> j) => IstekOgesi(
        id: j['id'],
        ad: j['ad'],
        fiyat: (j['fiyat'] as num).toDouble(),
        eklenme: DateTime.parse(j['eklenme']),
        alindi: j['alindi'] ?? false,
        vazgecildi: j['vazgecildi'] ?? false,
      );
}

/// Katılım bankacılığı finansman (murabaha) başvurusu.
class KrediBasvurusu {
  final String id;
  final String urun;
  final double tutar;
  final int vadeAy;
  final double aylikKarOrani; // yüzde, örn. 2.5
  final BasvuruDurumu durum;
  final String aciklama;
  final DateTime tarih;

  KrediBasvurusu({
    String? id,
    required this.urun,
    required this.tutar,
    required this.vadeAy,
    required this.aylikKarOrani,
    this.durum = BasvuruDurumu.inceleniyor,
    this.aciklama = '',
    DateTime? tarih,
  })  : id = id ?? yeniId(),
        tarih = tarih ?? DateTime.now();

  KrediBasvurusu copyWith({BasvuruDurumu? durum, String? aciklama}) =>
      KrediBasvurusu(
        id: id,
        urun: urun,
        tutar: tutar,
        vadeAy: vadeAy,
        aylikKarOrani: aylikKarOrani,
        durum: durum ?? this.durum,
        aciklama: aciklama ?? this.aciklama,
        tarih: tarih,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'urun': urun,
        'tutar': tutar,
        'vadeAy': vadeAy,
        'aylikKarOrani': aylikKarOrani,
        'durum': durum.name,
        'aciklama': aciklama,
        'tarih': tarih.toIso8601String(),
      };

  factory KrediBasvurusu.fromJson(Map<String, dynamic> j) => KrediBasvurusu(
        id: j['id'],
        urun: j['urun'],
        tutar: (j['tutar'] as num).toDouble(),
        vadeAy: j['vadeAy'],
        aylikKarOrani: (j['aylikKarOrani'] as num).toDouble(),
        durum: BasvuruDurumu.values.byName(j['durum']),
        aciklama: j['aciklama'] ?? '',
        tarih: DateTime.parse(j['tarih']),
      );
}

/// Kullanıcının kişiselleştirme ayarları.
class Profil {
  final String ad;
  final GelirTipi gelirTipi;
  final double aylikGelir; // Sabit gelirde maaş, düzensizde tahmini ortalama
  final int maasGunu; // Ayın kaçında maaş yatıyor (sabit gelir için)
  final double aylikButce;
  final int temaRengi; // Renk değeri (ARGB)
  final bool koyuMod;
  final List<String> riskliYerler; // Konum tabanlı uyarı verilecek yerler
  final Map<String, double> kurlar; // 1 birim döviz kaç TL

  const Profil({
    this.ad = '',
    this.gelirTipi = GelirTipi.sabit,
    this.aylikGelir = 0,
    this.maasGunu = 1,
    this.aylikButce = 0,
    this.temaRengi = 0xFF00897B,
    this.koyuMod = false,
    this.riskliYerler = const ['AVM', 'Kafe'],
    this.kurlar = const {'TRY': 1, 'USD': 42.5, 'EUR': 49.5, 'ALTIN': 5800},
  });

  Profil copyWith({
    String? ad,
    GelirTipi? gelirTipi,
    double? aylikGelir,
    int? maasGunu,
    double? aylikButce,
    int? temaRengi,
    bool? koyuMod,
    List<String>? riskliYerler,
    Map<String, double>? kurlar,
  }) =>
      Profil(
        ad: ad ?? this.ad,
        gelirTipi: gelirTipi ?? this.gelirTipi,
        aylikGelir: aylikGelir ?? this.aylikGelir,
        maasGunu: maasGunu ?? this.maasGunu,
        aylikButce: aylikButce ?? this.aylikButce,
        temaRengi: temaRengi ?? this.temaRengi,
        koyuMod: koyuMod ?? this.koyuMod,
        riskliYerler: riskliYerler ?? this.riskliYerler,
        kurlar: kurlar ?? this.kurlar,
      );

  Map<String, dynamic> toJson() => {
        'ad': ad,
        'gelirTipi': gelirTipi.name,
        'aylikGelir': aylikGelir,
        'maasGunu': maasGunu,
        'aylikButce': aylikButce,
        'temaRengi': temaRengi,
        'koyuMod': koyuMod,
        'riskliYerler': riskliYerler,
        'kurlar': kurlar,
      };

  factory Profil.fromJson(Map<String, dynamic> j) => Profil(
        ad: j['ad'] ?? '',
        gelirTipi: GelirTipi.values.byName(j['gelirTipi'] ?? 'sabit'),
        aylikGelir: (j['aylikGelir'] as num? ?? 0).toDouble(),
        maasGunu: j['maasGunu'] ?? 1,
        aylikButce: (j['aylikButce'] as num? ?? 0).toDouble(),
        temaRengi: j['temaRengi'] ?? 0xFF00897B,
        koyuMod: j['koyuMod'] ?? false,
        riskliYerler: List<String>.from(j['riskliYerler'] ?? const []),
        kurlar: (j['kurlar'] as Map<String, dynamic>? ??
                const {'TRY': 1, 'USD': 42.5, 'EUR': 49.5, 'ALTIN': 5800})
            .map((k, v) => MapEntry(k, (v as num).toDouble())),
      );
}

const giderKategorileri = [
  'Market',
  'Kafe/Restoran',
  'Ulaşım',
  'Fatura',
  'Kira',
  'Giyim',
  'Eğlence',
  'Sağlık',
  'Eğitim',
  'Diğer',
];

const gelirKategorileri = ['Maaş', 'Serbest iş', 'Burs', 'Harçlık', 'Diğer'];

/// Her ay ödenmesi gereken, isteğe bağlı olmayan giderler.
/// Harcama alışkanlığı hesaplarında (tetikleyici, Cepi, haftalık karşılaştırma)
/// bunlar sayılmaz, çünkü kişinin "dürtüyle" harcadığı para değildir.
const zorunluKategoriler = {'Kira', 'Fatura'};

bool zorunluMu(Islem i) => zorunluKategoriler.contains(i.kategori);

const yerler = ['Ev', 'İş/Okul', 'AVM', 'Market', 'Kafe', 'Çarşı', 'İnternet'];
