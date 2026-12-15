import '../services/dhikr_history.dart' show StatsPeriod;

enum AppLanguage {
  tr('tr', 'Türkçe'),
  en('en', 'English');

  const AppLanguage(this.code, this.label);
  final String code;
  final String label;

  static AppLanguage fromCode(String? code) =>
      code == 'en' ? AppLanguage.en : AppLanguage.tr;
}

class AppStrings {
  const AppStrings(this.lang);
  final AppLanguage lang;

  bool get isTr => lang == AppLanguage.tr;

  String get appTitle => 'TesbihEl';
  String get loadingLabel =>
      isTr ? 'TESBİH HAZIRLANIYOR' : 'PREPARING TASBEEH';
  String get counterSaveError => isTr
      ? 'Sayaç kaydedilemedi. Son değişiklikler kaybolabilir.'
      : 'Could not save the counter. Recent changes may be lost.';
  String get roundUnit => isTr ? 'TUR' : 'ROUND';

  // Camera modes
  String get full3DMode => isTr ? 'İMAME VİTRİN' : 'IMAME VIEW';
  String get closeMode => isTr ? 'ZİKİR ÇEKİM' : 'DHIKR PULL';

  // Hints
  String get hintFull3D => isTr
      ? 'AŞAĞI ÇEK: SAY  ·  YATAY SÜRÜKLE: İMAMEYİ ÇEVİR'
      : 'PULL DOWN: COUNT  ·  DRAG SIDEWAYS: ROTATE';
  String get hintClose => isTr
      ? 'YATAY SÜRÜKLE: İMAMEYİ İNCELE  ·  AŞAĞI ÇEK: ZİKRE DÖN'
      : 'DRAG SIDEWAYS: ROTATE IMAME  ·  PULL DOWN: COUNT';

  // Bottom bar
  String get studioButton => isTr ? 'Atölye' : 'Studio';
  String get inspectClosely => isTr ? 'Yakından incele' : 'Inspect closely';
  String get exitShowcaseTooltip => isTr ? 'Vitrinden çık' : 'Exit showcase';
  String get imameButton => isTr ? 'İmame' : 'Imame';
  String get pocketModeTooltip =>
      isTr ? 'Cep Modu (Ekranı Karart)' : 'Pocket Mode (Blackout)';
  String get pocketModeTitle => isTr ? 'Cep Modu' : 'Pocket Mode';
  String get pocketModeDesc => isTr
      ? 'OLED ekranı tamamen karartarak dokunarak veya ses tuşuyla say'
      : 'Black out OLED screen to count eyes-free by tap or volume keys';
  String get pocketModeStart => isTr ? 'Başlat' : 'Start';
  String get pocketHintTap => isTr ? 'DOKUN: +1' : 'TAP: +1';
  String get pocketHintExit => isTr ? 'BASILI TUT: ÇIK' : 'HOLD: EXIT';
  String get themesAndTassel => isTr ? 'TEMA & KAMÇI' : 'THEME & TASSEL';
  String get imameAndName => isTr ? 'İMAME & İSİM' : 'IMAME & NAME';
  String get soundOn => isTr ? 'SES AÇIK' : 'SOUND ON';
  String get soundOff => isTr ? 'SESSİZ' : 'MUTED';
  String get reset => isTr ? 'SIFIRLA' : 'RESET';
  String get resetConfirm => isTr ? 'EMİN MİSİN?' : 'CONFIRM?';

