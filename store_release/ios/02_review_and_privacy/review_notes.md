# App Review Notes, Yaş Derecelendirmesi & Gizlilik Beyanı

## 1. App Review Notes (App Store Connect'e Yapıştırılacak Metin — EN)
```
Thank you for reviewing TesbihEl.

- No Login / No Demo Account Required: TesbihEl is 100% offline and does not include user accounts, authentication, subscriptions, in-app purchases, or ads.
- Core Usage: Drag a bead downward along the vertical cord to pull and count (or tap in Pocket Mode). Tap "Atölye" at the bottom to preview all 16 materials, 8 bead cuts (Beyzi, Silindir, Arpa, Kesme, etc.), 3 bead sizes, tassel styles, cord colors, and 10 studio backdrops. Tap "İmame" to open the engraving/imame customization sheet or the settings/guide icons at the top left.
- Permissions: Only device motion (NSMotionUsageDescription) is optionally used to tilt studio lighting reflections and tassel pendulum swing. No personal data is collected or transmitted anywhere.
- Privacy Policy: Accessible offline inside Settings ("Gizlilik Politikası" / "Privacy Policy") and hosted at https://rectus21.github.io/imame/privacy-policy.html.
```

*(Türkçe Referans Özeti: Uygulama %100 çevrimdışıdır; giriş, demo hesabı, reklam veya uygulama içi satın alma yoktur. Yalnızca ışık/püskül eğimi için isteğe bağlı hareket sensörü kullanılır.)*

---

## 2. Apple App Store 2026 Yaş Derecelendirmesi (Age Rating)
App Store Connect -> **App Information -> Age Rating** bölümünde seçilecekler:
- **Sonuç:** **4+**
- **Tüm içerik soruları (Violence, Horror, Medical, Gambling, Profanity, Mature, Alcohol/Tobacco, User-Generated Content, Web Access, Loot Boxes, AI Content):** **None / No**
- **13+ / 16+ / 18+ ek soruları:** Hepsi **No** (uygulama içi reklam, tarayıcı, sohbet, kullanıcı hesabı veya yapay zekâ üretimi yok).

---

## 3. App Privacy Nutrition Labels (Gizlilik Etiketleri)
App Store Connect -> **App Privacy** bölümünde seçilecekler:
- **"Does this app collect any data from this app?"** -> **No, we do not collect data from this app.**
- (`ios/Runner/PrivacyInfo.xcprivacy` dosyasında `NSPrivacyTracking = false`, `NSPrivacyCollectedDataTypes = []` ve yalnızca Flutter `SharedPreferences` yerel ayarları için `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`) tanımlıdır.)

---

## 4. Export Compliance (İhracat Uyumluluğu)
- `Info.plist` içinde `ITSAppUsesNonExemptEncryption = false` tanımlı olduğu için gönderim sırasında ek şifreleme belgesi yüklenmesine gerek kalmaz.
