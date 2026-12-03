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
