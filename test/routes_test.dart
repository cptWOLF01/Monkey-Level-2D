import 'dart:io';
import 'dart:math';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:monkey_level/room.dart';

// Each seed describes a short series of ordinary joystick, jump and dash
// inputs. Search is only used when authoring maps. CI replays saved routes.
bool hop(Room r, int seed) {
  final rand = Random(seed);
  final startStage = r.stage;
  final k = r.count;
  final target = r.open
      ? r.floors.firstWhere((f) => f.home == r.exit)
      : r.route[k].floor;
  void step() => r.tick(1 / 120);
  while (r.intro > 0) {
    step();
  }
  final wait = rand.nextInt(k == 0 ? (r.shadow ? 80 : 190) : 32);
  r.aim = Offset.zero;
  r.held = false;
  for (int i = 0; i < wait && r.dead <= 0; i++) {
    step();
  }
  final rise = r.p.dy - target.pos.dy;
  final distance = (r.p.dx - target.pos.dx).abs();
  final twice = r.n >= 3 && (rise > 51 || distance > 131 || rand.nextBool());
  final second = 24 + rand.nextInt(65);
  final run = rand.nextInt(14);
  for (int i = 0; i < run && r.dead <= 0; i++) {
    r.aim = Offset((target.pos.dx - r.p.dx).sign, 0);
    step();
  }
  final dash = r.n >= 7 && rand.nextInt(4) == 0;
  final brake = .085 + rand.nextDouble() * .072;
  final cut = rand.nextBool() ? 200 : rand.nextInt(48) + 12;
  for (int frame = 0; frame < 280 && r.dead <= 0 && !r.won; frame++) {
    final detour = seed >= 1000000 && target.pos.dy - r.p.dy > 40
        ? (seed.isEven ? 1 : -1) * (35 + seed % 29)
        : 0;
    final dx = target.pos.dx + detour - r.p.dx;
    final dir = (dx - r.v.dx * brake).sign;
    r.aim = Offset(dir, 0);
    if (frame == 0 || twice && frame == second) {
      if (rand.nextBool() || rise > 42) {
        r.aim = Offset(dir * sqrt(.5), -sqrt(.5));
      }
      r.jump();
    }
    if (frame == cut) r.held = false;
    if (dash &&
        dx.abs() > 72 &&
        dx.abs() < 91 &&
        r.p.dy < target.pos.dy &&
        r.v.dy > 0) {
      r.rush();
    }
    final wasSwapped = r.swapped;
    step();
    if (r.dead > 0) return false;
    if (r.won || r.stage != startStage || wasSwapped != r.swapped) return true;
    if (r.ground == target && r.count > k) return true;
    if (r.count > k && r.flip > 0) return true;
    if (frame > 14 && r.ground != null && r.ground != target) return false;
  }
  return false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const search = bool.fromEnvironment('SEARCH');
  for (int n = 7; n <= 50; n++) {
    test('Campaign route $n', () async {
      final r = await Room.load(n);
      final file = File('test/routes/$n.json');
      final path = <int>[];
      bool replay() {
        r.reset();
        r.aim = Offset.zero;
        return path.every((s) => hop(r, s));
      }

      if (file.existsSync()) {
        path.addAll((jsonDecode(file.readAsStringSync()) as List).cast<int>());
        if (replay() && r.won) return;
        path.clear();
      }
      expect(search, true, reason: 'Missing or invalid replay for $n');
      final rand = Random(n);
      int best = 0, budget = 2200;
      bool solve() {
        if (r.won) return true;
        best = max(best, path.length);
        final restore = snapshot(r);
        for (int i = 0; i < 85 && budget-- > 0; i++) {
          restore();
          final seed = rand.nextInt(2000000);
          if (!hop(r, seed)) continue;
          path.add(seed);
          if (solve()) return true;
          path.removeLast();
        }
        return false;
      }

      r.reset();
      if (!solve()) fail('Level $n got $best hops');
      expect(replay() && r.won, true);
      file.writeAsStringSync(jsonEncode(path));
    }, timeout: const Timeout(Duration(seconds: 100)));
  }
}

// Only the search uses snapshots. Every saved solution is also replayed
// from spawn without restoring any intermediate state.
void Function() snapshot(Room r) {
  final state = (
    r.p,
    r.v,
    r.aim,
    r.ground,
    r.t,
    r.count,
    r.stage,
    r.jumps,
    r.lastWall,
    r.wall,
    r.face,
    r.intro,
    r.dash,
    r.grace,
    r.buffer,
    r.wallLock,
    r.clock,
    r.flip,
    r.spent,
    r.held,
    r.swapped,
    r.route,
  );
  final shots = [for (final s in r.shots) (s.p, s.v)];
  final trail = r.trail.toList();
  final resets = <void Function()>[];
  for (final f in r.floors) {
    final p = f.pos, t = f.timer, s = f.spikes, v = f.visits;
    resets.add(() {
      f.pos = p;
      f.timer = t;
      f.spikes = s;
      f.visits = v;
    });
  }
  for (final f in r.fruits) {
    final t = f.taken;
    resets.add(() {
      f.taken = t;
    });
  }
  for (final h in r.hazards) {
    final a = h.age;
    resets.add(() {
      h.age = a;
    });
  }
  return () {
    r.p = state.$1;
    r.v = state.$2;
    r.aim = state.$3;
    r.ground = state.$4;
    r.t = state.$5;
    r.count = state.$6;
    r.stage = state.$7;
    r.jumps = state.$8;
    r.lastWall = state.$9;
    r.wall = state.$10;
    r.face = state.$11;
    r.intro = state.$12;
    r.dash = state.$13;
    r.grace = state.$14;
    r.buffer = state.$15;
    r.wallLock = state.$16;
    r.clock = state.$17;
    r.flip = state.$18;
    r.spent = state.$19;
    r.held = state.$20;
    r.swapped = state.$21;
    r.route = state.$22;
    r.dead = 0;
    r.won = false;
    r.trail
      ..clear()
      ..addAll(trail);
    r.shots
      ..clear()
      ..addAll(shots.map((s) => Shot(s.$1, s.$2)));
    r.sparks.clear();
    for (final reset in resets) {
      reset();
    }
  };
}
