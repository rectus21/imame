import '../l10n/app_strings.dart';

/// Traditional 7-step post-prayer (Namaz Tesbihatı) sequence integrated
/// directly with the 33-33-33 Tesbih-i Fatıma cycle.
class TesbihatGuideStep {
  const TesbihatGuideStep({
    required this.id,
    required this.order,
    required this.titleTr,
    required this.titleEn,
    required this.arabic,
    required this.transliterationTr,
    required this.transliterationEn,
    required this.meaningTr,
    required this.meaningEn,
    this.targetCount,
    this.tesbihatStageIndex,
  });

  final String id;
  final int order;
  final String titleTr;
  final String titleEn;
  final String arabic;
  final String transliterationTr;
  final String transliterationEn;
  final String meaningTr;
  final String meaningEn;
  final int? targetCount;
  final int? tesbihatStageIndex;

  String title(AppLanguage lang) => lang == AppLanguage.tr ? titleTr : titleEn;

  String transliteration(AppLanguage lang) =>
      lang == AppLanguage.tr ? transliterationTr : transliterationEn;

  String meaning(AppLanguage lang) =>
      lang == AppLanguage.tr ? meaningTr : meaningEn;

  static const List<TesbihatGuideStep> all = [
    TesbihatGuideStep(
      id: 'selam',
      order: 1,
      titleTr: 'Selam Sonrası Dua',
      titleEn: 'Opening After Salam',
      arabic:
          'اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
      transliterationTr:
          'Allâhümme entesselâmü ve minkesselâm, tebârekte yâ zel-celâli vel-ikrâm.',
      transliterationEn:
          'Allahumma Antas-Salamu wa minkas-salamu, tabarakta ya Dhal-Jalali wal-Ikram.',
      meaningTr:
          'Allah’ım, sen selâmsın; esenlik ve kurtuluş sendendir. Ey celâl ve ikram sahibi, sen ne yücesin.',
      meaningEn:
          'O Allah, You are Peace and from You comes peace; blessed are You, O Possessor of Majesty and Honor.',
    ),
    TesbihatGuideStep(
      id: 'salavat',
      order: 2,
      titleTr: 'Salavât & Tesbih Girişi',
      titleEn: 'Salawat & Prelude',
      arabic:
          'عَلَى رَسُولِنَا صَلَوَاتٌ · سُبْحَانَ اللَّهِ وَالْحَمْدُ لِلَّهِ وَلَا إِلَهَ إِلَّا اللَّهُ وَاللَّهُ أَكْبَرُ',
      transliterationTr:
          'Alâ Resûlinâ salavât. Sübhânallâhi vel-hamdü lillâhi ve lâ ilâhe illallâhu vallâhü ekber.',
      transliterationEn:
          'Ala Rasulina salawat. SubhanAllahi wal-hamdu lillahi wa la ilaha illAllahu wallahu akbar.',
      meaningTr:
          'Peygamberimize salât ve selâm olsun. Allah tüm noksanlıklardan münezzehtir, hamd O’nadır; O’ndan başka ilah yoktur ve Allah en büyüktür.',
      meaningEn:
          'Blessings upon our Messenger. Glory be to Allah, all praise belongs to Allah, there is no god but Allah, and Allah is the Greatest.',
    ),
    TesbihatGuideStep(
      id: 'ayetel_kursi',
      order: 3,
      titleTr: 'Âyetel Kürsî',
      titleEn: 'Ayat al-Kursi',
      arabic:
          'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَّهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَن ذَا الَّذِي يَشْفَعُ عِندَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِّنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ',
      transliterationTr:
          'Allâhü lâ ilâhe illâ hüvel-hayyül-kayyûm. Lâ te’huzühû sinetün ve lâ nevm. Lehû mâ fis-semâvâti ve mâ fil-ard. Men zellezî yeşfeu indehû illâ bi-iznih. Ya’lemü mâ beyne eydîhim ve mâ halfehüm ve lâ yuhîtûne bi-şey’in min ilmihî illâ bimâ şâ’. Vesia kürsiyyühüs-semâvâti vel-ard. Ve lâ yeûdühû hıfzuhümâ ve hüvel-aliyyül-azîm.',
      transliterationEn:
          'Allahu la ilaha illa Huwal-Hayyul-Qayyum. La ta’khudhuhu sinatun wa la nawm. Lahu ma fis-samawati wa ma fil-ard. Man dhal-ladhi yashfa’u ‘indahu illa bi-idhnih. Ya’lamu ma bayna aydihim wa ma khalfahum wa la yuhituna bi-shay’in min ‘ilmihi illa bima sha’. Wasi’a kursiyyuhus-samawati wal-ard, wa la ya’uduhu hifzuhuma wa Huwal-‘Aliyyul-‘Azim.',
      meaningTr:
          'Allah’tan başka ilah yoktur; O daima diri ve her şeyin koruyucusudur. O’nu ne uyuklama tutar ne uyku. Göklerde ve yerde ne varsa O’nundur. İzni olmadan katında kim şefaat edebilir? Onların önlerindekini ve arkalarındakini bilir; dilediğinden başka ilminden hiçbir şey kavrayamazlar. Kürsüsü gökleri ve yeri kaplamıştır; ikisini gözetmek O’na ağır gelmez. O pek yücedir, çok büyüktür.',
      meaningEn:
          'Allah — there is no deity except Him, the Ever-Living, the Sustainer of existence. Neither drowsiness overtakes Him nor sleep. To Him belongs whatever is in the heavens and earth. Who is it that can intercede with Him except by His permission? His Kursi extends over the heavens and earth, and their preservation tires Him not. He is the Most High, the Most Great.',
    ),
    TesbihatGuideStep(
      id: 'subhanallah_33',
      order: 4,
      titleTr: '33 × Sübhanallah',
      titleEn: '33 × SubhanAllah',
      arabic: 'سُبْحَانَ اللَّهِ',
      transliterationTr: 'Sübhânallâh (33 defa)',
      transliterationEn: 'SubhanAllah (33 times)',
      meaningTr: 'Allah her türlü eksiklikten uzaktır ve yücedir.',
      meaningEn: 'Glory be to Allah, free from all imperfections.',
      targetCount: 33,
      tesbihatStageIndex: 0,
    ),
    TesbihatGuideStep(
      id: 'elhamdulillah_33',
      order: 5,
      titleTr: '33 × Elhamdülillah',
      titleEn: '33 × Alhamdulillah',
      arabic: 'الْحَمْدُ لِلَّهِ',
      transliterationTr: 'Elhamdülillâh (33 defa)',
      transliterationEn: 'Alhamdulillah (33 times)',
      meaningTr: 'Bütün övgü ve şükür yalnızca Allah’adır.',
      meaningEn: 'All praise and gratitude belong to Allah alone.',
      targetCount: 33,
      tesbihatStageIndex: 1,
    ),
    TesbihatGuideStep(
      id: 'allahuekber_33',
      order: 6,
      titleTr: '33 × Allahu Ekber',
      titleEn: '33 × Allahu Akbar',
      arabic: 'اللَّهُ أَكْبَرُ',
      transliterationTr: 'Allâhü ekber (33 defa)',
      transliterationEn: 'Allahu Akbar (33 times)',
      meaningTr: 'Allah en büyüktür, yücelikte eşi yoktur.',
      meaningEn: 'Allah is the Greatest.',
      targetCount: 33,
      tesbihatStageIndex: 2,
    ),
    TesbihatGuideStep(
      id: 'kapanis_dua',
      order: 7,
      titleTr: 'Tesbih Kapanışı & Dua',
      titleEn: 'Closing Remembrance',
      arabic:
          'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
      transliterationTr:
          'Lâ ilâhe illallâhü vahdehû lâ şerîke leh, lehül-mülkü ve lehül-hamdü ve hüve alâ külli şey’in kadîr.',
      transliterationEn:
          'La ilaha illAllahu wahdahu la sharika lah, lahul-mulku wa lahul-hamdu wa Huwa ‘ala kulli shay’in Qadir.',
      meaningTr:
          'Allah’tan başka ilah yoktur; O birdir, ortağı yoktur. Mülk O’nundur, hamd O’nadır ve O’nun gücü her şeye yeter.',
      meaningEn:
          'There is no god but Allah alone with no partner. To Him belongs dominion and praise, and He has power over all things.',
    ),
  ];
}