  // Quick access bar (concept A)
  String get quickZikir => isTr ? 'Zikir' : 'Dhikr';
  String get quickStudio => isTr ? 'Atölye' : 'Studio';
  String get quickStats => isTr ? 'İstatistik' : 'Stats';
  String get quickSettings => isTr ? 'Ayarlar' : 'Settings';
  String get undoButton => isTr ? 'Geri Al' : 'Undo';
  String get resetButton => isTr ? 'Sıfırla' : 'Reset';
  String get resetArmedLabel => isTr ? 'Emin misin?' : 'Sure?';
  String resetArmedHint(int total) => isTr
      ? 'Tekrar dokun: $total sayım sıfırlanacak'
      : 'Tap again: $total counts will be reset';
  String get studioSheetTitle => isTr ? 'Atölye' : 'Studio';
  String get studioSheetSubtitle => isTr
      ? 'Tesbihinizi zevkinize göre tasarlayın.'
      : 'Design your tasbeeh to your taste.';
  String get favoritesTitle => isTr ? 'Favorilerim' : 'My Favorites';
  String get favoritesAdd => isTr ? 'Favorilere ekle' : 'Add to favorites';
  String get favoritesHint =>
      isTr ? 'Beğendiğin tasarımı kaydet' : 'Save a design you like';
  String get favoritesAdded =>
      isTr ? 'Favorilere eklendi' : 'Added to favorites';
  String get favoritesDuplicate => isTr
      ? 'Bu tasarım zaten favorilerinde'
      : 'This design is already a favorite';
  String favoritesFull(int max) => isTr
      ? 'Favori sınırına ulaştın ($max)'
      : 'Favorites limit reached ($max)';
  String get favoritesDeleteTitle =>
      isTr ? 'Favoriden çıkarılsın mı?' : 'Remove from favorites?';
  String get favoritesDelete => isTr ? 'Çıkar' : 'Remove';
  String get favoritesRemove =>
      isTr ? 'Favoriden çıkar' : 'Remove from favorites';
  String get favoritesRename => isTr ? 'Yeniden adlandır' : 'Rename';
  String get favoritesNameTitle =>
      isTr ? 'Favoriye ad ver' : 'Name this favorite';
  String get favoritesSave => isTr ? 'Kaydet' : 'Save';
  String get favoritesMenuTooltip => isTr ? 'Seçenekler' : 'Options';
  String get favoritesCancel => isTr ? 'Vazgeç' : 'Cancel';
  String get statsSheetTitle => isTr ? 'İSTATİSTİK' : 'STATISTICS';

  String get themePickerClose => isTr ? 'Kapat' : 'Close';
  String get railTabStone => isTr ? 'Taş' : 'Stone';
  String get railTabCut => isTr ? 'Kesim' : 'Cut';
  String get railTabCord => isTr ? 'İp' : 'Cord';
  String get railTabBackdrop => isTr ? 'Zemin' : 'Stage';
  String get railTabLight => isTr ? 'Işık' : 'Light';
  String get railTabTassel => isTr ? 'Püskül' : 'Tassel';
  String get railCloseTooltip => isTr ? 'Kapat' : 'Close';
  String get themesTitle => isTr ? 'TESBİH KOLEKSİYONU' : 'STRAND COLLECTION';
  String get beadCountLabel => isTr ? 'BONCUK SAYISI' : 'BEAD COUNT';
  String get beads33 => isTr ? '33 Boncuk' : '33 Beads';
  String get beads99 => isTr ? '99 Boncuk' : '99 Beads';
  String get tasselStyleLabel => isTr ? 'KAMÇI MALZEMESİ' : 'TASSEL MATERIAL';
  String get tasselTipLabel => isTr ? 'KAMÇI UCU' : 'TASSEL FINIAL';

  // Imame engraving sheet
  String get imameSheetTitle =>
      isTr ? 'İMAME İŞÇİLİĞİ & İSİM' : 'IMAME CRAFT & NAME';
  String get done => isTr ? 'TAMAM' : 'DONE';
  String get nameHint =>
      isTr ? 'İsim veya hat yazısı girin...' : 'Enter name or calligraphy...';
  String get metalLabel => isTr ? 'MADEN' : 'PRECIOUS METAL';
  String get imameShapeLabel => isTr ? 'İMAME ŞEKLİ' : 'IMAME PROFILE';
  String get craftLabel => isTr ? 'İŞÇİLİK' : 'RELIEF';
  String get layoutLabel => isTr ? 'YERLEŞİM' : 'LAYOUT';
  String get scriptLabel => isTr ? 'YAZI STİLİ' : 'SCRIPT';

