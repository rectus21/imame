import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tesbih_3d/l10n/app_strings.dart';
import 'package:tesbih_3d/models/engraving_config.dart';
import 'package:tesbih_3d/models/favorite_design.dart';
import 'package:tesbih_3d/models/tesbih_theme.dart';
import 'package:tesbih_3d/services/storage_service.dart';
import 'package:tesbih_3d/widgets/imame_toast.dart';
import 'package:tesbih_3d/widgets/studio_rail.dart';

FavoriteDesign fav(
  String id, {
  String themeId = 'oltu',
  BeadCutStyle cut = BeadCutStyle.arpa,
  int mode = 33,
  String? name,
}) =>
    FavoriteDesign(
      id: id,
      name: name ?? 'Fav $id',
      themeId: themeId,
      beadMode: mode,
      cut: cut,
      beadSize: BeadSizeOption.medium,
      cordColor: CordColorOption.auto,
      inlay: false,
      imameShape: ImameShape.classic,
      metal: EngravingMetal.gold24k,
      tasselStyle: TasselStyle.silk,
      tasselTip: TasselTip.drop,
      backdrop: StudioBackdrop.velvet,
      atmosphere: StudioAtmosphere.museum,
    );

TesbihSavedState stateWith(List<FavoriteDesign> favs) => TesbihSavedState(
      themeId: 'oltu',
      dhikrId: 'salavat',
      beadMode: 33,
      beadCount: 1,
      roundCount: 0,
      lifetimeCount: 1,
      soundEnabled: true,
      hapticsEnabled: true,
      tapToCountEnabled: true,
      patinaEnabled: true,
      tasselStyle: TasselStyle.silverKazaz,
      tasselTip: TasselTip.drop,
      language: AppLanguage.tr,
      engraving: EngravingConfig.initial,
      customDhikrs: const [],
      atmosphere: StudioAtmosphere.museum,
      backdrop: StudioBackdrop.velvet,
      cordColor: CordColorOption.auto,
      cutStyle: BeadCutStyle.auto,
      inlayEnabled: false,
      zenModeEnabled: true,
      tiltLightEnabled: true,
      volumeKeyCountEnabled: true,
      dailyCounts: const {},
      favorites: favs,
    );

