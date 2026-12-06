# Birlikte Çalışma Rehberi

Cepara'yı iki kişi geliştiriyoruz. Bu rehber, birbirimizin işini bozmadan aynı anda
çalışabilmemiz için uyduğumuz kuralları anlatır. Kısa tutalım, ikimiz de uyalım.

## Altın kurallar

1. **`main`'e asla doğrudan kod gönderme.** `main` her zaman çalışan sürümdür.
2. **Her iş için yeni bir dal (branch) aç.** Bir dal = bir özellik ya da bir düzeltme.
3. **İş bitince Pull Request (PR) aç, diğerimiz baksın, sonra birleştir (merge).**
4. **Göndermeden önce testleri çalıştır.** `flutter analyze` ve `flutter test` temiz olmalı.
5. **Aynı dosyada aynı anda çalışacaksak önceden haber verelim.**

## Bir kere yapılacak kurulum

**Depo sahibi:** GitHub'da depo → **Settings → Collaborators → Add people** ile
diğer kişiyi ekler. Diğer kişi e-postasına gelen daveti kabul eder.

**İkimiz de:**

1. Flutter'ı kur: https://docs.flutter.dev/get-started/install
2. Depoyu bilgisayarına indir (klonla):
   - GitHub Desktop: **File → Clone repository** → `cepara`
   - ya da terminal: `git clone https://github.com/busraokcn/cepara.git`
3. Proje klasörüne gir ve paketleri indir:
   ```
   cd cepara/src/cepara
   flutter pub get
   flutter test
   ```
   Testler geçiyorsa kurulum tamam.

## Her yeni iş için adımlar

| Adım | GitHub Desktop | Terminal |
|---|---|---|
| 1. `main`'i güncelle | Current branch: `main` → **Fetch origin** → **Pull origin** | `git checkout main` ve `git pull` |
| 2. Yeni dal aç | **Current branch → New branch** | `git checkout -b ozellik/kamera-ile-fis` |
| 3. Kodla, ara ara kaydet | Değişikliklere kısa not yaz → **Commit** | `git add .` ve `git commit -m "..."` |
| 4. Kontrol et | (terminalde) | `flutter analyze` ve `flutter test` |
| 5. GitHub'a gönder | **Push origin** | `git push -u origin <dal-adı>` |
| 6. PR aç | **Create Pull Request** | GitHub sitesinde "Compare & pull request" |
| 7. Diğerimiz inceler | PR'a yorum yazar ya da **Approve** der | |
| 8. Birleştir ve temizle | GitHub'da **Merge** → **Delete branch** | |

Sonra yeni iş için 1. adıma dön.

### Dal adları

- Yeni özellik: `ozellik/kisa-aciklama` (ör. `ozellik/gps-konum`)
- Hata düzeltme: `duzeltme/kisa-aciklama` (ör. `duzeltme/cepi-mutluluk`)

Türkçe karakter ve boşluk kullanma: `ö` yerine `o`, boşluk yerine `-`.

### Commit mesajları

Ne yaptığını kısa ve net yaz: "İstek listesine silme düğmesi eklendi" iyi bir mesaj.
"değişiklik" ya da "asdf" gibi mesajlar yazma.

## İş bölümü

- Yapılacak her iş GitHub'da bir **Issue** olur (depo → **Issues → New issue**).
- İşi alan kişi Issue'yu kendine atar (**Assignees**). Böylece ikimiz aynı işe başlamayız.
- PR açarken açıklamaya `Closes #5` yazarsan, PR birleşince 5 numaralı Issue kendiliğinden kapanır.

### Ortak dosyalar: dokunmadan önce haber ver

Şu dosyaları neredeyse her özellik değiştirir, aynı anda düzenlersek çakışma çıkar:

- `lib/app_state.dart`: tüm veriler ve hesaplar
- `lib/models.dart`: veri tipleri
- `lib/main.dart`: alt menü
- `pubspec.yaml`: paketler

Ekranlar (`lib/screens/`) ve servisler (`lib/services/`) ayrı dosyalarda durduğu için
ikimiz farklı ekranlarda rahatça çalışabiliriz.

## Çakışma (conflict) olursa

İkimiz aynı dosyanın aynı satırlarını değiştirirsek Git hangisini alacağını bilemez ve sorar.
Bu normaldir, korkma:

1. Kendi dalındayken `main`'deki yenilikleri al:
   GitHub Desktop'ta **Branch → Update from main**, terminalde `git merge main`.
2. Çakışan dosyada şöyle bir bölüm görürsün:
   ```
   <<<<<<< HEAD
   senin kodun
   =======
   arkadaşının kodu
   >>>>>>> main
   ```
3. İkisinden doğru olanı (çoğu zaman ikisini birleştirerek) bırak, `<<<<<<<`, `=======`,
   `>>>>>>>` satırlarını sil.
4. `flutter test` çalıştır, geçiyorsa commit'le ve gönder.
5. Emin olamazsan birleştirmeden önce diğerimize sor.

Çakışmayı azaltmak için **dalları kısa tut** (birkaç günde bitecek işler) ve
**`main`'i sık sık kendi dalına al**.

## PR incelerken neye bakalım?

- [ ] GitHub'daki otomatik kontroller (analiz + testler) yeşil mi?
- [ ] Uygulama açılıyor mu? Yeni özelliği emülatörde ya da tarayıcıda denedin mi?
- [ ] Açıklama ne yapıldığını anlatıyor mu?
- [ ] Gereksiz dosya (ör. `build/`, kişisel ayar dosyaları) eklenmemiş mi?

Beğenmediğin bir şey varsa PR'a yorum yaz, birlikte düzeltelim. İnceleme kişisel değildir. 🙂
