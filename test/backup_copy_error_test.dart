import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tesbih_3d/l10n/app_strings.dart';
import 'package:tesbih_3d/models/tesbih_theme.dart';
import 'package:tesbih_3d/widgets/settings_sheet.dart';

void main() {
  const tr = AppStrings(AppLanguage.tr);

  Future<List<String>> pump(
    WidgetTester tester, {
    required Future<String> Function() exporter,
    required Future<bool> Function(String) importer,
  }) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final feedback = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SettingsSheet(
          strings: tr,
          theme: TesbihTheme.byId('oltu'),
          soundEnabled: true,
          hapticsEnabled: true,
          tapToCountEnabled: true,
          patinaEnabled: true,
          zenModeEnabled: true,
          tiltLightEnabled: true,
          volumeKeyCountEnabled: true,
          lifetimeCount: 0,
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
          onExportBackup: exporter,
          onImportBackup: importer,
          onBackupFeedback: (m, {isError = false}) => feedback.add(m),
        ),
      ),
    ));
    await tester.pump();
    return feedback;
  }

  testWidgets('copy failure does not claim the JSON was invalid',
      (tester) async {
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        throw PlatformException(code: 'denied');
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    final feedback = await pump(
      tester,
      exporter: () async => '{}',
      importer: (_) async => true,
    );
    await tester.ensureVisible(find.text(tr.backupCopyBtn));
    await tester.tap(find.text(tr.backupCopyBtn));
    await tester.pump();
    await tester.pump();
    expect(feedback, [tr.backupCopyErrorMsg]);
    expect(tr.backupCopyErrorMsg, isNot(tr.backupErrorMsg));
    expect(tr.backupCopyErrorMsg, isNot(contains('JSON yedeği.')));
    expect(find.text(tr.backupCopyErrorMsg), findsOneWidget);
  });

  testWidgets('invalid restore keeps the invalid-JSON message',
      (tester) async {
    final feedback = await pump(
      tester,
      exporter: () async => '{}',
      importer: (_) async => false,
    );
    await tester.ensureVisible(find.text(tr.backupRestoreBtn));
    await tester.tap(find.text(tr.backupRestoreBtn));
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, 'garbage');
    await tester.tap(find.text(tr.backupApplyBtn));
    await tester.pump();
    await tester.pump();
    expect(feedback, [tr.backupErrorMsg]);
  });
}