void main() {
  group('FavoriteDesigns list operations', () {
    test('add, dedupe by look, limit', () {
      var list = <FavoriteDesign>[];
      var (next, r) = FavoriteDesigns.add(list, fav('a'));
      expect(r, FavoriteAddResult.added);
      list = next;
      // Same look, different id and name: duplicate.
      (next, r) = FavoriteDesigns.add(list, fav('b', name: 'Other'));
      expect(r, FavoriteAddResult.duplicate);
      expect(next.length, 1);
      // Different stone is a new favorite.
      (next, r) = FavoriteDesigns.add(list, fav('c', themeId: 'lapis'));
      expect(r, FavoriteAddResult.added);

      final filler = <FavoriteDesign>[];
      var k = 0;
      for (final t in TesbihTheme.all) {
        for (final c in BeadCutStyle.values) {
          if (filler.length == FavoriteDesigns.maxCount) break;
          filler.add(fav('f${k++}', themeId: t.id, cut: c));
        }
      }
      expect(filler.length, FavoriteDesigns.maxCount);
      final (same, r2) =
          FavoriteDesigns.add(filler, fav('new', themeId: 'oltu', mode: 99));
      expect(r2, FavoriteAddResult.full);
      expect(same.length, FavoriteDesigns.maxCount);
    });

    test('remove deletes by id', () {
      final list = [fav('a'), fav('b', themeId: 'lapis')];
      expect(FavoriteDesigns.remove(list, 'a').map((e) => e.id), ['b']);
      expect(FavoriteDesigns.remove(list, 'zzz').length, 2);
    });

    test('rename trims, caps length, empty keeps the old name', () {
      final list = [fav('a', name: 'Oltu · Arpa')];
      expect(
          FavoriteDesigns.rename(list, 'a', '  Sabah   tesbihim ').first.name,
          'Sabah tesbihim');
      final long = FavoriteDesigns.rename(list, 'a', 'x' * 60).first.name;
      expect(long.length, FavoriteDesigns.maxNameLength);
      expect(FavoriteDesigns.rename(list, 'a', '   ').first.name,
          'Oltu · Arpa');
      expect(FavoriteDesigns.cleanName('', 'Varsayılan'), 'Varsayılan');
    });

    test('default name is stone + resolved cut', () {
      expect(FavoriteDesign.defaultName('oltu', BeadCutStyle.arpa, AppLanguage.tr),
          'Erzurum Oltu Taşı · Arpa');
      expect(FavoriteDesign.defaultName('oltu', BeadCutStyle.auto, AppLanguage.tr),
          endsWith('Fıçı'));
    });
  });

  group('Favorites persistence and backup', () {
    test('storage save / load round-trip', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.saveFavorites([fav('a'), fav('b', themeId: 'lapis', mode: 99)]);
      final loaded = (await storage.load()).favorites;
      expect(loaded.map((e) => e.id), ['a', 'b']);
      expect(loaded[1].themeId, 'lapis');
      expect(loaded[1].beadMode, 99);
    });

    test('backup round-trip keeps favorites', () {
      final raw = StorageService.parseBackupJson(json.encode(
          stateWith([fav('a', name: 'Benim'), fav('b', themeId: 'yesim')])
              .toBackupJson()));
      expect(raw.favorites.length, 2);
      expect(raw.favorites.first.name, 'Benim');
      expect(raw.favorites.last.themeId, 'yesim');
    });

    test('old backup without favorites imports as empty', () {
      final parsed = StorageService.parseBackupJson(
          '{"app":"imame","schemaVersion":1,"lifetimeCount":4}');
      expect(parsed.favorites, isEmpty);
    });


    test('garbage favorites entries are skipped', () {
      final parsed = StorageService.parseBackupJson(
          '{"app":"imame","lifetimeCount":1,"favorites":[7,'
          '{"id":"","themeId":"oltu"},{"id":"ok","themeId":"nope"}]}');
      expect(parsed.favorites.length, 1);
      expect(parsed.favorites.first.id, 'ok');
    });

    test('export then import restores favorites', () async {
      SharedPreferences.setMockInitialValues({});
      final a = StorageService();
      await a.saveFavorites([fav('a')]);
      final exported = await a.exportBackupJson();
      SharedPreferences.setMockInitialValues({});
      final b = StorageService();
      await b.importBackupJson(exported);
      expect((await b.load()).favorites.map((e) => e.id), ['a']);
    });
  });

  group('Favorites row in the Atölye sheet', () {
    Widget host({
      List<FavoriteDesign> favorites = const [],
      ValueChanged<List<FavoriteDesign>>? onChanged,
      ValueChanged<FavoriteDesign>? onApply,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: StudioRail(
              layout: StudioRailLayout.sheet,
              width: 375,
              strings: const AppStrings(AppLanguage.tr),
              currentTheme: TesbihTheme.byId('oltu'),
              beadMode: 33,
              tasselStyle: TasselStyle.silk,
              tasselTip: TasselTip.drop,
              atmosphere: StudioAtmosphere.museum,
              backdrop: StudioBackdrop.velvet,
              cordColor: CordColorOption.auto,
              cutStyle: BeadCutStyle.arpa,
              inlayEnabled: false,
              favorites: favorites,
              onFavoritesChanged: onChanged,
              onApplyFavorite: onApply,
              onSelectTheme: (_) {},
              onSelectBeadMode: (_) {},
              onSelectTassel: (_, _) {},
              onSelectCraftVisuals: (_, _, _, _, _) {},
              onTabChanged: (_) {},
              onClose: () {},
            ),
          ),
        ),
      );
    }

    void phone(WidgetTester tester) {
      tester.view.physicalSize = const Size(375, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      addTearDown(() => ImameToast.dismiss(immediate: true));
    }

    testWidgets('empty state, add with a custom name', (tester) async {
      phone(tester);
      List<FavoriteDesign>? saved;
      await tester.pumpWidget(host(onChanged: (l) => saved = l));
      await tester.pumpAndSettle();
      expect(find.text('Favorilerim'), findsOneWidget);
      expect(find.text('Favorilere ekle'), findsOneWidget);
      expect(find.text('Beğendiğin tasarımı kaydet'), findsOneWidget);

      await tester.tap(find.text('Favorilere ekle'));
      await tester.pumpAndSettle();
      expect(find.text('Favoriye ad ver'), findsOneWidget);
      // Prefilled with the default "stone · cut" name.
      expect(find.text('Erzurum Oltu Taşı · Arpa'), findsOneWidget);
      await tester.enterText(
          find.byKey(const ValueKey('favorite-name-field')), 'Sabah');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(saved!.length, 1);
      expect(saved!.first.name, 'Sabah');
      expect(find.text('Sabah'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });

    testWidgets('empty name falls back to the default', (tester) async {
      phone(tester);
      List<FavoriteDesign>? saved;
      await tester.pumpWidget(host(onChanged: (l) => saved = l));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Favorilere ekle'));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const ValueKey('favorite-name-field')), '   ');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(saved!.single.name, 'Erzurum Oltu Taşı · Arpa');
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });

    testWidgets('tap applies, menu renames, menu removes with confirmation',
        (tester) async {
      phone(tester);
      List<FavoriteDesign>? saved;
      FavoriteDesign? applied;
      final f = fav('a', themeId: 'lapis', name: 'Mavi');
      await tester.pumpWidget(host(
          favorites: [f],
          onChanged: (l) => saved = l,
          onApply: (x) => applied = x));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mavi'));
      await tester.pumpAndSettle();
      expect(applied?.id, 'a');

      // Rename through the visible menu button.
      await tester.tap(find.byKey(const ValueKey('favorite-menu-a')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yeniden adlandır'));
      await tester.pumpAndSettle();
      await tester.enterText(
          find.byKey(const ValueKey('favorite-name-field')), 'Lacivert');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(saved!.single.name, 'Lacivert');
      expect(find.text('Lacivert'), findsOneWidget);

      // Remove asks first; cancelling keeps it.
      await tester.tap(find.byKey(const ValueKey('favorite-menu-a')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Favoriden çıkar'));
      await tester.pumpAndSettle();
      expect(find.text('Favoriden çıkarılsın mı?'), findsOneWidget);
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(saved!.length, 1);

      // Long-press opens the same menu; confirming removes.
      await tester.longPress(find.text('Lacivert'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Favoriden çıkar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Çıkar'));
      await tester.pumpAndSettle();
      expect(saved, isEmpty);
      expect(find.text('Lacivert'), findsNothing);
    });
  });
}
