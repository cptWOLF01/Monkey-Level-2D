import 'package:flutter_test/flutter_test.dart';
import 'package:monkey_level/room.dart';

void advance(Room r, int steps) {
  for (int i = 0; i < steps; i++) {
    r.tick(1 / 120);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('factory vents and nightmare patrols cover their chapters', () async {
    for (int i = 0; i < 10; i++) {
      final factory = await Room.load(21 + i);
      final vent = factory.hazards.firstWhere((h) => h.kind == 'lava');
      final cold = (3.6 - vent.heat(0)) + .1;
      expect(vent.molten(cold), false);
      expect(vent.molten(cold + 2), true);
      final nightmare = await Room.load(41 + i);
      final ghost = nightmare.hazards.firstWhere((h) => h.kind == 'ghost');
      expect(ghost.center(0), isNot(ghost.center(.5)));
      nightmare.intro = 0;
      nightmare.p = ghost.center(0) + const Offset(0, 8);
      advance(nightmare, 1);
      expect(nightmare.dead, greaterThan(0));
    }
  });
  test(
    'all 50 Tiled rooms load and have ordered, accessible fruit anchors',
    () async {
      for (int n = 1; n <= 50; n++) {
        final r = await Room.load(n);
        expect(
          r.route.map((f) => f.order),
          List.generate(r.route.length, (i) => i),
        );
        expect(r.route.length, inInclusiveRange(3, 8));
        expect(r.floors.first.home, r.start);
        expect(r.floors.any((l) => l.home == r.end), true);
        for (final f in r.route) {
          expect(f.floor.type, isNot('spikes'));
        }
        advance(r, 30);
        expect(r.dead, 0);
      }
    },
  );
  test('air dash consumes every jump until actual landing', () async {
    final r = await Room.load(7)
      ..intro = 0;
    r.jump();
    advance(r, 10);
    r.aim = const Offset(1, 0);
    r.rush();
    expect(r.spent, true);
    final v = r.v;
    r.jump();
    r.rush();
    expect(r.v, v);
    advance(r, 20);
    r.wall = 1;
    r.jump();
    expect(r.buffer, lessThanOrEqualTo(0));
    expect(r.spent, true);
    r.p = r.start - const Offset(0, 1);
    r.v = const Offset(0, 150);
    advance(r, 2);
    expect(r.spent, false);
    r.jump();
    expect(r.v.dy, lessThan(0));
  });
  test(
    'second jump redirects and third is blocked, dash still works',
    () async {
      final r = await Room.load(8);
      r.aim = const Offset(.707, -.707);
      r.jump();
      expect(r.v.dx, greaterThan(0));
      advance(r, 10);
      r.aim = const Offset(-.707, -.707);
      r.jump();
      expect(r.v.dx, lessThan(0));
      advance(r, 3);
      final v = r.v;
      r.jump();
      expect(r.v, v);
      r.rush();
      expect(r.spent, true);
    },
  );
  test(
    'early levels lock skills and respawn clears all transient state',
    () async {
      final r = await Room.load(1);
      r.jump();
      advance(r, 10);
      final v = r.v;
      r.jump();
      r.rush();
      expect(r.v, v);
      r.route.first.taken = true;
      r.count = 1;
      r.die('test');
      advance(r, 49);
      expect(r.p, r.start);
      expect(r.count, 0);
      expect(r.route.first.taken, false);
    },
  );
  test('wrong order kills, correct route and door clear the room', () async {
    final r = await Room.load(4)
      ..intro = 0;
    r.p = r.route.last.floor.pos;
    r.tick(1 / 120);
    expect(r.dead, greaterThan(0));
    r.reset();
    r.intro = 0;
    for (final f in r.route) {
      r.p = f.floor.pos;
      r.tick(1 / 120);
    }
    expect(r.open, true);
    r.p = r.exit;
    r.tick(1 / 120);
    expect(r.won, true);
  });
  test('all programmed sequences and multi-stage exits resolve at their anchors', () async {
    for (int n = 1; n <= 50; n++) {
      final r = await Room.load(n);
      // Isolate the sequence and door state machines from movement and timing.
      for (
        int i = 0;
        i <
            (n == 50
                ? 5
                : n == 49
                ? 2
                : 1);
        i++
      ) {
        r.intro = 0;
        r.tick(1 / 120); // Initialize moving platforms before sampling anchors.
        for (final f in r.route) {
          r.ground = f.floor;
          r.p = f.floor.pos;
          r.v = Offset.zero;
          r.tick(1 / 120);
          expect(f.taken, true, reason: 'room $n step ${f.order}');
        }
        expect(r.open, true, reason: 'room $n');
        r.p = r.exit;
        r.tick(1 / 120);
        if (r.trick) {
          r.p = r.exit;
          r.tick(1 / 120);
        }
      }
      expect(r.won, true, reason: 'room $n');
    }
  });
  test('ground dash locks jump, wall contact cannot refresh dash', () async {
    final r = await Room.load(7)
      ..intro = 0;
    r.aim = const Offset(-.707, -.707);
    r.rush();
    r.jump();
    expect(r.spent, true);
    expect(r.buffer, 0);
    advance(r, 24);
    r.wall = -1;
    r.jump();
    expect(r.spent, true);
    expect(r.buffer, 0);
  });
}
