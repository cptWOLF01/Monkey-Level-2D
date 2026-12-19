import 'dart:math';

import 'package:flame_tiled/flame_tiled.dart';
import 'package:flutter/services.dart';

const titles = [
  'First Banana',
  'Watch Your Step',
  'Hungry Monkey',
  'Remember Me',
  'Trust Issues',
  'Not That Banana',
  'Run Monkey Run',
  'Backwards Brain',
  'Catch Me',
  'Jungle Betrayal',
  'Ancient Secrets',
  'Where Did It Go?',
  'Monkey See',
  'Wrong Way',
  'Friendly Fire',
  'Floor Is a Lie',
  'Listen Carefully',
  'Upside Down',
  'One Must Fall',
  'Temple Escape',
  'Too Hot',
  'Factory Reset',
  'Don’t Blink',
  'Evil Twin',
  'Colour Crisis',
  'Think Fast',
  'Bullet Delivery',
  'No Safe Ground',
  'Domino Effect',
  'Meltdown',
  'Slippery Business',
  'Frozen Memories',
  'Mirror Mirror',
  'Cold Betrayal',
  'Ice Breaker',
  'Polar Opposite',
  'Snow Blind',
  'Frozen Clock',
  'Perfect Timing',
  'Absolute Zero',
  'Welcome Back',
  'Trust Nobody',
  'Déjà Vu',
  'The Floor Remembers',
  'Double Trouble',
  'Controlled Chaos',
  'Forget Everything',
  'Almost There',
  'Last Chance',
  'One Last Banana',
];
const worlds = [
  'Jungle of Lies',
  'Cursed Temple',
  'Lava Factory',
  'Frozen Madness',
  'Monkey’s Nightmare',
];

const sample = bool.fromEnvironment('SAMPLE');

class Hazard {
  static const warning = .48;
  Hazard(this.kind, this.origin, this.radius);
  final String kind;
  final Offset origin;
  final double radius;
  double age = -1;
  double heat(double time) => (time + origin.dx * .013) % 3.6;
  bool molten(double time) => heat(time) >= 1.9;
  Offset center(double time) {
    final phase = time * 2.20 + origin.dx * .1;
    if (kind == 'ghost') {
      return origin + Offset(sin(phase * .72) * radius, sin(phase * 1.44) * 14);
    }
    if (kind == 'lava') return origin;
    if (kind == 'ball') return origin + Offset.fromDirection(phase, radius);
    if (kind == 'saw') return origin + Offset(sin(phase) * radius, 0);
    final travel = min(
      1.0,
      min((age - warning) * 4, (1.7 - age) * 2),
    ).clamp(0.0, 1.0);
    return Offset(origin.dx, 35 + (origin.dy - 47) * travel);
  }
}

class Ledge {
  static const spikeWarning = .54;
  final tiles = <({Rect source, Rect target})>[];
  Ledge(this.type, this.home, this.width);
  final String type;
  final Offset home;
  final double width;
  late Offset pos = home;
  double timer = 0;
  int visits = 0;
  double spikes = 0;
  bool get missing => timer < 0;
}

class Fruit {
  Fruit(this.floor, this.order, this.id);
  final Ledge floor;
  final int order, id;
  bool taken = false;
  Offset get pos => floor.pos - const Offset(0, 12);
}

class Shot {
  double age = 0;
  Shot(this.p, this.v);
  Offset p;
  final Offset v;
}

class Room {
  Room(this.n, this.floors, this.fruits, this.bots, this.start, this.end) {
    reset();
  }
  static Future<Room> load(int n, {bool preview = sample}) async {
    final xml = await rootBundle.loadString(
      'assets/${preview && n <= 6 ? 'sample' : 'maps'}/$n.tmx',
    );
    return parse(n, xml);
  }

