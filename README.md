# TesbihEl — 3B Dijital Tesbih

Çevrimdışı çalışan, gerçek zamanlı 3B PBR tesbih ve zikir uygulaması (Flutter + GLSL).

## Öne çıkanlar
- 4 özel GLSL shader (`bead`, `imame`, `tassel`, `cord`) ile ışın izlemeli taneler, imame ve püskül
- 14 taş/ahşap teması (Oltu, Kehribar, Yeşim, Lapis, Kuka…), 33/99 tane, kesim ve ip seçenekleri
- Fotoğrafik stüdyo zeminleri (İznik Çini, Zümrüt Kadife, Lacivert Mermer, Bordo Kadife, Turkuaz Çini)
- Malzemeye özgü gerçek tıkırtı sesleri ve titreşim
- Nefes Halkası sayaç, Zen ve Cep (OLED karartma) modları, ses tuşuyla sayım
- Namaz tesbihatı rehberi, özel zikirler, günlük sayım
- Tek tuşla JSON yedekleme / geri yükleme (internet izni yok)

## Çalıştırma
```bash
flutter pub get
flutter run            # cihaz / emülatör
flutter build web --wasm
flutter test
```

## İkonlar
Ana görsel `assets/branding/app_icon_master.png`; tüm iOS / Android / Web ikonları
`py -3 tools/build_app_icons.py` ile yeniden üretilir.

## Sayaç verileri

Uygulamanın görünen adı TesbihEl, Flutter paket adı `tesbih_3d` ve depo adı `imame` olarak kullanılır. Mevcut kurulumlarla uyumluluk için paket kimlikleri ve yedek etiketi korunur.

İlk başarılı kayıttan sonra tane modu, sayaçlar, geçmiş ve ana ekran widget işlem numarası tek bir `imame_counter_v2` değerinden okunur. Eski sürüme dönüşte bu değişiklikler görünmez. Sürüm değiştirmeden önce JSON yedeği alın. Widget işlem numarası cihaza özeldir ve başka bir cihazdan içe aktarılmaz.

## Android imzalama

`android/key.properties.example` dosyasını `android/key.properties` olarak kopyalayın ve kendi yayın anahtarınızın bilgilerini girin. `storeFile` mutlak yol veya android klasörüne göre bir yol olabilir. Anahtar dosyasını ve parolaları Git'e eklemeyin.

`flutter build appbundle --release` için imza ayarları zorunludur. GitHub Actions her çalışmada geçici bir sertifika üretir. CI APK dosyası mağaza dağıtımına uygun değildir. Farklı CI çalışmaları birbirinin üzerine kurulamaz.
