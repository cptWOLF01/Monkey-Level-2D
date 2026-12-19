import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:monkey_level/room.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (int n = 1; n <= 6; n++) {
    test('Level $n can be cleared with joystick and jump input', () async {
      final r = await Room.load(n, preview: false);
      for (final floor in r.floors) {
        final surface = floor.tiles.where((t) => t.target.top == floor.home.dy);
        final width = surface.fold<double>(0, (w, t) => w + t.target.width);
        expect(width, floor.width);
        expect(surface.first.target.left, floor.home.dx - floor.width / 2);
        for (final tile in floor.tiles) {
          expect(tile.source.right, lessThanOrEqualTo(352));
          expect(tile.source.bottom, lessThanOrEqualTo(176));
        }
      }
      final rand = Random(n);
      int best = 0;
      for (int trial = 0; trial < 12000; trial++) {
        r.reset();
        r.aim = Offset.zero;
        void step() => r.tick(1 / 120);
        while (r.intro > 0) {
          step();
        }
        final delay = rand.nextInt(210);
        for (int i = 0; i < delay && r.dead <= 0; i++) {
          step();
        }
        for (int k = 0; k <= r.route.length && r.dead <= 0; k++) {
          final target = k == r.route.length
              ? r.floors.firstWhere((f) => f.home == r.end)
              : r.route[k].floor;
          final wait = rand.nextInt(30);
          r.aim = Offset.zero;
          r.held = false;
          for (int i = 0; i < wait && r.dead <= 0; i++) {
            step();
          }
          final rise = r.p.dy - target.pos.dy;
          final distance = (r.p.dx - target.pos.dx).abs();
          final twice =
              n >= 3 && (rise > 51 || distance > 131 || rand.nextBool());
          final second = 25 + rand.nextInt(64);
          final run = rand.nextInt(11);
          for (int i = 0; i < run && r.dead <= 0; i++) {
            r.aim = Offset((target.pos.dx - r.p.dx).sign, 0);
            step();
          }
          for (int frame = 0; frame < 270 && r.dead <= 0 && !r.won; frame++) {
            final dx = target.pos.dx - r.p.dx;
            final dir = (dx - r.v.dx * .114).sign;
            r.aim = Offset(dir, 0);
            if (frame == 0 || twice && frame == second) {
              if (rand.nextBool() || rise > 42) {
                r.aim = Offset(dir * .707, -.707);
              }
              r.jump();
            }
            step();
            if (r.ground == target && (r.count > k || r.won)) break;
            if (frame > 10 && r.ground != null && r.ground != target) break;
          }
          best = max(best, r.count);
          if (!r.won && (r.ground != target || r.count <= k)) break;
        }
        if (r.won) return;
      }
      fail('Best route reached $best fruits');
    }, timeout: const Timeout(Duration(seconds: 60)));
  }
}