  // Dhikr sheet & Guided Namaz Tesbihat
  String get dhikrTitle => isTr ? 'ZİKİR SEÇİMİ' : 'SELECT DHIKR';
  String get tesbihatGuideTitle =>
      isTr ? 'NAMAZ TESBİHATI REHBERİ' : 'POST-PRAYER TESBIHAT GUIDE';
  String get tesbihatGuideCardTitle =>
      isTr ? 'Namaz Tesbihatı Rehberi' : 'Guided Prayer Tesbihat';
  String get tesbihatGuideCardDesc => isTr
      ? 'Ayetel Kürsi, 33-33-33 tesbih ve kapanış duası · 7 adım'
      : 'Ayat al-Kursi, 33-33-33 beads & closing dua · 7 steps';
  String get guideShowReading => isTr ? 'Okunuş' : 'Reading';
  String get guideShowMeaning => isTr ? 'Anlam' : 'Meaning';
  String get guidePullBeads => isTr ? 'Tesbihle Çek (33)' : 'Pull 33 Beads';
  String get guidePrev => isTr ? 'Önceki' : 'Previous';
  String get guideNext => isTr ? 'Sonraki' : 'Next';
  String get guideFinish => isTr ? 'Tamamla' : 'Finish';
  String guideStepLabel(int step, int total) =>
      isTr ? 'Adım $step / $total' : 'Step $step / $total';
  String get addCustomDhikr => isTr ? 'Özel Zikir Ekle' : 'Add Custom Dhikr';
  String get customTitleHint =>
      isTr ? 'Zikir adı (ör. Ya Şafi)' : 'Dhikr title (e.g. Ya Shafi)';
  String get customArabicHint =>
      isTr ? 'Arapça metin (isteğe bağlı)' : 'Arabic script (optional)';
  String get customTargetHint => isTr ? 'Hedef (ör. 33)' : 'Target (e.g. 33)';
  String get save => isTr ? 'Kaydet' : 'Save';
  String get cancel => isTr ? 'Vazgeç' : 'Cancel';

