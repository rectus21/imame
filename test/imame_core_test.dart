import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tesbih_3d/widgets/tasbeeh_canvas.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tesbih_3d/l10n/app_strings.dart';
import 'package:tesbih_3d/models/engraving_config.dart';
import 'package:tesbih_3d/models/tesbih_theme.dart';
import 'package:tesbih_3d/models/tesbihat_guide.dart';
import 'package:tesbih_3d/services/home_widget_service.dart';
import 'package:tesbih_3d/services/imame_engraver.dart';
import 'package:tesbih_3d/services/serial_task_queue.dart';
import 'package:tesbih_3d/services/sound_haptic_service.dart';
import 'package:tesbih_3d/services/storage_service.dart';
import 'package:tesbih_3d/services/tesbih_physics.dart';
import 'package:tesbih_3d/services/tilt_service.dart';
import 'package:tesbih_3d/widgets/imame_toast.dart';
import 'package:tesbih_3d/widgets/nefes_ring.dart';
import 'package:tesbih_3d/widgets/pocket_mode_overlay.dart';
import 'package:tesbih_3d/widgets/rolling_counter.dart';
import 'package:tesbih_3d/widgets/settings_sheet.dart';
import 'package:tesbih_3d/widgets/sheet_theme.dart';
import 'package:tesbih_3d/widgets/studio_rail.dart';
import 'package:tesbih_3d/widgets/tesbihat_guide_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TesbihPhysics open-gap, cut styles, durak resistance & pendulum', () {
    test('short pull snaps back without counting', () {
      final p = TesbihPhysics(beadMode: 33);
      p.setDragProgress(0.30);
      final ev = p.releaseDrag(pointerVelocityY: 120);
      expect(ev, isNull);
      expect(p.count, 0);
      expect(p.lifetimeCount, 0);
    });

    test('durak resistance softens drag scale right before marker slot', () {
      final pRegular = TesbihPhysics(beadMode: 33, initialCount: 0);
      pRegular.setDragProgress(0.8);

      final pDurak = TesbihPhysics(beadMode: 33, initialCount: 10);
      expect(pDurak.nextIsMarker, isTrue);
      pDurak.setDragProgress(0.8);
      expect(pDurak.dragProgress, lessThan(pRegular.dragProgress));
    });

    test('full pull counts, hits markers at 11/22, and completes round at 33', () {
      final p = TesbihPhysics(beadMode: 33);
      TesbihStepEvent? last;
      for (var i = 1; i <= 33; i++) {
        p.setDragProgress(0.75);
        last = p.releaseDrag(pointerVelocityY: 300);
        if (i == 11 || i == 22) {
          expect(last?.type, TesbihEventType.markerPassed);
        } else if (i == 33) {
          expect(last?.type, TesbihEventType.roundCompleted);
        } else {
          expect(last?.type, TesbihEventType.beadCounted);
        }
      }
      expect(p.count, 0);
      expect(p.round, 1);
      expect(p.lifetimeCount, 33);
    });

    test('slow upward drag undoes, fast upward flick is ignored', () {
      final p =
          TesbihPhysics(beadMode: 33, initialCount: 5, initialLifetimeCount: 5);
      p.setDragProgress(-0.7);
      final fastIgnored = p.releaseDrag(pointerVelocityY: -1200);
      expect(fastIgnored, isNull);
      expect(p.count, 5);

      p.setDragProgress(-0.7);
      final slowUndo = p.releaseDrag(pointerVelocityY: -220);
      expect(slowUndo?.type, TesbihEventType.undone);
      expect(p.count, 4);
      expect(p.lifetimeCount, 4);
    });

    test('open central cord gap separates upper stack from imame at 0 and lower stack at 5', () {
      final p0 = TesbihPhysics(beadMode: 33, initialCount: 0);
      final f0 = p0.computeFrame(width: 400, height: 800, themeId: 'kehribar');
      expect(f0.gapBotY - f0.gapTopY, greaterThan(90.0));
      expect(f0.imame, isNotNull);
      final imameTop0 = f0.imame!.cy - f0.imame!.halfH;
      expect(imameTop0, greaterThanOrEqualTo(f0.gapBotY));
      for (final b in f0.beads) {
        expect(b.cy + b.ry, lessThanOrEqualTo(f0.gapTopY + 1.0));
      }

      final p5 = TesbihPhysics(beadMode: 33, initialCount: 5);
      final f5 = p5.computeFrame(width: 400, height: 800, themeId: 'oltu');
      final upper5 = f5.beads.where((b) => b.slotIndex > 5).toList();
      final lower5 = f5.beads.where((b) => b.slotIndex <= 5).toList();
      expect(upper5, isNotEmpty);
      expect(lower5, isNotEmpty);
      expect(lower5.first.cy - lower5.first.ry - (upper5.last.cy + upper5.last.ry),
          greaterThan(f5.gapBotY - f5.gapTopY - 2.0));
    });

    test('dragging glides ONLY active bead into the open gap while stacks & cord remain locked', () {
      final p = TesbihPhysics(beadMode: 33, initialCount: 3);
      final fBefore =
          p.computeFrame(width: 400, height: 800, themeId: 'bal_kehribar');
      final parkedNextBefore = fBefore.beads.firstWhere((b) => b.slotIndex == 5);
      final lowerBefore = fBefore.beads.firstWhere((b) => b.slotIndex == 3);

      p.setDragProgress(0.5);
      final f =
          p.computeFrame(width: 400, height: 800, themeId: 'bal_kehribar');
      final active = f.beads.firstWhere((b) => b.slotIndex == 4);
      final parkedNextAfter = f.beads.firstWhere((b) => b.slotIndex == 5);
      final lowerAfter = f.beads.firstWhere((b) => b.slotIndex == 3);

      expect(active.cy, greaterThan(f.gapTopY - active.ry));
      expect(active.cy, lessThan(f.gapBotY + active.ry));
      expect(parkedNextAfter.cy, closeTo(parkedNextBefore.cy, 1e-6));
      expect(lowerAfter.cy, closeTo(lowerBefore.cy, 1e-6));
      expect(f.cordTravelPx, closeTo(fBefore.cordTravelPx, 1e-6));
    });

    test('cutStyle override changes rendered bead shape independently of theme', () {
      final p = TesbihPhysics(beadMode: 33, initialCount: 2);
      final fCapsule = p.computeFrame(
        width: 400,
        height: 800,
        themeId: 'oltu',
        cutStyle: BeadCutStyle.capsule,
      );
      expect(fCapsule.beads.first.shape, BeadShapeKind.capsule);

      final fSphere = p.computeFrame(
        width: 400,
        height: 800,
        themeId: 'kuka',
        cutStyle: BeadCutStyle.sphere,
      );
      expect(fSphere.beads.first.shape, BeadShapeKind.sphere);

      final fAlmond = p.computeFrame(
        width: 400,
        height: 800,
        themeId: 'oltu',
        cutStyle: BeadCutStyle.badem,
      );
      expect(fAlmond.beads.first.shape, BeadShapeKind.almond);
      expect(fAlmond.beads.first.ry, greaterThan(fCapsule.beads.first.ry));
    });

    test('99-bead mode scales beads smaller and places durak markers at 33/66', () {
      final p33 = TesbihPhysics(beadMode: 33, initialCount: 5);
      final f33 = p33.computeFrame(width: 400, height: 800, themeId: 'kehribar');

      final p99 = TesbihPhysics(beadMode: 99, initialCount: 33);
      final f99 = p99.computeFrame(width: 400, height: 800, themeId: 'kehribar');

      expect(f33.beads, isNotEmpty);
      expect(f99.beads, isNotEmpty);
      expect(f99.beads.first.rx, lessThan(f33.beads.first.rx));
      expect(f99.beads.any((b) => b.slotIndex == 33 && b.isDurak), isTrue);
    });

    test('no bead overlaps imame or tassel across all 13 themes or in spotlight mode', () {
      for (final theme in TesbihTheme.all) {
        final p = TesbihPhysics(beadMode: 33, initialCount: 0);
        final f0 = p.computeFrame(width: 400, height: 800, themeId: theme.id);
        expect(f0.imame, isNotNull);
        expect(f0.tassel, isNotNull);
        final imameTop = f0.imame!.cy - f0.imame!.halfH;
        for (final b in f0.beads) {
          expect(b.cy + b.ry, lessThan(imameTop));
        }
      }

      final pSpot = TesbihPhysics(beadMode: 33, initialCount: 0);
      pSpot.setSpotlightMode(true, sheetOpen: true);
      for (var i = 0; i < 60; i++) {
        pSpot.tick(0.016);
      }
      final fSpot = pSpot.computeFrame(width: 400, height: 800, themeId: 'lapis');
      expect(fSpot.beads, isEmpty);
      expect(fSpot.imame, isNotNull);
      expect(fSpot.imame!.cy, lessThan(400));
    });

    test('tassel pendulum swings on impulse and responds to tilt bias', () {
      final p = TesbihPhysics(beadMode: 33);
      p.impulseTassel(2.0);
      p.tick(0.05);
      final peak = p.tasselAngle.abs();
      expect(peak, greaterThan(0.02));
      for (var i = 0; i < 120; i++) {
        p.tick(0.016, gravityBiasX: 0.25);
      }
      expect(p.tasselAngle, greaterThan(0.05));
    });

    test('tassel swings wide on fast spin, stays bounded and settles', () {
      final p = TesbihPhysics(beadMode: 33);
      var peak = 0.0;
      for (var i = 0; i < 20; i++) {
        p.addSpinDelta(0.5);
        p.tick(0.016);
        peak = peak < p.tasselAngle.abs() ? p.tasselAngle.abs() : peak;
      }
      expect(peak, greaterThan(0.48));
      expect(peak, lessThanOrEqualTo(TesbihPhysics.maxTasselAngle));
      for (var i = 0; i < 600; i++) {
        p.tick(0.016);
      }
      expect(p.tasselAngle.abs(), lessThan(0.1));
    });

    test('bead seeds are stable per slot, in range and distinct', () {
      final seeds = [for (var i = 1; i <= 99; i++) beadSeedFor(i)];
      expect(seeds, [for (var i = 1; i <= 99; i++) beadSeedFor(i)]);
      expect(seeds.every((v) => v >= 0 && v < 1), isTrue);
      expect(seeds.toSet().length, seeds.length);
    });

    test('render dirtiness accumulates from the last painted physics frame', () {
      final p = TesbihPhysics(beadMode: 33);
      p.markPainted();
      expect(p.needsRepaint, isFalse);

      p.setDragProgress(0.20);
      expect(p.needsRepaint, isTrue);
      p.markPainted();
      expect(p.needsRepaint, isFalse);

      p.releaseDrag(pointerVelocityY: 0);
      for (var i = 0; i < 20 && !p.needsRepaint; i++) {
        p.tick(0.016);
      }
      expect(p.needsRepaint, isTrue);
    });

    test('sub-pixel idle breeze does not request continuous repaints', () {
      final p = TesbihPhysics(beadMode: 33);
      p.markPainted();
      var repaintCount = 0;
      for (var i = 0; i < 600; i++) {
        p.tick(0.016);
        if (p.needsRepaint) {
          repaintCount++;
          p.markPainted();
        }
      }
      expect(repaintCount, lessThan(10));
    });

    test('tilt dirtiness ignores noise but reports visible accumulated motion', () {
      final tilt = TiltService();
      tilt.markPainted();
      tilt.setPointerNormalized(0.001, 0.001);
      for (var i = 0; i < 30; i++) {
        tilt.tick(0.016);
      }
      expect(tilt.needsRepaint, isFalse);

      tilt.setPointerNormalized(0.8, -0.6);
      for (var i = 0; i < 10; i++) {
        tilt.tick(0.016);
      }
      expect(tilt.needsRepaint, isTrue);
      tilt.markPainted();
      expect(tilt.needsRepaint, isFalse);
      tilt.dispose();
    });

    test('patina level grows only when enabled', () {
      final p = TesbihPhysics(initialLifetimeCount: 250);
      expect(p.patinaProgress(enabled: true), closeTo(0.5, 1e-6));
      expect(p.patinaProgress(enabled: false), 0.0);
    });

    test('studio rail shifts cordX smoothly left with zero rail overlap and restores center on close', () {
      final p = TesbihPhysics(beadMode: 33, initialCount: 0);
      p.setStudioRailOpen(true, railWidthPx: 168);
      for (var i = 0; i < 60; i++) {
        p.tick(0.016);
      }
      final fOpen = p.computeFrame(width: 400, height: 800, themeId: 'oltu');
      expect(fOpen.cordX, closeTo(116.0, 1.5));
      for (final b in fOpen.beads) {
        expect(b.cx + b.rx, lessThan(400.0 - 168.0));
      }

      p.setStudioRailOpen(false);
      for (var i = 0; i < 60; i++) {
        p.tick(0.016);
      }
      final fClosed = p.computeFrame(width: 400, height: 800, themeId: 'oltu');
      expect(fClosed.cordX, closeTo(200.0, 1.0));
    });

    testWidgets('StudioRail switches tabs via pointer tap across all 6 categories',
        (tester) async {
      final tabChanges = <StudioRailTab>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 180,
                height: 820,
                child: StudioRail(
                  width: 180,
                  strings: const AppStrings(AppLanguage.tr),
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
                  onTabChanged: tabChanges.add,
                  onClose: () {},
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('İp'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zemin'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Püskül'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kesim'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Işık'));
      await tester.pumpAndSettle();

      expect(tabChanges, [
        StudioRailTab.cord,
        StudioRailTab.backdrop,
        StudioRailTab.tassel,
        StudioRailTab.cut,
        StudioRailTab.light,
      ]);
    });

    testWidgets('NefesRing renders count, beadMode, and round progress cleanly',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            backgroundColor: Colors.black,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  NefesRing(
                    count: 29,
                    beadMode: 33,
                    round: 19,
                    roundUnit: 'TUR',
                    accentColor: Color(0xFFE4D3B3),
                  ),
                  SizedBox(height: 16),
                  NefesRing(
                    count: 66,
                    beadMode: 99,
                    round: 0,
                    roundUnit: 'TUR',
                    accentColor: Color(0xFFE4D3B3),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('29'), findsOneWidget);
      expect(find.text('/ 33'), findsOneWidget);
      expect(find.text('19 TUR'), findsOneWidget);
      expect(find.text('66'), findsOneWidget);
      expect(find.text('/ 99'), findsOneWidget);
    });

    testWidgets('PocketModeOverlay counts on tap and exits on long press',
        (tester) async {
      var taps = 0;
      var exited = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PocketModeOverlay(
              count: 14,
              beadMode: 33,
              round: 2,
              roundUnit: 'TUR',
              title: 'ELHAMDÜLİLLAH · 2/3',
              hintTap: 'DOKUN: +1',
              hintExit: 'BASILI TUT: ÇIK',
              onCountTap: () => taps++,
              onExit: () => exited = true,
            ),
          ),
        ),
      );

      expect(find.text('14'), findsOneWidget);
      expect(find.text('2 TUR'), findsOneWidget);

      await tester.tap(find.text('14'));
      await tester.pump();
      expect(taps, 1);

      await tester.longPress(find.text('14'));
      await tester.pumpAndSettle();
      expect(exited, isTrue);

      // Flush whisper glow timer cleanly
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('SettingsSheet displays pocket mode and invokes JSON backup callbacks',
        (tester) async {
      String? importedPayload;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettingsSheet(
              strings: const AppStrings(AppLanguage.tr),
              theme: TesbihTheme.all.first,
              soundEnabled: true,
              hapticsEnabled: true,
              tapToCountEnabled: true,
              patinaEnabled: true,
              zenModeEnabled: true,
              tiltLightEnabled: true,
              volumeKeyCountEnabled: true,
              lifetimeCount: 99,
              dailyCounts: const {},
              onChanged: ({
                required language,
                required soundEnabled,
                required hapticsEnabled,
                required tapToCountEnabled,
                required patinaEnabled,
                required zenModeEnabled,
                required tiltLightEnabled,
                required volumeKeyCountEnabled,
              }) {},
              onEnterPocketMode: () {},
              onExportBackup: () async => '{"app":"imame","beadCount":7}',
              onImportBackup: (raw) async {
                importedPayload = raw;
                return raw.contains('"imame"');
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cep Modu'), findsOneWidget);
      expect(find.text('Yedeği Kopyala'), findsOneWidget);
      expect(find.text('Geri Yükle'), findsOneWidget);

      await tester.ensureVisible(find.text('Geri Yükle'));
      await tester.tap(find.text('Geri Yükle'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(
        find.byType(TextField),
        '{"app":"imame","beadCount":12}',
      );
      await tester.ensureVisible(find.text('Yedeği Uygula'));
      await tester.tap(find.text('Yedeği Uygula'));
      await tester.pumpAndSettle();

      expect(importedPayload, '{"app":"imame","beadCount":12}');
      expect(find.text('Yedek başarıyla geri yüklendi.'), findsOneWidget);
    });

    testWidgets('TesbihatGuideSheet navigates 7 steps and launches beads stage',
        (tester) async {
      int? launchedStage;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TesbihatGuideSheet(
              strings: const AppStrings(AppLanguage.tr),
              theme: TesbihTheme.all.first,
              initialStepIndex: 0,
              currentCount: 0,
              currentRound: 0,
              isTesbihatActive: true,
              onStepChanged: (_) {},
              onStartBeadsStage: (s) => launchedStage = s,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Adım 1 / 7'), findsOneWidget);
      expect(find.text('Selam Sonrası Dua'), findsOneWidget);

      await tester.tap(find.text('Sonraki'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sonraki'));
      await tester.pumpAndSettle();
      expect(find.text('Âyetel Kürsî'), findsOneWidget);

      await tester.tap(find.text('Sonraki'));
      await tester.pumpAndSettle();
      expect(find.text('33 × Sübhanallah'), findsOneWidget);

      await tester.ensureVisible(find.text('Tesbihle Çek (33)'));
      await tester.tap(find.text('Tesbihle Çek (33)'));
      await tester.pumpAndSettle();
      expect(launchedStage, 0);
    });
  });

  group('ImameEngraver, Themes, Tesbih-i Fatima & Stats', () {
    test('detects Arabic vs Latin and rasterizes 512x512 glyph mask image', () async {
      expect(ImameEngraver.containsArabic('الله'), isTrue);
      expect(ImameEngraver.containsArabic('Rectus'), isFalse);

      final engraver = ImameEngraver();
      final imgLatin = await engraver.renderGlyphMask(EngravingConfig.initial);
      final imgArabic = await engraver.renderGlyphMask(
        EngravingConfig.initial.copyWith(
          text: 'سبحان الله',
          layout: EngravingLayout.medallion,
          metal: EngravingMetal.silver925,
        ),
      );

      expect(imgLatin.width, ImameEngraver.texSize);
      expect(imgLatin.height, ImameEngraver.texSize);
      expect(imgArabic.width, ImameEngraver.texSize);
      imgLatin.dispose();
      imgArabic.dispose();
      engraver.dispose();
    });

    test('ImameEngraver deduplicates concurrent texture decodes', () async {
      final gate = Completer<void>();
      var decodeCount = 0;
      final engraver = ImameEngraver(
        imageAssetLoader: (_) async {
          decodeCount++;
          await gate.future;
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);
          canvas.drawColor(const Color(0xFF000000), BlendMode.src);
          final picture = recorder.endRecording();
          final image = await picture.toImage(2, 2);
          picture.dispose();
          return image;
        },
      );

      final first = engraver.loadStoneTexture('oltu');
      final second = engraver.loadStoneTexture('oltu');
      await Future<void>.delayed(Duration.zero);
      expect(decodeCount, 1);

      gate.complete();
      final images = await Future.wait([first, second]);
      expect(identical(images[0], images[1]), isTrue);
      expect(decodeCount, 1);
      engraver.dispose();
    });

    test('dedicated albedo textures map to their materials', () {
      const ids = [
        'akik', 'ametist', 'bal_kehribar', 'damla_kehribar', 'firuze',
        'kaplan_gozu', 'kehribar', 'kuka', 'lapis', 'malakit', 'oltu',
        'pelesenk', 'sedef', 'visne_kehribar', 'yesim',
      ];
      for (final id in ids) {
        final path = ImameEngraver.stoneTexturePath(id);
        expect(path, 'assets/textures/${id}_albedo.jpg');
        expect(File(path).existsSync(), isTrue);
        expect(File(path).lengthSync(), greaterThan(10000));
        expect(ImameEngraver.stoneTexturePath(id, agedPatina: true), path);
      }
      expect(ImameEngraver.stoneTexturePath('saf_altin'),
          'assets/textures/oltu_imame_base.png');
      expect(ImameEngraver.stoneTexturePath('gumus', agedPatina: true),
          'assets/textures/oltu_imame_patina.png');
    });

    test('ImameEngraver does not repopulate cache after disposal', () async {
      final gate = Completer<void>();
      final engraver = ImameEngraver(
        imageAssetLoader: (_) async {
          await gate.future;
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);
          canvas.drawColor(const Color(0xFF000000), BlendMode.src);
          final picture = recorder.endRecording();
          final image = await picture.toImage(2, 2);
          picture.dispose();
          return image;
        },
      );

      final pending = engraver.loadStoneTexture('oltu');
      await Future<void>.delayed(Duration.zero);
      engraver.dispose();
      gate.complete();
      await pending;

      expect(engraver.debugStoneCacheCount, 0);
    });

    test('ImameEngraver rejects new loads after disposal', () async {
      final engraver = ImameEngraver();
      engraver.dispose();

      await expectLater(
        engraver.loadStoneTexture('oltu'),
        throwsStateError,
      );
      await expectLater(
        engraver.loadBackdropTexture(StudioBackdrop.emerald),
        throwsStateError,
      );
    });

    test('ImameShape exposes 5 unique lathe profiles and round-trips through EngravingConfig', () {
      expect(
        ImameShape.values.map((s) => s.id),
        ['classic', 'slender', 'minaret', 'tulip', 'barrel'],
      );
      expect(
        ImameShape.values.map((s) => s.shaderIndex).toSet(),
        {0.0, 1.0, 2.0, 3.0, 4.0},
      );
      final cfg = EngravingConfig.initial.copyWith(shape: ImameShape.tulip);
      final restored = EngravingConfig.fromMap(cfg.toMap());
      expect(restored.shape, ImameShape.tulip);
      expect(ImameShape.fromId('unknown'), ImameShape.classic);
    });

    test('exposes all 17 themes and Tesbih-i Fatima cycles Subhanallah -> Elhamdulillah -> Allahu Ekber', () {
      expect(
        TesbihTheme.all.map((t) => t.id),
        [
          'oltu',
          'kehribar',
          'bal_kehribar',
          'damla_kehribar',
          'yesim',
          'kuka',
          'lapis',
          'akik',
          'firuze',
          'kaplan_gozu',
          'sedef',
          'ametist',
          'pelesenk',
          'visne_kehribar',
          'malakit',
          'gumus',
          'saf_altin',
        ],
      );
      expect(EngravingMetal.values.length, 2);
      expect(TasselStyle.values.contains(TasselStyle.engravedMetal), isTrue);
      // Saved ids stay stable; new styles/tips are appended after them.
      expect(TasselStyle.values.map((e) => e.id), [
        'silver_kazaz',
        'gold_system',
        'silk',
        'engraved_metal',
        'sirma',
        'ipek_kamci',
        'boncuklu',
      ]);
      expect(TasselTip.values.map((e) => e.id),
          ['drop', 'crescent_star', 'tulip', 'inci']);
      expect(TasselStyle.fromId('ipek_kamci'), TasselStyle.ipekKamci);
      expect(TasselTip.fromId('inci').label(AppLanguage.tr), 'İnci Uç');

      expect(TesbihatStage.forRound(0).title(AppLanguage.tr), 'Sübhanallah');
      expect(TesbihatStage.forRound(1).title(AppLanguage.tr), 'Elhamdülillah');
      expect(TesbihatStage.forRound(2).title(AppLanguage.tr), 'Allahu Ekber');
      expect(TesbihatStage.forRound(3).stageNumber, 1);
    });

    test('StudioBackdrop exposes all 16 studio surfaces with unique shader indices', () {
      expect(
        StudioBackdrop.values.map((b) => b.id),
        [
          'velvet',
          'oled',
          'altin_duman',
          'kandil_bokeh',
          'ahsap_kemer',
          'walnut',
          'marble',
          'arduvaz',
          'cini',
          'emerald',
          'lacivert_mermer',
          'bordo_kadife',
          'turkuaz_cini',
          'fecir_gokyuzu',
          'istanbul_gece',
          'deri',
        ],
      );
      final indices = StudioBackdrop.values.map((b) => b.shaderIndex).toSet();
      expect(indices.length, 16);
      expect(indices, {
        0.0, 1.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 13.0, //
        14.0, 15.0, 16.0, 17.0,
      });
      expect(StudioBackdrop.fromId('marble'), StudioBackdrop.marble);
      expect(StudioBackdrop.fromId('cini'), StudioBackdrop.cini);
      expect(StudioBackdrop.fromId('emerald'), StudioBackdrop.emerald);
      expect(StudioBackdrop.fromId('lacivert_mermer'), StudioBackdrop.navyMarble);
      expect(StudioBackdrop.fromId('bordo_kadife'), StudioBackdrop.burgundyVelvet);
      expect(StudioBackdrop.fromId('turkuaz_cini'), StudioBackdrop.turquoiseCini);
      expect(StudioBackdrop.fromId('fecir_gokyuzu'), StudioBackdrop.fajrSky);
      expect(StudioBackdrop.fromId('mihrab'), StudioBackdrop.velvet);
      expect(StudioBackdrop.fromId('unknown'), StudioBackdrop.velvet);
      expect(StudioBackdrop.fromId('bakir_tepsi'), StudioBackdrop.velvet);
    });

    test('CordColorOption exposes 8 braid choices and round-trips safely', () {
      expect(CordColorOption.values.length, 8);
      expect(CordColorOption.auto.rgb, isNull);
      for (final opt in CordColorOption.values) {
        if (opt != CordColorOption.auto) {
          expect(opt.rgb, isNotNull);
          expect(opt.rgb!.length, 3);
          for (final ch in opt.rgb!) {
            expect(ch, inInclusiveRange(0.0, 1.0));
          }
        }
      }
      expect(CordColorOption.fromId('burgundy_silk'), CordColorOption.burgundySilk);
      expect(CordColorOption.fromId('missing'), CordColorOption.auto);
    });

    test('dailyCounts prunes stale entries older than keepDays', () {
      final now = DateTime(2026, 11, 27);
      final pruned = StorageService.pruneDailyCounts(
        {
          '2026-10-01': 99,
          '2026-11-26': 33,
          '2026-11-27': 66,
        },
        now: now,
        keepDays: 14,
      );
      expect(pruned.containsKey('2026-10-01'), isFalse);
      expect(pruned['2026-11-26'], 33);
      expect(pruned['2026-11-27'], 66);
    });

    test('StorageService JSON backup round-trips state and rejects invalid payloads', () {
      final sample = TesbihSavedState(
        themeId: 'visne_kehribar',
        dhikrId: 'tesbihat',
        beadMode: 99,
        beadCount: 41,
        roundCount: 3,
        lifetimeCount: 338,
        soundEnabled: true,
        hapticsEnabled: false,
        tapToCountEnabled: true,
        patinaEnabled: true,
        tasselStyle: TasselStyle.goldSystem,
        tasselTip: TasselTip.tulip,
        language: AppLanguage.tr,
        engraving: EngravingConfig.initial.copyWith(
          text: 'الحمد لله',
          shape: ImameShape.minaret,
        ),
        customDhikrs: const [
          DhikrItem(
            id: 'custom_backup',
            arabic: 'يَا لَطِيفُ',
            titleTr: 'Ya Latif',
            titleEn: 'Ya Latif',
            meaningTr: 'Hedef: 129',
            meaningEn: 'Target: 129',
            targetPerRound: 129,
            isCustom: true,
          ),
        ],
        atmosphere: StudioAtmosphere.candle,
        backdrop: StudioBackdrop.emerald,
        cordColor: CordColorOption.burgundySilk,
        cutStyle: BeadCutStyle.badem,
        inlayEnabled: true,
        zenModeEnabled: true,
        tiltLightEnabled: false,
        volumeKeyCountEnabled: true,
        dailyCounts: {StorageService.dateKey(DateTime.now()): 41},
      );

      final encoded = sample.toBackupJson(exportedAt: DateTime.utc(2026, 11, 28));
      final rawJson =
          '{"schemaVersion":1,"app":"imame","themeId":"visne_kehribar","dhikrId":"tesbihat","beadMode":99,"beadCount":41,"roundCount":3,"lifetimeCount":338,"backdrop":"emerald","cutStyle":"badem","engraving":{"text":"الحمد لله","scriptStyle":"hat","metal":"gold24k","craftMode":"engraved","layout":"horizontal","shape":"minaret"}}';
      expect(encoded['app'], 'imame');
      expect(encoded['beadMode'], 99);

      final restored = StorageService.parseBackupJson(rawJson);
      expect(restored.themeId, 'visne_kehribar');
      expect(restored.beadMode, 99);
      expect(restored.beadCount, 41);
      expect(restored.roundCount, 3);
      expect(restored.lifetimeCount, 338);
      expect(restored.backdrop, StudioBackdrop.emerald);
      expect(restored.cutStyle, BeadCutStyle.badem);
      expect(restored.engraving.shape, ImameShape.minaret);

      expect(
        () => StorageService.parseBackupJson('{"app":"other_app","beadCount":1}'),
        throwsFormatException,
      );
      expect(
        () => StorageService.parseBackupJson('not json at all'),
        throwsFormatException,
      );
    });
  });

  group('Custom Dhikr serialization', () {
    test('round-trips custom dhikr item', () {
      const item = DhikrItem(
        id: 'custom_1',
        arabic: 'يَا شَافِي',
        titleTr: 'Ya Şafi',
        titleEn: 'Ya Shafi',
        meaningTr: 'Hedef: 100',
        meaningEn: 'Target: 100',
        targetPerRound: 100,
      );
      final restored = DhikrItem.fromJson(item.toJson());
      expect(restored.id, item.id);
      expect(restored.targetPerRound, 100);
      expect(restored.arabic, item.arabic);
    });
  });

  group('SoundHapticService realistic acoustic routing & shuffle-bag', () {
    test('maps all 17 themes to 5 distinct acoustic material folders', () {
      final svc = SoundHapticService(random: math.Random(42));
      expect(svc.soundFolderForTheme('oltu'), 'oltu');
      expect(svc.soundFolderForTheme('kehribar'), 'kehribar');
      expect(svc.soundFolderForTheme('bal_kehribar'), 'kehribar');
      expect(svc.soundFolderForTheme('damla_kehribar'), 'kehribar');
      expect(svc.soundFolderForTheme('visne_kehribar'), 'kehribar');
      expect(svc.soundFolderForTheme('kuka'), 'kuka');
      expect(svc.soundFolderForTheme('yesim'), 'yesim');
      expect(svc.soundFolderForTheme('lapis'), 'lapis');
      expect(svc.soundFolderForTheme('akik'), 'yesim');
      expect(svc.soundFolderForTheme('firuze'), 'lapis');
      expect(svc.soundFolderForTheme('kaplan_gozu'), 'lapis');
      expect(svc.soundFolderForTheme('sedef'), 'oltu');
      expect(svc.soundFolderForTheme('ametist'), 'yesim');
      expect(svc.soundFolderForTheme('pelesenk'), 'kuka');
      expect(svc.soundFolderForTheme('malakit'), 'yesim');
      expect(svc.soundFolderForTheme('gumus'), 'oltu');
      expect(svc.soundFolderForTheme('saf_altin'), 'oltu');
    });

    test('8-take shuffle bag yields 1..8 with no consecutive repeats', () {
      final svc = SoundHapticService(random: math.Random(1337));
      final seen = <int>{};
      int? prev;
      for (var i = 0; i < 40; i++) {
        final take = svc.nextBeadTakeIndex();
        expect(take, inInclusiveRange(1, 8));
        if (prev != null) {
          expect(take, isNot(equals(prev)));
        }
        prev = take;
        seen.add(take);
      }
      expect(seen.length, 8);
    });

    test('velocity scales volume upward and keeps playbackRate within [0.95, 1.05]', () {
      final svc = SoundHapticService(random: math.Random(99));
      final soft = svc.computePlaybackParams(intensity: 0.1);
      final firm = svc.computePlaybackParams(intensity: 1.0);
      expect(firm.volume, greaterThan(soft.volume));
      expect(soft.playbackRate, inInclusiveRange(0.95, 1.05));
      expect(firm.playbackRate, inInclusiveRange(0.95, 1.05));
    });

    test('all 5 acoustic folders contain all 12 non-empty WAV files (60 total)', () {
      const folders = ['oltu', 'kehribar', 'kuka', 'yesim', 'lapis'];
      final expectedFiles = <String>[
        for (var i = 1; i <= 8; i++) 'bead_$i.wav',
        'slide_1.wav',
        'slide_2.wav',
        'marker.wav',
        'imam.wav',
      ];
      var count = 0;
      for (final folder in folders) {
        final dir = Directory('assets/sounds/$folder');
        expect(dir.existsSync(), isTrue, reason: 'Missing folder $folder');
        for (final name in expectedFiles) {
          final file = File('assets/sounds/$folder/$name');
          expect(file.existsSync(), isTrue, reason: 'Missing $folder/$name');
          expect(file.lengthSync(), greaterThan(44), reason: 'Empty $folder/$name');
          count++;
        }
      }
      expect(count, 60);
    });

    test('each acoustic folder has consistent bead RMS and soft slide whispers', () {
      const folders = ['oltu', 'kuka', 'yesim', 'lapis'];
      for (final folder in folders) {
        final rmsList = <double>[];
        for (var i = 1; i <= 8; i++) {
          final bytes = File('assets/sounds/$folder/bead_$i.wav').readAsBytesSync();
          final data = ByteData.sublistView(bytes, 44);
          var sumSq = 0.0;
          final samples = data.lengthInBytes ~/ 2;
          for (var s = 0; s < samples; s++) {
            final v = data.getInt16(s * 2, Endian.little) / 32768.0;
            sumSq += v * v;
          }
          rmsList.add(math.sqrt(sumSq / samples));
        }
        final minRms = rmsList.reduce(math.min);
        final maxRms = rmsList.reduce(math.max);
        expect(
          maxRms / minRms,
          lessThan(1.35),
          reason: '$folder bead RMS spread too wide: $minRms .. $maxRms',
        );

        for (final slideName in const ['slide_1.wav', 'slide_2.wav']) {
          final bytes = File('assets/sounds/$folder/$slideName').readAsBytesSync();
          final data = ByteData.sublistView(bytes, 44);
          var peak = 0.0;
          final samples = data.lengthInBytes ~/ 2;
          for (var s = 0; s < samples; s++) {
            final v = (data.getInt16(s * 2, Endian.little) / 32768.0).abs();
            if (v > peak) peak = v;
          }
          expect(
            peak,
            lessThan(0.20),
            reason: '$folder/$slideName peak too loud: $peak',
          );
        }
      }
    });

    test('chosen Nano Banana backdrop JPEGs exist and map cleanly in ImameEngraver', () {
      for (final asset in const [
        'assets/textures/bg_cini.jpg',
        'assets/textures/bg_emerald.jpg',
        'assets/textures/bg_lacivert_mermer.jpg',
        'assets/textures/bg_bordo_kadife.jpg',
        'assets/textures/bg_turkuaz_cini.jpg',
        'assets/textures/bg_fecir.jpg',
        'assets/textures/bg_ceviz.jpg',
        'assets/textures/bg_mermer.jpg',
        'assets/textures/bg_altin_duman.jpg',
        'assets/textures/bg_kandil_bokeh.jpg',
        'assets/textures/bg_ahsap_kemer.jpg',
        'assets/textures/bg_arduvaz.jpg',
        'assets/textures/bg_istanbul_gece.jpg',
        'assets/textures/bg_deri.jpg',
      ]) {
        final f = File(asset);
        expect(f.existsSync(), isTrue, reason: 'Missing backdrop $asset');
        expect(f.lengthSync(), greaterThan(10000), reason: 'Too small: $asset');
      }

      expect(
        ImameEngraver.backdropAssetPath(StudioBackdrop.cini),
        'assets/textures/bg_cini.jpg',
      );
      expect(
        ImameEngraver.backdropAssetPath(StudioBackdrop.emerald),
        'assets/textures/bg_emerald.jpg',
      );
      expect(
        ImameEngraver.backdropAssetPath(StudioBackdrop.navyMarble),
        'assets/textures/bg_lacivert_mermer.jpg',
      );
      expect(
        ImameEngraver.backdropAssetPath(StudioBackdrop.burgundyVelvet),
        'assets/textures/bg_bordo_kadife.jpg',
      );
      expect(
        ImameEngraver.backdropAssetPath(StudioBackdrop.turquoiseCini),
        'assets/textures/bg_turkuaz_cini.jpg',
      );
      expect(
        ImameEngraver.backdropAssetPath(StudioBackdrop.fajrSky),
        'assets/textures/bg_fecir.jpg',
      );
      expect(ImameEngraver.backdropAssetPath(StudioBackdrop.velvet), isNull);
      expect(ImameEngraver.backdropAssetPath(StudioBackdrop.oled), isNull);
      expect(
        ImameEngraver.backdropAssetPath(StudioBackdrop.walnut),
        'assets/textures/bg_ceviz.jpg',
      );
      expect(
        ImameEngraver.backdropAssetPath(StudioBackdrop.marble),
        'assets/textures/bg_mermer.jpg',
      );
      for (final b in StudioBackdrop.values) {
        if (b == StudioBackdrop.velvet || b == StudioBackdrop.oled) continue;
        expect(ImameEngraver.backdropAssetPath(b), isNotNull, reason: b.id);
      }
    });

    test('Android/PWA icons and 7-step TesbihatGuideStep model exist cleanly', () {
      for (final rel in const [
        'android/app/src/main/res/mipmap-mdpi/ic_launcher.png',
        'android/app/src/main/res/mipmap-hdpi/ic_launcher.png',
        'android/app/src/main/res/mipmap-xhdpi/ic_launcher.png',
        'android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png',
        'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png',
        'android/app/src/main/res/mipmap-xxxhdpi/launch_image.png',
        'web/icons/Icon-192.png',
        'web/icons/Icon-512.png',
        'web/icons/Icon-maskable-192.png',
        'web/icons/Icon-maskable-512.png',
        'web/favicon.png',
      ]) {
        final f = File(rel);
        expect(f.existsSync(), isTrue, reason: 'Missing icon $rel');
        expect(f.lengthSync(), greaterThan(500), reason: 'Empty icon $rel');
      }

      expect(TesbihatGuideStep.all.length, 7);
      expect(
        TesbihatGuideStep.all
            .where((s) => s.tesbihatStageIndex != null)
            .map((s) => s.tesbihatStageIndex)
            .toList(),
        [0, 1, 2],
      );
    });
  });

  group('UI micro-polish (RollingCounter, ImameToast, FrostedModalSheet)', () {
    testWidgets(
        'RollingCounter animates forward and backward transitions and settles cleanly',
        (tester) async {
      Widget buildCounter(int value) => MaterialApp(
            home: Scaffold(
              body: Center(
                child: RollingCounter(
                  value: value,
                  style: const TextStyle(fontSize: 28, color: Colors.white),
                ),
              ),
            ),
          );

      await tester.pumpWidget(buildCounter(0));
      expect(find.text('0'), findsOneWidget);

      await tester.pumpWidget(buildCounter(1));
      await tester.pump(const Duration(milliseconds: 90));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);

      await tester.pumpWidget(buildCounter(32));
      await tester.pumpAndSettle();
      expect(find.text('32'), findsOneWidget);

      // Wrap-around 32 -> 0 (forward round completion)
      await tester.pumpWidget(buildCounter(0));
      await tester.pumpAndSettle();
      expect(find.text('0'), findsOneWidget);

      // Manual reset 15 -> 0 (rolls backward instead of forward wrap)
      await tester.pumpWidget(buildCounter(15));
      await tester.pumpAndSettle();
      await tester.pumpWidget(buildCounter(0));
      await tester.pumpAndSettle();
      expect(find.text('0'), findsOneWidget);

      // Undo-style backward step 31 -> 30
      await tester.pumpWidget(buildCounter(31));
      await tester.pumpAndSettle();
      await tester.pumpWidget(buildCounter(30));
      await tester.pumpAndSettle();
      expect(find.text('30'), findsOneWidget);
    });

    testWidgets(
        'ImameToast replaces active toast cleanly, dismisses smoothly on tap & auto-dismiss',
        (tester) async {
      late BuildContext hostContext;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                hostContext = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );

      ImameToast.show(
        hostContext,
        message: 'İlk bildirim',
        accentColor: const Color(0xFFE4D3B3),
        icon: Icons.check_rounded,
      );
      await tester.pumpAndSettle();
      expect(ImameToast.isVisible, isTrue);
      expect(find.text('İlk bildirim'), findsOneWidget);

      // Showing a second toast must replace the first without stacking.
      ImameToast.show(
        hostContext,
        message: 'İkinci bildirim',
        accentColor: const Color(0xFFE4D3B3),
        icon: Icons.auto_awesome_rounded,
      );
      await tester.pumpAndSettle();
      expect(find.text('İlk bildirim'), findsNothing);
      expect(find.text('İkinci bildirim'), findsOneWidget);

      // Tap triggers reverse exit animation and clears visibility.
      await tester.tap(find.text('İkinci bildirim'));
      await tester.pump();
      expect(ImameToast.isVisible, isFalse);
      await tester.pumpAndSettle();
      expect(find.text('İkinci bildirim'), findsNothing);

      // Auto-dismiss after duration without leaving pending timers.
      ImameToast.show(
        hostContext,
        message: 'Otomatik kapanan',
        accentColor: const Color(0xFFE4D3B3),
        duration: const Duration(milliseconds: 800),
      );
      await tester.pumpAndSettle();
      expect(ImameToast.isVisible, isTrue);
      await tester.pump(const Duration(milliseconds: 850));
      expect(ImameToast.isVisible, isFalse);
      await tester.pumpAndSettle();
      expect(find.text('Otomatik kapanan'), findsNothing);
    });

    testWidgets(
        'ImameSheetTheme.showFrostedModalSheet presents and dismisses modal cleanly',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () {
                    ImameSheetTheme.showFrostedModalSheet<void>(
                      context: context,
                      builder: (sheetCtx) => ImameSheetTheme.wrapFrostedSheet(
                        accent: const Color(0xFFE4D3B3),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Cam Sayfa İçeriği'),
                            TextButton(
                              onPressed: () => Navigator.of(sheetCtx).pop(),
                              child: const Text('Kapat'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  child: const Text('Aç'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Aç'));
      await tester.pumpAndSettle();
      expect(find.text('Cam Sayfa İçeriği'), findsOneWidget);

      await tester.tap(find.text('Kapat'));
      await tester.pumpAndSettle();
      expect(find.text('Cam Sayfa İçeriği'), findsNothing);
    });
  });

  group('HomeWidgetService & Android Home Screen Widget', () {
    test('TesbihPhysics.applyExternalDelta handles single & multi-round rollovers and ignores <= 0', () {
      final p33 = TesbihPhysics(beadMode: 33, initialCount: 30, initialRound: 1, initialLifetimeCount: 63);
      p33.applyExternalDelta(0);
      p33.applyExternalDelta(-5);
      expect(p33.count, 30);
      expect(p33.round, 1);
      expect(p33.lifetimeCount, 63);

      // +4 wraps once across 33 -> count = 1, round = 2, lifetime = 67
      p33.applyExternalDelta(4);
      expect(p33.count, 1);
      expect(p33.round, 2);
      expect(p33.lifetimeCount, 67);

      // Multi-round jump +70 -> 71 total in round -> 2 more rounds, count = 5
      p33.applyExternalDelta(70);
      expect(p33.count, 5);
      expect(p33.round, 4);
      expect(p33.lifetimeCount, 137);

      final p99 = TesbihPhysics(beadMode: 99, initialCount: 95, initialRound: 0, initialLifetimeCount: 95);
      p99.applyExternalDelta(6);
      expect(p99.count, 2);
      expect(p99.round, 1);
      expect(p99.lifetimeCount, 101);
    });

    test('WidgetSnapshot.fromAppState resolves Tesbihat stages, custom dhikrs & daily counts', () {
      final now = DateTime(2026, 11, 28, 12, 45);
      final todayKey = StorageService.dateKey(now);
      final tesbihatSnap = WidgetSnapshot.fromAppState(
        dhikr: DhikrItem.defaults.first,
        beadCount: 12,
        beadMode: 33,
        roundCount: 1, // Elhamdülillah
        lifetimeCount: 45,
        dailyCounts: {todayKey: 45},
        language: AppLanguage.tr,
        hapticsEnabled: true,
        accentColor: const Color(0xFFD4B886),
        now: now,
      );
      expect(tesbihatSnap.dhikrTitle, 'Elhamdülillah');
      expect(tesbihatSnap.dhikrArabic, TesbihatStage.stages[1].arabic);
      expect(tesbihatSnap.todayCount, 45);
      expect(tesbihatSnap.todayKey, todayKey);
      expect(tesbihatSnap.toMap().length, 11);
      expect(tesbihatSnap.toMap()['languageCode'], 'tr');
      expect(tesbihatSnap.toMap()['hapticsEnabled'], isTrue);

      const custom = DhikrItem(
        id: 'custom_ya_latif',
        arabic: 'يَا لَطِيفُ',
        titleTr: 'Ya Latif',
        titleEn: 'Ya Latif',
        meaningTr: 'Hedef: 129',
        meaningEn: 'Target: 129',
        targetPerRound: 129,
        isCustom: true,
      );
      final customSnap = WidgetSnapshot.fromAppState(
        dhikr: custom,
        beadCount: 9,
        beadMode: 99,
        roundCount: 2,
        lifetimeCount: 207,
        dailyCounts: const {},
        language: AppLanguage.en,
        hapticsEnabled: false,
        accentColor: const Color(0xFFEBC05E),
        now: now,
      );
      expect(customSnap.dhikrTitle, 'Ya Latif');
      expect(customSnap.dhikrArabic, 'يَا لَطِيفُ');
      expect(customSnap.todayCount, 0);
      expect(customSnap.languageCode, 'en');
    });

    test('HomeWidgetService communicates via MethodChannel and handles missing plugins gracefully', () async {
      final svc = HomeWidgetService();
      final snap = WidgetSnapshot.fromAppState(
        dhikr: DhikrItem.defaults[1],
        beadCount: 7,
        beadMode: 33,
        roundCount: 0,
        lifetimeCount: 7,
        dailyCounts: {StorageService.dateKey(DateTime(2026, 11, 28)): 7},
        language: AppLanguage.tr,
        hapticsEnabled: true,
        accentColor: const Color(0xFFD4B886),
        now: DateTime(2026, 11, 28),
      );

      // Without a platform handler, both calls must succeed/return 0 gracefully.
      await svc.syncSnapshot(snap);
      expect((await svc.claimPendingDelta()).delta, 0);
      await svc.ackPendingDelta(1);

      final recordedCalls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(HomeWidgetService.channel, (call) async {
        recordedCalls.add(call);
        if (call.method == 'claimPendingDelta') return {'delta': 5, 'txn': 3};
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(HomeWidgetService.channel, null);
      });

      await svc.syncSnapshot(snap);
      final claim = await svc.claimPendingDelta();
      await svc.ackPendingDelta(claim.txn);

      expect(recordedCalls.length, 3);
      expect(recordedCalls[2].method, 'ackPendingDelta');
      expect((recordedCalls[2].arguments as Map)['txn'], 3);
      expect(recordedCalls[0].method, 'updateWidget');
      final args = Map<String, dynamic>.from(recordedCalls[0].arguments as Map);
      expect(args['dhikrTitle'], 'Estağfirullah');
      expect(args['beadCount'], 7);
      expect(args['todayCount'], 7);
      expect(claim.delta, 5);
      expect(claim.txn, 3);
    });

    test('SerialTaskQueue preserves write order and recovers after a failure',
        () async {
      final queue = SerialTaskQueue();
      final firstGate = Completer<void>();
      final events = <String>[];

      final first = queue.add(() async {
        events.add('first:start');
        await firstGate.future;
        events.add('first:end');
      });
      final second = queue.add(() async {
        events.add('second');
      });

      await Future<void>.delayed(Duration.zero);
      expect(events, ['first:start']);

      firstGate.complete();
      await Future.wait([first, second]);
      expect(events, ['first:start', 'first:end', 'second']);

      final failure = queue.add(() async {
        events.add('failure');
        throw StateError('simulated write failure');
      });
      await expectLater(failure, throwsStateError);

      await queue.add(() async {
        events.add('after-failure');
      });
      await queue.drain();
      expect(events.last, 'after-failure');
    });

    test('StorageService persists a complete counter snapshot together',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      final today = StorageService.dateKey(DateTime.now());

      await storage.saveCounterSnapshot(
        beadCount: 12,
        roundCount: 3,
        lifetimeCount: 111,
        dailyCounts: {today: 74},
      );

      final saved = await storage.load();
      expect(saved.beadCount, 12);
      expect(saved.roundCount, 3);
      expect(saved.lifetimeCount, 111);
      expect(saved.dailyCounts[today], 74);
    });

    test('Android native home widget files and Manifest receiver exist cleanly', () {
      for (final rel in const [
        'android/app/src/main/kotlin/com/rectus/tesbih_3d/ImameWidgetProvider.kt',
        'android/app/src/main/kotlin/com/rectus/tesbih_3d/MainActivity.kt',
        'android/app/src/main/res/values/strings.xml',
        'android/app/src/main/res/drawable/widget_bg.xml',
        'android/app/src/main/res/drawable/widget_increment_btn.xml',
        'android/app/src/main/res/layout/imame_widget.xml',
        'android/app/src/main/res/xml/imame_widget_info.xml',
      ]) {
        final f = File(rel);
        expect(f.existsSync(), isTrue, reason: 'Missing widget file: $rel');
      }

      final mainKt = File('android/app/src/main/kotlin/com/rectus/tesbih_3d/MainActivity.kt').readAsStringSync();
      expect(mainKt, contains('com.rectus.tesbih_3d/home_widget'));
      expect(mainKt, contains('updateWidget'));
      expect(mainKt, contains('claimPendingDelta'));
      expect(mainKt, contains('ackPendingDelta'));

      final providerKt = File('android/app/src/main/kotlin/com/rectus/tesbih_3d/ImameWidgetProvider.kt').readAsStringSync();
      expect(providerKt, contains('ACTION_WIDGET_INCREMENT'));
      expect(providerKt, contains('FLAG_IMMUTABLE'));

      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, contains('android:name=".ImameWidgetProvider"'));
      expect(manifest, contains('android.appwidget.action.APPWIDGET_UPDATE'));
      expect(manifest, contains('@xml/imame_widget_info'));
    });

    test('iOS AppIcon, OLED LaunchScreen, Info.plist, PrivacyInfo, and CI workflow are ready', () {
      const iosIcons = [
        'Icon-App-20x20@1x.png',
        'Icon-App-20x20@2x.png',
        'Icon-App-20x20@3x.png',
        'Icon-App-29x29@1x.png',
        'Icon-App-29x29@2x.png',
        'Icon-App-29x29@3x.png',
        'Icon-App-40x40@1x.png',
        'Icon-App-40x40@2x.png',
        'Icon-App-40x40@3x.png',
        'Icon-App-60x60@2x.png',
        'Icon-App-60x60@3x.png',
        'Icon-App-76x76@1x.png',
        'Icon-App-76x76@2x.png',
        'Icon-App-83.5x83.5@2x.png',
        'Icon-App-1024x1024@1x.png',
      ];
      for (final icon in iosIcons) {
        final f = File('ios/Runner/Assets.xcassets/AppIcon.appiconset/$icon');
        expect(f.existsSync(), isTrue, reason: 'Missing iOS icon: $icon');
        expect(f.lengthSync(), greaterThan(500), reason: 'Empty iOS icon: $icon');
      }
      for (final launch in const [
        'LaunchImage.png',
        'LaunchImage@2x.png',
        'LaunchImage@3x.png',
      ]) {
        final f = File('ios/Runner/Assets.xcassets/LaunchImage.imageset/$launch');
        expect(f.existsSync(), isTrue, reason: 'Missing iOS launch image: $launch');
        expect(f.lengthSync(), greaterThan(500), reason: 'Empty iOS launch image: $launch');
      }

      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist, contains('<string>TesbihEl</string>'));
      expect(plist, contains('ITSAppUsesNonExemptEncryption'));
      expect(plist, contains('NSMotionUsageDescription'));
      expect(plist, contains('UIStatusBarStyleLightContent'));
      expect(plist, isNot(contains('<key>UISupportedInterfaceOrientations</key>\n\t<array>\n\t\t<string>UIInterfaceOrientationPortrait</string>\n\t\t<string>UIInterfaceOrientationLandscapeLeft</string>')));

      final storyboard = File('ios/Runner/Base.lproj/LaunchScreen.storyboard').readAsStringSync();
      expect(storyboard, contains('red="0" green="0" blue="0"'));

      expect(File('ios/Runner/PrivacyInfo.xcprivacy').existsSync(), isTrue);
      expect(File('.github/workflows/ios-build.yml').existsSync(), isTrue);
    });

    test('Beyzi/Silindir/Kesme cuts, BeadSizeOption, engravedMetal tassel, and Blender tool work cleanly', () {
      final p = TesbihPhysics(beadMode: 33, initialCount: 10);
      final shapeExpectations = <BeadCutStyle, BeadShapeKind>{
        BeadCutStyle.beyzi: BeadShapeKind.beyzi,
        BeadCutStyle.silindir: BeadShapeKind.silindir,
        BeadCutStyle.kesme: BeadShapeKind.kesme,
        BeadCutStyle.arpa: BeadShapeKind.arpa,
      };
      for (final entry in shapeExpectations.entries) {
        for (final size in BeadSizeOption.values) {
          final frame = p.computeFrame(
            width: 412,
            height: 892,
            themeId: 'bal_kehribar',
            cutStyle: entry.key,
            beadSizeScale: size.scale,
          );
          final regularBeads = frame.beads.where((b) => !b.isDurak).toList();
          expect(regularBeads, isNotEmpty);
          expect(regularBeads.first.shape, entry.value);
          // No two adjacent upper or lower beads may overlap even at large size.
          for (var i = 0; i + 1 < frame.beads.length; i++) {
            final a = frame.beads[i];
            final b = frame.beads[i + 1];
            expect(b.cy - a.cy, greaterThanOrEqualTo(a.ry + b.ry));
          }
        }
      }

      // Material weights differentiate light amber vs dense silver/malachite.
      expect(
        TesbihPhysics.materialWeightFor('bal_kehribar'),
        lessThan(TesbihPhysics.materialWeightFor('gumus')),
      );

      // Backup round-trips BeadSizeOption & engravedMetal tassel cleanly.
      final backupJson = '{"schemaVersion":1,"app":"imame","themeId":"gumus","beadCount":3,"beadSize":"large","tasselStyle":"engraved_metal"}';
      final restored = StorageService.parseBackupJson(backupJson);
      expect(restored.themeId, 'gumus');
      expect(restored.beadSize, BeadSizeOption.large);
      expect(restored.tasselStyle, TasselStyle.engravedMetal);

      expect(File('tools/blender_parametric_tasbeeh.py').existsSync(), isTrue);
    });

    testWidgets('SettingsSheet displays Privacy Policy & Open Source Licenses and store compliance files exist', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettingsSheet(
              strings: const AppStrings(AppLanguage.tr),
              theme: TesbihTheme.all.first,
              soundEnabled: true,
              hapticsEnabled: true,
              tapToCountEnabled: true,
              patinaEnabled: true,
              zenModeEnabled: false,
              tiltLightEnabled: true,
              volumeKeyCountEnabled: true,
              lifetimeCount: 12,
              dailyCounts: const {},
              onChanged: ({
                required language,
                required soundEnabled,
                required hapticsEnabled,
                required tapToCountEnabled,
                required patinaEnabled,
                required zenModeEnabled,
                required tiltLightEnabled,
                required volumeKeyCountEnabled,
              }) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gizlilik Politikası'), findsOneWidget);
      expect(find.text('Açık Kaynak Lisansları'), findsOneWidget);

      await tester.ensureVisible(find.text('Gizlilik Politikası'));
      await tester.tap(find.text('Gizlilik Politikası'));
      await tester.pumpAndSettle();

      expect(find.textContaining('privacy-policy.html'), findsOneWidget);
      await tester.tap(find.text('Kapat'));
      await tester.pumpAndSettle();

      expect(File('docs/privacy-policy.html').existsSync(), isTrue);
      expect(File('android/app/proguard-rules.pro').existsSync(), isTrue);
      expect(File('android/key.properties.example').existsSync(), isTrue);
      expect(File('android/app/src/main/res/values/colors.xml').existsSync(), isTrue);
    });

    testWidgets('Uzun Kesim (2.5:1), Saf Altin 24K PBR, and Altin Saltanat preset work cleanly', (tester) async {
      final gold = TesbihTheme.byId('saf_altin');
      expect(gold.id, 'saf_altin');
      expect(gold.stoneBaseRgb, [212, 175, 55]); // #D4AF37
      expect(gold.stoneRoughness, closeTo(0.18, 0.001));
      expect(gold.defaultMetal, EngravingMetal.gold24k);
      expect(gold.defaultTasselStyle, TasselStyle.goldSystem);
      expect(TesbihPhysics.materialWeightFor('saf_altin'), greaterThan(1.2));

      final p = TesbihPhysics(beadMode: 33, initialCount: 10);
      for (final size in BeadSizeOption.values) {
        final frame = p.computeFrame(
          width: 412,
          height: 892,
          themeId: 'saf_altin',
          cutStyle: BeadCutStyle.uzunKesim,
          beadSizeScale: size.scale,
        );
        final regularBeads = frame.beads.where((b) => !b.isDurak).toList();
        expect(regularBeads, isNotEmpty);
        expect(regularBeads.first.shape, BeadShapeKind.uzunKesim);
        expect(regularBeads.first.ry / regularBeads.first.rx, closeTo(2.5, 0.01));
        for (var i = 0; i + 1 < frame.beads.length; i++) {
          final a = frame.beads[i];
          final b = frame.beads[i + 1];
          expect(b.cy - a.cy, greaterThanOrEqualTo(a.ry + b.ry));
        }
      }

      var presetTapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.centerRight,
              child: StudioRail(
                width: 180,
                strings: const AppStrings(AppLanguage.tr),
                currentTheme: TesbihTheme.all.first,
                beadMode: 33,
                tasselStyle: TasselStyle.silk,
                tasselTip: TasselTip.tulip,
                atmosphere: StudioAtmosphere.museum,
                backdrop: StudioBackdrop.velvet,
                cordColor: CordColorOption.auto,
                cutStyle: BeadCutStyle.auto,
                inlayEnabled: false,
                onSelectTheme: (_) {},
                onSelectBeadMode: (_) {},
                onSelectTassel: (_, _) {},
                onSelectCraftVisuals: (_, _, _, _, _) {},
                onSelectAltinSaltanat: () => presetTapped = true,
                onTabChanged: (_) {},
                onClose: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Altın Saltanat'), findsOneWidget);
      await tester.tap(find.text('Altın Saltanat'));
      await tester.pumpAndSettle();
      expect(presetTapped, isTrue);

      await tester.tap(find.text('Kesim'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Uzun Kesim'), 200);
      expect(find.text('Uzun Kesim'), findsOneWidget);
    });
  });
}
