import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monkey_level/main.dart';
import 'package:monkey_level/room.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('mobile overlay, simultaneous input, pause, sizes and keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(960, 540);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'sound': false, 'music': false});
    final prefs = await SharedPreferences.getInstance();
    final r = (await tester.runAsync(() => Room.load(1)))!;
    final key = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storage.overrideWithValue(prefs)],
        child: RepaintBoundary(
          key: key,
          child: MaterialApp(home: Play(r)),
        ),
      ),
    );
    for (int i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('PLAY'), findsOneWidget);
    await tester.tap(find.text('SELECT LEVEL'));
    await tester.pump();
    final first = find.text('01');
    final start = tester.getCenter(first);
    await tester.dragFrom(const Offset(600, 270), const Offset(-220, 0));
    await tester.pump();
    expect(tester.getCenter(first).dx, lessThan(start.dx - 100));
    await tester.dragFrom(const Offset(250, 270), const Offset(360, 0));
    await tester.pump(const Duration(milliseconds: 700));
    for (int world = 0; world < 5; world++) {
      if (const bool.fromEnvironment('CAPTURE')) {
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final pic = await boundary.toImage();
          final data = await pic.toByteData(format: ui.ImageByteFormat.png);
          await File('build/trail$world.png')
              .writeAsBytes(data!.buffer.asUint8List());
          pic.dispose();
        });
      }
      for (int index = 1; index <= 10; index++) {
        final level = world * 10 + index;
        final target = find.ancestor(
          of: find.text(level.toString().padLeft(2, '0')),
          matching: find.byType(FilledButton),
        );
        expect(
          tester.widget<FilledButton>(target).enabled,
          playtest || level == 1,
        );
      }
      if (world < 4) {
        await tester.tap(find.byTooltip('Next world'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();
        expect(find.text(worlds[world + 1]), findsOneWidget);
        await tester.pump();
      }
    }
    await tester.tap(find.text('Back'));
    await tester.pump();
    expect(prefs.getInt('unlocked'), isNull);
    await prefs.setBool(playtest ? 'playtest.clear1' : 'clear1', true);
    await tester.tap(find.text('SELECT LEVEL'));
    await tester.pump();
    expect(find.text(' 1/50'), findsOneWidget);
    await tester.tap(find.text('Back'));
    await tester.pump();
    await tester.tap(find.text('CHARACTER'));
    await tester.pump();
    await tester.tap(find.text('Gorilla'));
    await tester.pump();
    await tester.tap(find.text('Crown'));
    await tester.pump();
    expect(prefs.getInt('hero'), 1);
    expect(prefs.getBool('hero.1.wearCrown'), true);
    await tester.ensureVisible(find.text('Back'));
    await tester.pump();
    await tester.tap(find.text('Back'));
    await tester.pump();
    await tester.tap(find.text('PLAY'));
    await tester.pump();
    if (const bool.fromEnvironment('CAPTURE')) {
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final pic = await boundary.toImage();
        final data = await pic.toByteData(format: ui.ImageByteFormat.png);
        await File('build/level1.png').writeAsBytes(data!.buffer.asUint8List());
      });
    }
    final stick = await tester.startGesture(const Offset(145, 405));
    await tester.pump();
    expect(r.aim.dx, greaterThan(.6));
    expect(r.aim.dy, lessThan(-.6));
    final action = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.arrow_upward_rounded)),
    );
    expect(r.v.dy, lessThan(0));
    expect(r.v.dx, greaterThan(0));
    await action.up();
    await stick.up();
    await tester.pump();
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);
    await tester.tap(find.byTooltip('Mute').last);
    await tester.pump();
    expect(prefs.getBool('muted'), true);
    await tester.tap(find.text('Controls'));
    await tester.pump();
    expect(find.text('Medium'), findsNWidgets(3));
    await tester.ensureVisible(find.text('Back'));
    await tester.pump();
    await tester.tap(find.text('Back'));
    await tester.pump();
    await tester.tap(find.text('Restart'));
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    expect(r.v.dx, greaterThan(0));
    expect(r.v.dy, lessThan(0));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