  // Settings sheet
  String get settingsTitle => isTr ? 'AYARLAR & DENEYİM' : 'SETTINGS';
  String get languageLabel => isTr ? 'DİL / LANGUAGE' : 'LANGUAGE / DİL';
  String get tapToCountTitle =>
      isTr ? 'Dokunarak Sayım' : 'Tap to Count';
  String get tapToCountDesc => isTr
      ? 'Sürüklemenin yanında tek dokunuşla da boncuk ilerlet'
      : 'Allow single tap in addition to tactile pull';
  String get patinaTitle =>
      isTr ? 'Renk Alma (Patina)' : 'Natural Patina';
  String get patinaDesc => isTr
      ? 'Zikir arttıkça Kehribar ve taşlar derinleşip parlar'
      : 'Amber & stone deepen and polish as your lifetime count grows';
  String get soundTitle => isTr ? 'Malzeme Sesleri' : 'Material Audio';
  String get soundDesc => isTr
      ? 'Her taş türüne özel çoklu akustik tıkırtı'
      : 'Multi-take acoustic clicks tuned per stone';
  String get hapticsTitle => isTr ? 'Dokunsal Titreşim' : 'Haptic Feedback';
  String get hapticsDesc => isTr
      ? 'Boncuk, durak ve tur tamamlama titreşimleri'
      : 'Distinct tactile signatures for beads, markers, and rounds';
  String get atmosphereLabel => isTr ? 'ATMOSFER IŞIĞI' : 'STUDIO LIGHTING';
  String get backdropLabel => isTr ? 'ARKA PLAN ZEMİNİ' : 'STUDIO BACKDROP';
  String get cordColorLabel => isTr ? 'İP RENGİ' : 'CORD COLOR';
  String get cutLabel => isTr ? 'KESİM BİÇİMİ' : 'BEAD CUT';
  String get inlayLabel => isTr ? 'ÇAKMA İŞÇİLİĞİ' : 'INLAY WORK';
  String get inlayChip =>
      isTr ? 'Gümüş / Altın Çakma (Kuşak)' : 'Silver / Gold Pin Inlay';
  String get zenModeTitle => isTr ? 'Odak (Zen) Modu' : 'Zen Focus Mode';
  String get zenModeDesc => isTr
      ? 'Çekim sırasında arayüzü gizleyip yalnızca tesbihi bırak'
      : 'Gently fade controls during dhikr pulls to stay immersed';
  String get tiltLightTitle =>
      isTr ? 'Canlı Eğim Işığı' : 'Live Tilt & Parallax Light';
  String get tiltLightDesc => isTr
      ? 'Jiroskop veya imleç hareketiyle stüdyo ışığını ve püskülü oynat'
      : 'Tilt device or move pointer to sweep studio light & sway tassel';
  String get volumeKeyTitle =>
      isTr ? 'Ses Tuşuyla Sayım' : 'Volume Key Counting';
  String get volumeKeyDesc => isTr
      ? 'Ses açma/kapama tuşlarıyla bakmadan boncuk ilerlet'
      : 'Use device volume buttons or arrow down to count eyes-free';
  String get statsTitle => isTr ? 'ZİKİR & PATİNA ÖZETİ' : 'DHIKR & PATINA STATS';
  String get todayLabel => isTr ? 'Bugün' : 'Today';
  String get sevenDaysLabel => isTr ? '7 Gün' : '7 Days';
  // Statistics explorer
  String get periodDay => isTr ? 'Gün' : 'Day';
  String get periodWeek => isTr ? 'Hafta' : 'Week';
  String get periodMonth => isTr ? 'Ay' : 'Month';
  String get prevPeriodTip => isTr ? 'Önceki dönem' : 'Previous period';
  String get nextPeriodTip => isTr ? 'Sonraki dönem' : 'Next period';
  String get yesterdayLabel => isTr ? 'Dün' : 'Yesterday';
  String get thisWeekLabel => isTr ? 'Bu hafta' : 'This week';
  String get thisMonthLabel => isTr ? 'Bu ay' : 'This month';
  String get pullsUnit => isTr ? 'çekiş' : 'pulls';
  String get statsEmpty => isTr
      ? 'Bu dönemde zikir kaydı yok'
      : 'No dhikr recorded in this period';
  String get byDhikrLabel => isTr ? 'ZİKİR DAĞILIMI' : 'BY DHIKR';
  String get legacyDhikrLabel => isTr
      ? 'Önceki kayıtlar (zikir belirtilmemiş)'
      : 'Earlier records (dhikr not tracked)';
  String vsPrevious(int percent, StatsPeriod p) {
    final sign = percent > 0 ? '+' : '';
    final tail = switch (p) {
      StatsPeriod.day => isTr ? 'düne göre' : 'vs yesterday',
      StatsPeriod.week => isTr ? 'geçen haftaya göre' : 'vs last week',
      StatsPeriod.month => isTr ? 'geçen aya göre' : 'vs last month',
    };
    return '$sign$percent% $tail';
  }