  static Future<Room> parse(int n, String xml) async {
    final hazards = <Hazard>[];
    final map = await TiledMap.fromString(xml, (key) => throw StateError(key));
    final floors = <Ledge>[], fruits = <Fruit>[], bots = <Offset>[];
    late Offset start, end;
    final layers = map.layers.whereType<ObjectGroup>();
    final byId = <int, Ledge>{};
    for (final obj
        in layers.singleWhere((layer) => layer.name == 'Room').objects) {
      final name = obj.name, p = Offset(obj.x, obj.y);
      if (['ball', 'saw', 'press', 'ghost', 'lava'].contains(name)) {
        hazards.add(Hazard(name, p, obj.width));
      } else if (name == 'start') {
        start = p;
      } else if (name == 'exit') {
        end = p;
      } else if (name == 'bot') {
        bots.add(p);
      } else if (name.startsWith('fruit') || name.startsWith('fake')) {
        final fake = name.startsWith('fake');
        final index = int.parse(name.substring(fake ? 4 : 5));
        fruits.add(
          Fruit(
            floors.last,
            fake ? -1 : index,
            fake ? (index + 2) % 8 : (index * 3 + n) % 8,
          ),
        );
      } else {
        floors.add(Ledge(name, p + Offset(obj.width / 2, 0), obj.width));
        byId[obj.id] = floors.last;
      }
    }
    for (final layer in layers.where((l) => l.name == 'Terrain')) {
      for (final tile in layer.objects) {
        final floor = byId[int.parse(tile.name.substring('ledge-'.length))]!;
        final index = tile.gid! - 1;
        floor.tiles.add((
          source: Rect.fromLTWH(
            (index % 22) * 16.0,
            (index ~/ 22) * 16.0,
            16,
            16,
          ),
          target: Rect.fromLTWH(
            tile.x,
            tile.y - tile.height,
            tile.width,
            tile.height,
          ),
        ));
      }
    }
    return Room(n, floors, fruits, bots, start, end)..hazards.addAll(hazards);
  }

  final hazards = <Hazard>[];

  final int n;
  final List<Ledge> floors;
  final List<Fruit> fruits;
  final List<Offset> bots;
  final Offset start, end;
  final shots = <Shot>[], trail = <Offset>[];
  final sparks = <Shot>[];
  late List<Fruit> route;
  void Function(int code)? sound;
  Offset aim = Offset.zero, p = Offset.zero, v = Offset.zero;
  int count = 0, stage = 1, jumps = 0, lastWall = 0, wall = 0, face = 1;
  double t = 0,
      intro = 0,
      dead = 0,
      dash = 0,
      grace = 0,
      buffer = 0,
      wallLock = 0,
      clock = 0,
      flip = 0;
  bool spent = false, won = false, held = false;
  Ledge? ground;
  String reason = '';
  bool get free => [1, 2, 18, 31].contains(n);
  bool get reverse => [8, 14, 27, 33, 43].contains(n);
  bool get memory => [4, 10, 12, 17, 20, 23, 30, 32, 40, 47, 50].contains(n);
  bool get bubble => [3, 7, 13, 26, 43].contains(n);
  bool get hidden => [12, 32, 47].contains(n);
  bool get shadow => [13, 24, 33, 40, 45].contains(n);
  bool get timed => [9, 21, 26, 30, 38, 48].contains(n);
  bool get icy => n >= 31 && n <= 40;
  bool get ready => !won && dead <= 0 && intro <= 0;
  bool get open => count == route.length;
  bool get trick => [10, 17, 42, 50].contains(n);
  Offset get exit => swapped ? start : end;
  bool swapped = false;
  int get flash => route.length - (intro / .55).ceil();
  String get rule => free
      ? 'ANY ORDER'
      : reverse
      ? 'READ BACKWARDS'
      : memory
      ? 'WATCH THE FLASHES'
      : bubble
      ? 'REMEMBER THE ORDER'
      : timed
      ? 'BEAT THE CLOCK'
      : 'FOLLOW THE RUNES';
  void reset({bool next = false}) {
    if (!next) stage = 1;
    for (final h in hazards) {
      h.age = -1;
    }
    for (final f in floors) {
      f.pos = f.home;
      f.timer = 0;
      f.visits = 0;
      f.spikes = 0;
    }
    for (final f in fruits) {
      f.taken = false;
    }
    route = fruits.where((f) => f.order >= 0).toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    if (stage > 1) route = [...route.skip(stage - 1), ...route.take(stage - 1)];
    if (stage == 5) route = route.reversed.toList();
    p = start;
    v = Offset.zero;
    ground = floors.first;
    count = jumps = lastWall = wall = 0;
    face = 1;
    t = dead = dash = grace = buffer = wallLock = flip = 0;
    clock = 7;
    spent = won = held = swapped = false;
    shots.clear();
    trail.clear();
    sparks.clear();
    intro = memory
        ? route.length * .55 + .45
        : bubble
        ? 3
        : 0;
  }

  void die(String why) {
    if (!ready) return;
    dead = .40;
    reason = why;
    sound?.call(9);
    burst(p);
  }

  void burst(Offset at) {
    for (int i = 0; i < 12; i++) {
      sparks.add(Shot(at, Offset.fromDirection(i * pi / 6, 50)));
    }
  }

  void jump() {
    if (!ready || spent) return;
    held = true;
    buffer = .10;
    tryJump();
  }

