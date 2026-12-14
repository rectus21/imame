import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tesbih_3d/l10n/app_strings.dart';
import 'package:tesbih_3d/models/tesbih_theme.dart';
import 'package:tesbih_3d/services/tesbih_physics.dart';
import 'package:tesbih_3d/widgets/counter_actions.dart';
import 'package:tesbih_3d/widgets/fit_title.dart';
import 'package:tesbih_3d/widgets/quick_bar.dart';
import 'package:tesbih_3d/widgets/rolling_counter.dart';
import 'package:tesbih_3d/widgets/stats_sheet.dart';
import 'package:tesbih_3d/widgets/studio_rail.dart';

const _tr = AppStrings(AppLanguage.tr);
const _accent = Color(0xFFE4D3B3);

void main() {
  titleTests();
  group('Quick bar', () {
    testWidgets('shows four entries and routes each tap to its callback',
        (tester) async {
      final taps = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ImameQuickBar(
                strings: _tr,
                accentColor: _accent,
                onZikir: () => taps.add('zikir'),
                onStudio: () => taps.add('studio'),
                onStats: () => taps.add('stats'),
                onSettings: () => taps.add('settings'),
              ),
            ),
          ),
        ),
      );

      for (final label in ['Zikir', 'Atölye', 'İstatistik', 'Ayarlar']) {
        expect(find.text(label), findsOneWidget);
      }
      await tester.tap(find.text('Zikir'));
      await tester.tap(find.text('Atölye'));
      await tester.tap(find.text('İstatistik'));
      await tester.tap(find.text('Ayarlar'));
      expect(taps, ['zikir', 'studio', 'stats', 'settings']);
    });

    testWidgets('taps on the bar never leak to the counting canvas',
        (tester) async {
      var canvasTaps = 0;
      var settingsTaps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => canvasTaps++,
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: ImameQuickBar(
                      strings: _tr,
                      accentColor: _accent,
                      onZikir: () {},
                      onStudio: () {},
                      onStats: () {},
                      onSettings: () => settingsTaps++,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Ayarlar'));
      // Gap between the items (bar padding) must be absorbed as well.
      final barRect = tester.getRect(find.byType(ImameQuickBar));
      await tester.tapAt(Offset(barRect.left + 2, barRect.center.dy));
      expect(settingsTaps, 1);
      expect(canvasTaps, 0);

      await tester.tapAt(const Offset(200, 100));
      expect(canvasTaps, 1);
    });
  });

  {
    group('Counter actions', () {
      Widget host({
        bool canUndo = true,
        bool armed = false,
        VoidCallback? onUndo,
        VoidCallback? onReset,
      }) {
        return MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: ImameCounterActions(
                strings: _tr,
                accentColor: _accent,
                canUndo: canUndo,
                canReset: canUndo,
                resetArmed: armed,
                total: 113,
                onUndo: onUndo ?? () {},
                onReset: onReset ?? () {},
              ),
            ),
          ),
        );
      }

      testWidgets('are icons only, with TR labels as tooltips',
          (tester) async {
        await tester.pumpWidget(host());
        expect(find.text('Geri Al'), findsNothing);
        expect(find.text('Sıfırla'), findsNothing);
        expect(find.byIcon(Icons.undo_rounded), findsOneWidget);
        expect(find.byIcon(Icons.restart_alt_rounded), findsOneWidget);
        expect(find.byTooltip('Geri Al'), findsOneWidget);
        expect(find.byTooltip('Sıfırla'), findsOneWidget);
      });

      testWidgets('Geri Al fires once per tap and is inert when disabled',
          (tester) async {
        var undo = 0;
        await tester.pumpWidget(host(onUndo: () => undo++));
        await tester.tap(find.byIcon(Icons.undo_rounded));
        expect(undo, 1);

        await tester.pumpWidget(host(canUndo: false, onUndo: () => undo++));
        await tester.tap(find.byIcon(Icons.undo_rounded), warnIfMissed: false);
        expect(undo, 1);
      });

      testWidgets('Sıfırla shows the balloon only when armed',
          (tester) async {
        var resets = 0;
        await tester.pumpWidget(host(onReset: () => resets++));
        double balloonOpacity() => tester
            .widget<AnimatedOpacity>(find
                .ancestor(
                    of: find.textContaining('sıfırlanacak'),
                    matching: find.byType(AnimatedOpacity))
                .first)
            .opacity;
        expect(balloonOpacity(), 0);
        await tester.tap(find.byIcon(Icons.restart_alt_rounded));
        expect(resets, 1);

        await tester.pumpWidget(host(armed: true, onReset: () => resets++));
        await tester.pumpAndSettle();
        expect(balloonOpacity(), 1);
        expect(find.byTooltip('Emin misin?'), findsOneWidget);
        expect(
            find.text('Tekrar dokun: 113 sayım sıfırlanacak'), findsOneWidget);
        // Balloon opens on the requested side of the icon.
        final icon = tester.getRect(find.byIcon(Icons.restart_alt_rounded));
        final bubble =
            tester.getRect(find.textContaining('sıfırlanacak'));
        expect(bubble.left, greaterThan(icon.right));
        // Column order: Sıfırla above Geri Al.
        expect(icon.top,
            lessThan(tester.getRect(find.byIcon(Icons.undo_rounded)).top));
        expect(
          const AppStrings(AppLanguage.en).resetArmedHint(7),
          'Tap again: 7 counts will be reset',
        );
      });
    });
  }

  group('TesbihPhysics.undoOne', () {
    test('steps back one bead, rolls back rounds and is null at zero', () {
      final p = TesbihPhysics(beadMode: 33, initialCount: 2, initialRound: 1)
        ..stepForward();
      expect(p.count, 3);
      final ev = p.undoOne();
      expect(ev?.type, TesbihEventType.undone);
      expect(p.count, 2);

      final r = TesbihPhysics(beadMode: 33, initialCount: 0, initialRound: 1);
      expect(r.undoOne(), isNotNull);
      expect(r.round, 0);
      expect(r.count, 32);

      final z = TesbihPhysics(beadMode: 33);
      expect(z.undoOne(), isNull);
    });
  });

  group('Studio sheet layout and stats sheet', () {
    Widget studio(
        {VoidCallback? onGold, VoidCallback? onImame, VoidCallback? onInspect}) {
      return MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: StudioRail(
              layout: StudioRailLayout.sheet,
              width: 375,
              strings: _tr,
              currentTheme: TesbihTheme.all.first,
              beadMode: 33,
              tasselStyle: TasselStyle.silverKazaz,
              tasselTip: TasselTip.drop,
              atmosphere: StudioAtmosphere.museum,
              backdrop: StudioBackdrop.velvet,
              cordColor: CordColorOption.auto,
              cutStyle: BeadCutStyle.auto,
              inlayEnabled: false,
              onSelectTheme: (_) {},
              onSelectBeadMode: (_) {},
              onSelectTassel: (_, _) {},
              onSelectCraftVisuals: (_, _, _, _, _) {},
              onSelectAltinSaltanat: onGold,
              onOpenImame: onImame,
              onInspectClosely: onInspect,
              onTabChanged: (_) {},
              onClose: () {},
            ),
          ),
        ),
      );
    }

    testWidgets('375 px wide: favorites, 6 tabs and cards lay out cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      var imame = 0;
      var inspect = 0;
      await tester.pumpWidget(studio(
          onImame: () => imame++,
          onInspect: () => inspect++));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Favorilerim'), findsOneWidget);
      expect(find.text('Özel Koleksiyonlar'), findsNothing);
      expect(find.text('Favorilere ekle'), findsOneWidget);
      for (final t in ['Taş', 'Kesim', 'İp', 'Zemin', 'Işık', 'Püskül']) {
        expect(find.text(t), findsOneWidget);
      }
      // The add card sits fully inside the 375 px viewport.
      final card = tester.getRect(find.text('Favorilere ekle'));
      expect(card.left, greaterThanOrEqualTo(0));
      expect(card.right, lessThanOrEqualTo(375));

      await tester.tap(find.text('İmame'));
      expect(imame, 1);
      await tester.tap(find.text('Yakından incele'));
      expect(inspect, 1);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Kesim'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('StatsSheet shows today / 7 days / total / patina',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatsSheet(
              strings: _tr,
              theme: TesbihTheme.all.first,
              dailyCounts: const {},
              lifetimeCount: 250,
              patinaEnabled: true,
            ),
          ),
        ),
      );
      expect(find.text('Bugün'), findsOneWidget);
      expect(find.text('7 Gün'), findsOneWidget);
      expect(find.text('250'), findsOneWidget);
      expect(find.text('%50'), findsOneWidget);
    });
  });

  group('Micro-polish (tabular figures & tap-down scale)', () {
    testWidgets('RollingCounter enforces FontFeature.tabularFigures',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RollingCounter(
              value: 18,
              style: TextStyle(fontSize: 32),
            ),
          ),
        ),
      );
      final text = tester.widget<Text>(find.text('18'));
      expect(
        text.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    });

    testWidgets('ImameQuickBar scales down on tapDown and settles on release',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: ImameQuickBar(
                strings: _tr,
                accentColor: _accent,
                onZikir: () {},
                onStudio: () {},
                onStats: () {},
                onSettings: () {},
              ),
            ),
          ),
        ),
      );

      final itemScaleFinder = find
          .ancestor(
            of: find.text(_tr.quickStudio),
            matching: find.byType(AnimatedScale),
          )
          .first;
      expect(tester.widget<AnimatedScale>(itemScaleFinder).scale, 1.0);

      final gesture = await tester.press(find.text(_tr.quickStudio));
      await tester.pump();
      expect(
        tester.widget<AnimatedScale>(itemScaleFinder).scale,
        lessThan(1.0),
      );

      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedScale>(itemScaleFinder).scale, 1.0);
    });
  });
}