  List<String> get monthNames => isTr
      ? const [
          'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz',
          'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
        ]
      : const [
          'January', 'February', 'March', 'April', 'May', 'June', 'July',
          'August', 'September', 'October', 'November', 'December',
        ];
  List<String> get monthShort => isTr
      ? const [
          'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl',
          'Eki', 'Kas', 'Ara',
        ]
      : const [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep',
          'Oct', 'Nov', 'Dec',
        ];
  // Monday first
  List<String> get weekdayShort => isTr
      ? const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz']
      : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// 1240 -> "1.240" (tr) / "1,240" (en)
  String formatNumber(int n) {
    final sep = isTr ? '.' : ',';
    final raw = n.abs().toString();
    final b = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) b.write(sep);
      b.write(raw[i]);
    }
    return n < 0 ? '-$b' : b.toString();
  }

  String get lifetimeLabel => isTr ? 'Toplam' : 'Total';
  String get patinaLevelLabel => isTr ? 'Patina' : 'Patina';
  String lifetimeStats(int count) => isTr
      ? 'Toplam Zikir: $count çekiş'
      : 'Lifetime Count: $count pulls';
  String get privacyFooter => isTr
      ? 'Tamamen çevrimdışı · Reklamsız · Hesapsız'
      : '100% offline · No ads · No accounts';
  static const String privacyPolicyUrl =
      'https://rectus21.github.io/imame/privacy-policy.html';
  String get privacyPolicyTitle =>
      isTr ? 'Gizlilik Politikası' : 'Privacy Policy';
  String get privacyPolicyDesc => isTr
      ? 'Kişisel veri toplanmaz; sayaç ve tema ayarları yalnızca cihazda saklanır.'
      : 'No personal data collected; counts and settings stay strictly on-device.';
  String get privacyPolicyBody => isTr
      ? 'TesbihEl tamamen çevrimdışı çalışır. Hesap, reklam, analitik veya konum izni kullanmaz; zikir sayıları ve tasarım tercihleri yalnızca kendi cihazınızda saklanır.\n\nYayın adresi:\n$privacyPolicyUrl'
      : 'TesbihEl runs 100% offline with zero ads, analytics, or account tracking. Dhikr counts and craft preferences remain strictly on your device.\n\nPublished URL:\n$privacyPolicyUrl';
  String get copyPrivacyUrlBtn =>
      isTr ? 'Bağlantıyı Kopyala' : 'Copy Link';
  String get privacyUrlCopiedMsg => isTr
      ? 'Gizlilik politikası bağlantısı kopyalandı.'
      : 'Privacy policy link copied.';
  String get openSourceLicensesTitle =>
      isTr ? 'Açık Kaynak Lisansları' : 'Open Source Licenses';
  String get openSourceLicensesDesc => isTr
      ? 'Üçüncü taraf paket ve yazı tipi bildirimleri'
      : 'Third-party package and font attributions';
  String get closeLabel => isTr ? 'Kapat' : 'Close';

  // Local JSON Backup
  String get backupSectionTitle =>
      isTr ? 'YEREL JSON YEDEKLEME' : 'LOCAL JSON BACKUP';
  String get backupDesc => isTr
      ? 'Tüm zikir, tema ve imame ayarlarını çevrimdışı JSON olarak yedekle veya geri yükle.'
      : 'Back up or restore all dhikr counts, themes, and engraving offline as JSON.';
  String get backupCopyBtn => isTr ? 'Yedeği Kopyala' : 'Copy Backup';
  String get backupRestoreBtn => isTr ? 'Geri Yükle' : 'Restore';
  String get backupPasteBtn => isTr ? 'Panodan Yapıştır' : 'Paste';
  String get backupApplyBtn => isTr ? 'Yedeği Uygula' : 'Apply Backup';
  String get backupHint =>
      isTr ? 'JSON yedeğini buraya yapıştırın...' : 'Paste JSON backup here...';
  String get backupCopiedMsg =>
      isTr ? 'JSON yedeği panoya kopyalandı.' : 'JSON backup copied to clipboard.';
  String get backupRestoredMsg =>
      isTr ? 'Yedek başarıyla geri yüklendi.' : 'Backup restored successfully.';
  String get backupErrorMsg => isTr
      ? 'Geçersiz JSON yedeği. Mevcut veriler korundu.'
      : 'Invalid JSON backup. Current data kept safe.';
  String get backupCopyErrorMsg => isTr
      ? 'Yedek panoya kopyalanamadı. Tekrar deneyin.'
      : 'Could not copy the backup to the clipboard. Try again.';

  // Toast micro-feedback
  String roundCompletedToast(int round, {String? nextStageTitle}) => isTr
      ? (nextStageTitle != null
          ? '$round. Tur · $nextStageTitle'
          : '$round. Tur Tamamlandı')
      : (nextStageTitle != null
          ? 'Round $round · $nextStageTitle'
          : 'Round $round Complete');
  String get counterResetToast => isTr ? 'Sayaç sıfırlandı' : 'Counter reset';
  String customTargetReachedToast(String title, int target, int cycles) => isTr
      ? (cycles > 1
          ? 'Hedef tamamlandı · $title · $cycles. tekrar'
          : 'Hedef tamamlandı · $title ($target)')
      : (cycles > 1
          ? 'Target reached · $title · cycle $cycles'
          : 'Target reached · $title ($target)');
  String get customTitleRequired =>
      isTr ? 'Zikre bir ad verin.' : 'Give the dhikr a name.';
  String customDhikrAddedToast(String title) =>
      isTr ? '$title eklendi' : '$title added';
  String tesbihatStageToast(String stageTitle) =>
      isTr ? '$stageTitle (33) hazır' : '$stageTitle (33) ready';
}