  void tryJump() {
    if (spent || buffer <= 0) return;
    final onFloor = ground != null || grace > 0;
    final kick = !onFloor && wall != 0 && wall != lastWall && n >= 5;
    if (!onFloor && !kick && (n < 3 || jumps >= 2)) return;
    if (kick) {
      lastWall = wall;
      wallLock = .16;
    }
    jumps = kick
        ? max(1, jumps)
        : onFloor
        ? 1
        : 2;
    final down = aim.dy > .38 && !onFloor && !kick;
    final x = kick ? -wall * 169.0 : aim.dx * 184;
    final y = down
        ? 250.0
        : kick
        ? -288.0
        : aim.dy < -.3
        ? -310.0
        : aim.dx.abs() > .93
        ? -258.0
        : -286.0;
    v = Offset(x, y);
    ground = null;
    grace = buffer = 0;
    sound?.call(8);
  }

  void rush() {
    if (n < 7 || !ready || spent) return;
    spent = true;
    jumps = 2;
    dash = .145;
    buffer = grace = 0;
    ground = null;
    v =
        (aim == Offset.zero ? Offset(face.toDouble(), 0) : aim / aim.distance) *
        460;
    sound?.call(11);
  }

  void tick(double dt) {
    if (won) return;
    for (final s in sparks) {
      s.p += s.v * dt;
      s.age += dt;
    }
    sparks.removeWhere((s) => s.age > .33);
    if (dead > 0) {
      dead -= dt;
      if (dead <= 0) reset();
      return;
    }
    if (intro > 0) {
      final prev = flash;
      intro -= dt;
      if (memory && flash != prev && flash >= 0 && flash < route.length) {
        sound?.call(route[flash].id);
      }
      return;
    }
    t += dt;
    for (final h in hazards) {
      if (h.kind == 'lava') continue;
      if (h.kind == 'press') {
        if (h.age < 0) {
          if ((p.dx - h.origin.dx).abs() > 23 || p.dy < h.origin.dy - 48) {
            continue;
          }
          h.age = 0;
        }
        h.age += dt;
        if (h.age > 1.7) {
          h.age = -1;
          continue;
        }
      }
      final delta = p - const Offset(0, 8) - h.center(t);
      if (h.kind == 'press'
          ? delta.dx.abs() < 16 && delta.dy.abs() < 17
          : delta.distance < 13) {
        die(
          h.kind == 'ghost'
              ? 'Haunted!'
              : h.kind == 'press'
              ? 'Crushed!'
              : h.kind == 'saw'
              ? 'Saw blade'
              : 'Wrecking ball',
        );
        return;
      }
    }
    if (timed && !open && (clock -= dt) <= 0) {
      die('Time ran out');
      return;
    }
    for (final f in floors) {
      final old = f.pos;
      if (f.spikes > 0) {
        f.spikes += dt;
        if (f.spikes > 1.6) f.spikes = 0;
      }
      if (f.type == 'move') {
        f.pos = f.home + Offset(sin(t * 2.3 + f.home.dy) * 14, 0);
      }
      if (f.timer > 0 && (f.timer -= dt) <= 0) {
        f.timer = -1.45;
        if (ground == f) ground = null;
      } else if (f.timer < 0) {
        f.timer = min(0.0, f.timer + dt);
      }
      if (f == ground) p += f.pos - old;
    }
    grace -= dt;
    wallLock -= dt;
    flip -= dt;
    if (buffer > 0) {
      tryJump();
      buffer -= dt;
    }
    if (aim.dx.abs() > .1) face = aim.dx.sign.toInt();
    final rushing = dash > 0;
    if (rushing) {
      dash -= dt;
    } else {
      final target = aim.dx * 165;
      final accel = ground != null ? (icy ? 330 : 1900) : 650;
      final vx = wallLock > 0
          ? v.dx
          : v.dx + (target - v.dx).clamp(-accel * dt, accel * dt);
      v = Offset(
        vx,
        (v.dy +
                (flip > 0
                        ? -550
                        : !held && v.dy < 0
                        ? 930
                        : 620) *
                    dt)
            .clamp(-320.0, wall != 0 && n >= 5 ? 65.0 : 365.0),
      );
    }
    final old = p;
    p += v * dt;
    if (rushing && dash <= 0) v *= .32;
    wall = 0;
    if (p.dx <= 6 || p.dx >= 474) {
      wall = p.dx <= 6 ? -1 : 1;
      p = Offset(p.dx.clamp(6, 474), p.dy);
    }
    if (p.dy < 32) {
      p = Offset(p.dx, 32);
      v = Offset(v.dx, 0);
    }
    final prior = ground;
    ground = null;
    if (n >= 21 && n <= 30) {
      if (p.dy >= 246) {
        die('Lava');
        return;
      }
      for (final h in hazards.where((h) => h.kind == 'lava')) {
        if ((p.dx - h.origin.dx).abs() > 17) continue;
        final depth = p.dy - h.origin.dy;
        if (h.molten(t) && depth >= -7 && depth < 22) {
          die('Molten block');
          return;
        }
      }
    }
    for (final f in floors) {
      if (f.missing) continue;
      final dx = p.dx - f.pos.dx, dy = p.dy - f.pos.dy;
      if (dx.abs() > f.width / 2 + 3) continue;
      if ((f.type == 'spikes' || f.spikes > Ledge.spikeWarning) &&
          dy >= -9 &&
          dy < 8) {
        die('Spikes');
        return;
      }
      if (v.dy >= 0 && old.dy <= f.pos.dy + .01 && dy >= 0) {
        ground = f;
        p = Offset(p.dx, f.pos.dy);
        v = Offset(v.dx, 0);
        break;
      }
    }
    if (ground != null) {
      final f = ground!;
      if (prior != f) {
        f.visits++;
        if (n == 44 && f.visits > 1 && f != floors.first) {
          die('Second visit');
          return;
        }
        if (f.type == 'crumble') f.timer = hazards.isEmpty ? .43 : .54;
        if (f.type == 'spring') f.timer = .68;
      }
      if (!rushing || v.dx.abs() < 1 && dash <= 0) {
        jumps = lastWall = 0;
        spent = false;
        grace = .08;
      }
    } else if (prior != null) {
      jumps = max(1, jumps);
    }
    if (p.dy > 260) {
      die('Mind the gap');
      return;
    }
    for (final f in fruits) {
      if (f.taken ||
          f.floor.missing ||
          (f.pos - (p - const Offset(0, 7))).distance > 11) {
        continue;
      }
      if (f.order < 0 || !free && route[count] != f) {
        die(f.order < 0 ? 'Decoy!' : 'Wrong fruit');
        return;
      }
      f.taken = true;
      if (f.floor.type == 'pop') f.floor.spikes = .001;
      if (hazards.isNotEmpty && n >= 3 && count == 0) floors.first.timer = .55;
      count++;
      clock = 6;
      sound?.call(f.id);
      burst(f.pos);
      if ([17, 18, 20, 28, 36, 43, 50].contains(n) && count.isEven) {
        flip = .36;
        ground = null;
      }
      if ([15, 22, 27, 39].contains(n)) shots.clear();
      if ([6, 10, 19, 29, 35, 46, 50].contains(n)) {
        for (final l in floors) {
          if ((hazards.isEmpty ||
                  fruits.any((other) => other.taken && other.floor == l)) &&
              l.type != 'safe' &&
              !l.missing &&
              l != f.floor &&
              l.type != 'spikes') {
            l.timer = .7;
          }
        }
      }
    }
    if (shadow) {
      trail.add(p);
      if (trail.length > 250) trail.removeAt(0);
      for (final delay in [144, if (n == 45) 240]) {
        if (trail.length > delay &&
            (trail[trail.length - 1 - delay] - p).distance < 9) {
          die('Your shadow');
          return;
        }
      }
    }
    for (int i = 0; i < bots.length; i++) {
      final b = bots[i];
      if ((b - (p - const Offset(0, 7))).distance < 13) {
        die('Coconut bot');
        return;
      }
      if ([15, 22, 27, 39].contains(n) && count > i) continue;
      final period = (hazards.isEmpty ? 3.3 : 3.6) - n * .023 + i * .22,
          phase = t + i * .65;
      if ((phase / period).floor() != ((phase - dt) / period).floor()) {
        final delta = p - const Offset(0, 7) - b;
        shots.add(
          Shot(
            b,
            (i.isOdd || n >= 17
                    ? delta / max(1, delta.distance)
                    : Offset(-1, 0)) *
                (77 + n * 1.3),
          ),
        );
      }
    }
    for (final s in shots) {
      s.p += s.v * dt;
      if ((s.p - (p - const Offset(0, 7))).distance < 8) {
        die('Seed shot');
        return;
      }
    }
    shots.removeWhere(
      (s) => !(const Rect.fromLTWH(0, 0, 480, 270)).contains(s.p),
    );
    if (open && (p - exit).distance < 14) {
      if (trick && !swapped) {
        swapped = true;
        sound?.call(11);
      } else if (stage <
          (n == 50
              ? 5
              : n == 49
              ? 2
              : 1)) {
        stage++;
        reset(next: true);
      } else {
        won = true;
        sound?.call(10);
      }
    }
  }
}
