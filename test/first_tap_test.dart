import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/screen_harness.dart';

void main() {
  group('first tap is never swallowed', () {
    screenTest('first tap right after the screen finished loading counts',
        (tester, h) async {
      await h.boot(prefs: {'imame_dhikr_id': 'salavat'});
      expect(shownCount(tester), 0);
      await tester.tapAt(const Offset(195, 400));
      await h.settle(3);
      expect(shownCount(tester), 1);
    });

    screenTest('a tap made while the app is still loading is not lost',
        (tester, h) async {
      await h.boot(
        prefs: {'imame_dhikr_id': 'salavat', 'imame_bead_count': 10},
        settleAfter: false,
      );
      // Loader is still up (prefs / shaders / textures not ready yet).
      await tester.tapAt(const Offset(195, 400));
      await h.settle();
      expect(shownCount(tester), 11);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('imame_bead_count'), 11);
      expect(prefs.getInt('imame_lifetime_count'), 1);
    });

    screenTest('first tap right after closing a sheet counts',
        (tester, h) async {
      await h.boot(prefs: {'imame_dhikr_id': 'salavat'});
      await tester.tap(find.text('Zikir'));
      await h.settle();
      // Dismiss by tapping the barrier above the sheet.
      await tester.tapAt(const Offset(195, 20));
      await h.settle();
      await tester.tapAt(const Offset(195, 400));
      await h.settle(3);
      expect(shownCount(tester), 1);
    });

    screenTest('first tap after the Atölye sheet closes counts',
        (tester, h) async {
      await h.boot(prefs: {'imame_dhikr_id': 'salavat'});
      await tester.tap(find.text('Atölye'));
      await h.settle();
      await tester.tapAt(const Offset(195, 20));
      await h.settle();
      await tester.tapAt(const Offset(195, 400));
      await h.settle(3);
      expect(shownCount(tester), 1);
    });
  });
}
