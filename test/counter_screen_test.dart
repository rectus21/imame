import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tesbih_3d/models/engraving_config.dart';
import 'package:tesbih_3d/models/favorite_design.dart';
import 'package:tesbih_3d/models/tesbih_theme.dart';

import 'support/screen_harness.dart';

Map<String, Object> mode99Prefs({List<FavoriteDesign> favorites = const []}) => {
      'imame_bead_mode': 99,
      'imame_bead_count': 50,
      'imame_round_count': 0,
      'imame_lifetime_count': 50,
      'imame_dhikr_id': 'salavat',
      if (favorites.isNotEmpty)
        'imame_favorites': FavoriteDesign.encodeList(favorites),
    };

void main() {
  group('home widget taps on launch', () {
    screenTest('are credited once to count, lifetime and history',
        (tester, h) async {
      var pending = 3;
      var inflightTxn = 0;
      var acked = 0;
      h.widgetHandler = (call) async {
        if (call.method == 'claimPendingDelta') {
          if (pending > 0) {
            inflightTxn = 1;
            return {'delta': pending, 'txn': inflightTxn};
          }
        }
        if (call.method == 'ackPendingDelta') {
          acked++;
          pending = 0;
        }
        return null;
      };
      await h.boot(prefs: mode99Prefs());
      expect(shownCount(tester), 53);
      expect(acked, 1);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('imame_bead_count'), 53);
      expect(prefs.getInt('imame_lifetime_count'), 53);
      expect(prefs.getInt('imame_widget_txn'), 1);
      expect(prefs.getString('imame_dhikr_history'), contains('"salavat":3'));
    });
  });


  group('99 mode count survives look changes', () {
    screenTest('picking a stone never touches the count', (tester, h) async {
      await h.boot(prefs: mode99Prefs());
      expect(shownCount(tester), 50);
      await tester.tap(find.text('Atölye'));
      await h.settle();
      await h.scrollTo(find.text('Saf Altın'));
      await tester.tap(find.text('Saf Altın').first);
      await h.settle();
      expect(shownCount(tester), 50);
      expect(find.text('/ 99'), findsWidgets);
    });

    screenTest('applying a 33-bead favorite keeps count 50 and mode 99',
        (tester, h) async {
      final fav = FavoriteDesign(
        id: 'a',
        name: 'Favori A',
        themeId: 'saf_altin',
        beadMode: 33,
        cut: BeadCutStyle.uzunKesim,
        beadSize: BeadSizeOption.medium,
        cordColor: CordColorOption.auto,
        inlay: false,
        imameShape: ImameShape.classic,
        metal: EngravingMetal.gold24k,
        tasselStyle: TasselStyle.goldSystem,
        tasselTip: TasselTip.drop,
        backdrop: StudioBackdrop.velvet,
        atmosphere: StudioAtmosphere.museum,
      );
      await h.boot(prefs: mode99Prefs(favorites: [fav]));
      expect(shownCount(tester), 50);
      await tester.tap(find.text('Atölye'));
      await h.settle();
      await h.scrollTo(find.text('Favori A'));
      await tester.tap(find.text('Favori A'));
      await h.settle();
      expect(shownCount(tester), 50);
      expect(find.text('/ 99'), findsWidgets);
    });
  });
}
