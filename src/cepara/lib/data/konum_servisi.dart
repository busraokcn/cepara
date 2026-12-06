/// Telefonun şu anki konumunu verir.
/// İzin verilmezse ya da konum alınamazsa null döner; o zaman harcama
/// konumsuz kaydedilir.
///
/// Kullanım:
///   final konum = await konumAl();
///   Islem(..., enlem: konum?.enlem, boylam: konum?.boylam);
///
/// ŞİMDİLİK HEP null DÖNER. Gerçek GPS (geolocator paketi) sonra eklenecek.
Future<({double enlem, double boylam})?> konumAl() async => null;
