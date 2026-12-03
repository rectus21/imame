import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tesbih_3d/l10n/app_strings.dart';
import 'package:tesbih_3d/models/tesbih_theme.dart';
import 'package:tesbih_3d/widgets/dhikr_picker_sheet.dart';

import 'support/screen_harness.dart';

DhikrItem custom(int target) => DhikrItem(
      id: 'custom_1',
      arabic: '',
      titleTr: 'Yâ Latîf',
      titleEn: 'Ya Latif',
      meaningTr: 'Hedef: $target',
      meaningEn: 'Target: $target',
      targetPerRound: target,
      isCustom: true,
    );

void main() {
  group('DhikrItem target cycle', () {
    final d = custom(7);
    test('progress cycles through the target', () {
      expect(d.cycleProgress(0), 0);
      expect(d.cycleProgress(6), 6);
      expect(d.cycleProgress(7), 0);
      expect(d.cycleProgress(10), 3);
      expect(d.cyclesDone(7), 1);
      expect(d.cyclesDone(20), 2);
    });
    test('completes exactly on multiples of the target (not at zero)', () {
      expect(d.completesAt(0), isFalse);
      expect(d.completesAt(6), isFalse);
      expect(d.completesAt(7), isTrue);
      expect(d.completesAt(14), isTrue);
      expect(d.completesAt(15), isFalse);
    });
  });

  group('custom dhikr target on the counter screen', () {
    Map<String, Object> prefs(int target, {int count = 0}) => {
          'imame_dhikr_id': 'custom_1',
          'imame_custom_dhikrs': json.encode([custom(target).toJson()]),
          'imame_bead_count': count,
          'imame_lifetime_count': count,
        };

    screenTest('shows the target on the ring instead of /33',
        (tester, h) async {
      await h.boot(prefs: prefs(7));
      expect(find.text('/ 7'), findsOneWidget);
      expect(find.text('/ 33'), findsNothing);
    });

    screenTest('reaching the target gives completion feedback and rolls over',
        (tester, h) async {
      await h.boot(prefs: prefs(3));
      await h.tapCanvas();
      await h.tapCanvas();
      expect(find.textContaining('Hedef tamamlandı'), findsNothing);
      await h.tapCanvas();
      expect(find.textContaining('Hedef tamamlandı'), findsOneWidget);
      // Back to 0 of a fresh cycle, one cycle done; counting continues.
      expect(shownCount(tester), 0);
      await h.tapCanvas();
      expect(shownCount(tester), 1);
    });

    screenTest('a built-in dhikr is unaffected', (tester, h) async {
      await h.boot(prefs: {'imame_dhikr_id': 'salavat'});
      expect(find.text('/ 33'), findsOneWidget);
      await h.tapCanvas();
      expect(find.textContaining('Hedef tamamlandı'), findsNothing);
    });
  });

  group('custom dhikr form', () {
    Future<void> pumpPicker(WidgetTester tester, List<DhikrItem> added) async {
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: DhikrPickerSheet(
            strings: const AppStrings(AppLanguage.tr),
            theme: TesbihTheme.byId('oltu'),
            currentDhikr: DhikrItem.defaults.first,
            customDhikrs: const [],
            onSelect: (_) {},
            onAddCustom: added.add,
            onDeleteCustom: (_) {},
          ),
        ),
      ));
      await tester.tap(find.text(const AppStrings(AppLanguage.tr).addCustomDhikr));
      await tester.pump();
    }

    testWidgets('empty title disables save and explains why', (tester) async {
      final added = <DhikrItem>[];
      await pumpPicker(tester, added);
      final save = find.widgetWithText(
          FilledButton, const AppStrings(AppLanguage.tr).save);
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      expect(find.text(const AppStrings(AppLanguage.tr).customTitleRequired),
          findsOneWidget);

      await tester.enterText(find.byType(TextField).first, '   ');
      await tester.pump();
      expect(tester.widget<FilledButton>(save).onPressed, isNull);

      await tester.enterText(find.byType(TextField).first, 'Ya Latif');
      await tester.pump();
      expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
      expect(find.text(const AppStrings(AppLanguage.tr).customTitleRequired),
          findsNothing);
      await tester.tap(save);
      await tester.pump();
      expect(added.single.titleTr, 'Ya Latif');
    });
  });
}
