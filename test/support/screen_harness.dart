import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tesbih_3d/screens/tesbih_screen.dart';
import 'package:tesbih_3d/widgets/studio_rail.dart';

/// Pumps the real [TesbihScreen] in a test with platform channels stubbed.
///
/// Shader paint errors and missing-plugin errors (audio, sensors) are expected
/// in the headless test environment and filtered out; everything else still
/// fails the test.
class ScreenHarness {
  ScreenHarness(this.tester);

  final WidgetTester tester;
  FlutterExceptionHandler? _oldHandler;

  /// Home screen widget channel mock: queue of values returned by
  /// `consumePendingDelta` / `claimPendingDelta`.
  final List<MethodCall> widgetCalls = [];

  /// Replaces the default (no-op) native home widget channel behaviour.
  Future<Object?> Function(MethodCall call)? widgetHandler;

  Future<void> boot({
    Map<String, Object> prefs = const {},
    Size size = const Size(390, 844),
    bool settleAfter = true,
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    await tester.binding.setSurfaceSize(size);
    _oldHandler = FlutterError.onError;
    FlutterError.onError = (details) {
      final text = details.exceptionAsString();
      if (text.contains('MissingPluginException') ||
          text.contains('FragmentShader') ||
          text.contains('missing sampler')) {
        return;
      }
      _oldHandler?.call(details);
    };
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.rectus.tesbih_3d/home_widget'),
      (call) async {
        widgetCalls.add(call);
        return widgetHandler?.call(call);
      },
    );
    final messenger = tester.binding.defaultBinaryMessenger;
    for (final name in const [
      'dev.fluttercommunity.plus/sensors/method',
      'xyz.luan/audioplayers',
      'xyz.luan/audioplayers.global',
    ]) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
    for (final name in const [
      'dev.fluttercommunity.plus/sensors/accelerometer',
      'xyz.luan/audioplayers.global/events',
    ]) {
      messenger.setMockStreamHandler(
        EventChannel(name),
        MockStreamHandler.inline(onListen: (_, _) {}),
      );
    }
    await tester.pumpWidget(const MaterialApp(home: TesbihScreen()));
    if (settleAfter) {
      await settle();
    } else {
      await tester.pump();
    }
  }

  /// Lets real async work (prefs, asset loads) finish, then pumps frames.
  Future<void> settle([int rounds = 25]) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 40));
    }
    _drainExpected();
  }

  void _drainExpected() {
    Object? e;
    do {
      e = tester.takeException();
    } while (e != null);
  }

  Future<void> tapCanvas() async {
    await tester.tapAt(const Offset(195, 400));
    await settle(3);
  }

  /// Scrolls the open Atölye sheet until [target] is on screen.
  Future<void> scrollTo(Finder target) async {
    final scrollables = find.descendant(
      of: find.byType(StudioRail),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      target,
      120,
      scrollable: scrollables.first,
      maxScrolls: 80,
    );
    await settle(3);
  }

  Future<void> dispose() async {
    FlutterError.onError = _oldHandler;
    await tester.binding.setSurfaceSize(null);
  }
}

/// Count currently shown in the Nefes ring ("/ 33" sits right below it).
int shownCount(WidgetTester tester) {
  final texts = tester.widgetList<Text>(find.byType(Text)).toList();
  for (var i = 0; i < texts.length - 1; i++) {
    final next = texts[i + 1].data;
    if (next != null && RegExp(r'^/ \d+$').hasMatch(next)) {
      return int.tryParse(texts[i].data ?? '') ?? -1;
    }
  }
  return -1;
}

/// `testWidgets` that always restores the error handler, even on failure.
void screenTest(
  String description,
  Future<void> Function(WidgetTester tester, ScreenHarness h) body,
) {
  testWidgets(description, (tester) async {
    final h = ScreenHarness(tester);
    try {
      await body(tester, h);
    } finally {
      await h.dispose();
    }
  });
}
