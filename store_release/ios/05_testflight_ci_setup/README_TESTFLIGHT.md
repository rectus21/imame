# TestFlight ve App Store Connect Otomatik Yayın Rehberi (Windows'tan)

Apple Developer hesabınız onaylandıktan sonra tek tıkla TestFlight'a imzalı `.ipa` göndermek için hazırlanmış adımlar:

## 1. Gizlilik Politikası URL'sini Yayınlayın
1. GitHub'da `rectus21/imame` deposuna girip **Settings → Pages** sekmesini açın.
2. Source: **Deploy from a branch** seçin; Branch olarak **`main`** ve **`/docs`** klasörünü seçip kaydedin.
3. Birkaç dakika içinde `https://rectus21.github.io/imame/privacy-policy.html` adresi aktif olur.

## 2. Apple Developer Portalında Oluşturulacaklar
1. **Bundle ID:** Identifiers → App IDs altından `com.rectus.tesbih3d` oluşturun.
2. **Distribution Certificate (.p12):** Certificates → *Apple Distribution* oluşturup şifreli `.p12` olarak dışa aktarın (Windows'ta OpenSSL ile de `.cer` + `.key` birleştirilip `.p12` yapılır).
3. **Provisioning Profile (.mobileprovision):** Profiles → Distribution → *App Store Connect* seçip `com.rectus.tesbih3d` ile bağlayarak `.mobileprovision` indirin.
4. **App Store Connect API Anahtarı (.p8):** App Store Connect → Users and Access → Integrations → App Store Connect API altından *App Manager* yetkili bir anahtar oluşturun (`Key ID`, `Issuer ID` ve `.p8` dosyası).

## 3. GitHub Secrets (`rectus21/imame → Settings → Secrets and variables → Actions`)
Aşağıdaki 7 secret eklendiğinde [ios-testflight.yml](../../../.github/workflows/ios-testflight.yml) tamamen otomatik çalışır:
- `APPLE_TEAM_ID`: 10 haneli Apple Team ID
- `APPLE_DISTRIBUTION_CERT_P12_BASE64`: `.p12` dosyasının base64 çıktısı
- `APPLE_DISTRIBUTION_CERT_PASSWORD`: `.p12` şifresi
- `APPLE_PROVISIONING_PROFILE_BASE64`: `.mobileprovision` dosyasının base64 çıktısı
- `APPLE_API_KEY_P8_BASE64`: `.p8` dosyasının base64 çıktısı
- `APPLE_API_KEY_ID`: API Key ID (ör. `ABCD1234EF`)
- `APPLE_API_ISSUER_ID`: Issuer ID UUID'si

## 4. TestFlight Yüklemesini Tetikleme
GitHub → **Actions → iOS TestFlight Release → Run workflow** butonuna basın (isteğe bağlı build numarası girin). Workflow `flutter analyze`, `flutter test`, imzalı `flutter build ipa` ve `xcrun altool --upload-app` adımlarını otomatik çalıştırır.