class _TitleHost extends StatelessWidget {
  const _TitleHost(this.text, {this.width = 150});
  final String text;
  final double width;
  @override
  Widget build(BuildContext context) => MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: FitTitle(text: text, color: Colors.white),
            ),
          ),
        ),
      );
}

void titleTests() {
  group('FitTitle', () {
    Text title(WidgetTester t) => t.widget<Text>(find.byType(Text));

    testWidgets('short title stays on one line', (tester) async {
      await tester.pumpWidget(const _TitleHost('SÜBHANALLAH', width: 200));
      expect(title(tester).maxLines, 1);
      expect(title(tester).style!.fontSize, 12.0);
    });

    testWidgets('38 char title wraps to two lines at full size',
        (tester) async {
      await tester.pumpWidget(
          const _TitleHost('ALLAHÜMME SALLİ ALA SEYYİDİNA MUHAMMED', width: 300));
      expect(title(tester).maxLines, 2);
      expect(title(tester).style!.fontSize, 12.0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('very long title keeps two lines and ellipsizes',
        (tester) async {
      await tester.pumpWidget(const _TitleHost(
          'ALLAHÜMME SALLİ ALA SEYYİDİNA MUHAMMEDİN VE ALA ALİ SEYYİDİNA MUHAMMED ADEDE İLMİKE', width: 300));
      expect(title(tester).maxLines, 2);
      expect(title(tester).style!.fontSize, closeTo(10.8, 0.01));
      expect(title(tester).overflow, TextOverflow.ellipsis);
    });
  });
}
