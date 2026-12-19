import 'dart:math';
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/painting.dart'
    show TextPainter, TextSpan, TextStyle, FontWeight;

import 'room.dart';
import 'avatar.dart';

const ink = Color(0xff211635),
    cream = Color(0xfffff5ce),
    mint = Color(0xff9cff82);
const skies = [
  0xff72c3ff,
  0xff6edbc4,
  0xffffa3c9,
  0xffff986e,
  0xffb28aef,
  0xff9985fa,
  0xff79a0bc,
  0xffffbd54,
  0xff454992,
  0xffce5372,
];
const colors = [
  0xffff404d,
  0xffffd932,
  0xffa14bff,
  0xfffd8932,
  0xff43d990,
  0xffff628d,
  0xff61caff,
  0xffbaff38,
];

const fruitShapes = [
  '     ##ggg  /    #bggg#  /  ###b###   / #hhccccc#  /#hwwwccccc# /#hwccccccc# /#ccccccccc# /#ccccccccs# / #ccccccss# / #sccccss#  /  ##ss###   /    ##      ',
  '         ## /        #b# /        #c# /       #hc# /      #hcc# /    ##hccs# / ###hhccs#  /#whccccss#  / #cccsss#   /  ######    ',
  '     ##ggg /    #bggg# /  ###b###  / #whc#whc# / #ccs#ccs# /#whc#whc#c#/#ccs#ccs#s#/ ###whc### /   #ccs#   /    ###    ',
  '    #g#    / #gg#g#gg# /  #ggggg#  /  #######  / #whcchcc# / #chcchcs# / #cchcchs# / #chcchcs# / #schccss# /  #######  ',
  '     ##gg# /  #######  / #whchchc# /#whchchchc#/#chchchchc#/#chchchchc#/ #chchchc# /  #sssss#  /   #####   ',
  '  #g#g#g#  /  #ggggg#  / #cccgccc# /#whccccccc#/#ccwcwcwcs#/ #ccccccs# /  #cwcws#  /   #ccs#   /    ###    ',
  '     #ggg# /    #b###  /    #b#    /  ##b#b##  / #hc# #hc# /#whcc#whcc#/#cccs#cccs#/ #ss# #ss# /  ##   ##  ',
  '    ##     /   #gg#    /   #hc#    /  #whcc#   /  #hccc#   / #whcccc#  /#hccccccs# /#ccccccss# / #ssccss#  /  ######   ',
];

class Arcade extends Game {
  Arcade(this.room, this.changed, this.avatar);
  final Avatar avatar;
  bool reduced = false;
  Room room;
  final sheets = <Image>[];
  late final Image terrain;
  final terrainPaint = Paint()..filterQuality = FilterQuality.none;
  @override
  Future<void> onLoad() async {
    {
      terrain = await images.load('terrain.png');
      sheets.addAll(
        await Future.wait(List.generate(13, (i) => images.load('$i.png'))),
      );
    }
  }

  void tile(int id, Offset pos, double side) {
    final image = sheets[id];
    final source = image.height.toDouble();
    final frame = (elapsed * 20).floor() % (image.width ~/ image.height);
    c.drawImageRect(
      image,
      Rect.fromLTWH(frame * source, 0, source, source),
      Rect.fromCenter(center: pos, width: side, height: side),
      Paint()..filterQuality = FilterQuality.none,
    );
  }

  void plaque(double x, double y, double w) {
    for (final (offset, color) in [
      (0, cream),
      (1, const Color(0xff574276)),
      (2, ink),
    ]) {
      box(x + offset, y + 3, w - 2 * offset, 14, color);
      box(x + 3, y + offset, w - 6, 20 - 2 * offset, color);
    }
  }

  final void Function() changed;
  bool stopped = false;
  double elapsed = 0, acc = 0;
  final brush = Paint()..isAntiAlias = false;
  late Canvas c;
  final labels = <String, TextPainter>{};
  @override
  void update(double dt) {
    if (stopped) return;
    elapsed += dt;
    acc += min(dt, .075);
    final r = room, old = r.spent;
    while (acc >= 1 / 120) {
      r.tick(1 / 120);
      acc -= 1 / 120;
    }
    if (old != r.spent || r.won) {
      if (r.won) stopped = true;
      changed();
    }
  }

  void box(num x, num y, num w, num h, Color color) {
    c.drawRect(
      Rect.fromLTWH(
        x.roundToDouble(),
        y.roundToDouble(),
        w.toDouble(),
        h.toDouble(),
      ),
      brush..color = color,
    );
  }

  void label(
    String s,
    double x,
    double y, [
    double size = 8,
    Color col = cream,
  ]) {
    final text = labels.putIfAbsent(
      '$s$size$col',
      () => TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: size,
            fontWeight: FontWeight.w900,
            color: col,
            letterSpacing: .6,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
    );
    text.paint(c, Offset(x - text.width / 2, y));
  }

  void sprite(List<String> rows, double x, double y, Color color) {
    final palette = {
      '#': ink,
      'b': const Color(0xff974120),
      'f': const Color(0xffffcc89),
      'r': const Color(0xfff0314d),
      'k': ink,
      'w': const Color(0xffffffff),
      'g': const Color(0xff55c738),
      'h': Color.lerp(color, cream, .38)!,
      'c': color,
      's': Color.lerp(color, ink, .32)!,
    };
    for (int j = 0; j < rows.length; j++) {
      final line = rows[j];
      for (int i = 0; i < line.length; i++) {
        final col = palette[line[i]];
        if (col != null) box(x + i, y + j, 1, 1, col);
      }
    }
  }

  void fruit(int id, Offset p, [double scale = 1]) {
    if (sheets.isNotEmpty) {
      tile(5 + id, p, scale * 25);
      return;
    }
    c.save();
    c.translate(p.dx.roundToDouble(), p.dy.roundToDouble());
    c.scale(scale);
    sprite(fruitShapes[id].split('/'), -5, -6, Color(colors[id]));
    c.restore();
  }

  void hero(Offset p, int face, {bool ghost = false, double scale = 1}) {
    c.save();
    c.translate(p.dx.roundToDouble(), p.dy.roundToDouble());
    c.scale(scale * face, scale);
    if (ghost) {
      c.saveLayer(
        null,
        Paint()
          ..colorFilter = const ColorFilter.mode(
            Color(0x99b670ff),
            BlendMode.srcIn,
          ),
      );
    }
    drawHero(
      c,
      avatar,
      room.ground == null || room.v.dx.abs() > 20 && sin(elapsed * 24) > 0,
    );
    if (ghost) c.restore();
    c.restore();
  }

  void scenery(int n, double width) {
    final index = avatar.prefs.getInt("Background") ?? (n - 1) ~/ 10;
    final sky = Color.lerp(
      Color(
        n <= 6
            ? [
                0xffac9df5,
                0xff71cbd6,
                0xfff19ac1,
                0xffff986e,
                0xff7461c1,
                0xff6653c4,
              ][n - 1]
            : skies[(n - 1) % 10],
      ),
      Color(
        [0xffb2a6ff, 0xff493380, 0xfff15535, 0xffa4ebff, 0xff431666][index],
      ),
      index == 0 ? .12 : .67,
    )!;
    final top = [
      sky,
      const Color(0xff763771),
      const Color(0xff38152e),
      const Color(0xff195582),
      const Color(0xff170e3e),
    ][index];
    final pale = [
      Color.lerp(sky, cream, .49)!,
      const Color(0xffffc36a),
      const Color(0xffff6126),
      const Color(0xffaff9ec),
      const Color(0xffab54bf),
    ][index];
    c.drawRect(
      Rect.fromLTWH(-width, -160, width * 3, 450),
      Paint()
        ..shader = Gradient.linear(Offset.zero, const Offset(0, 246), [
          top,
          pale,
        ]),
    );
    if (index != 2) {
      for (int i = -8; i <= 8; i++) {
        final span = (sqrt(76 - i * i) * 2).round();
        box(378 - span, 55 + i * 2, span * 2, 2, cream.withAlpha(215));
      }
    }
    if (index == 4) {
      for (int i = 0; i < 56; i++) {
        box((i * 79 + n * 11) % 510, (i * i * 17) % 132, 1, 1, cream);
      }
      for (int i = 0; i < 5; i++) {
        final x = 310 + i * 22, y = 63 + (i * 17) % 27;
        box(x, y, 4, 2, ink);
        box(x - 2, y - 2, 3, 2, ink);
        box(x + 3, y - 2, 3, 2, ink);
      }
    }
    if (index < 2 || index == 3) {
      for (int i = 0; i < 9; i++) {
        final x = (i * 101 + (reduced ? 0 : elapsed) * (1 + i % 3)) % 680 - 100,
            y = 35.0 + (i * 49 + n * 12) % 100;
        box(x, y, 42, 4, cream.withAlpha(172));
        box(x + 6, y - 4, 29, 4, cream.withAlpha(172));
        box(x + 13, y - 8, 14, 4, cream.withAlpha(172));
      }
    }
    for (int layer = 0; layer < 3; layer++) {
      final col = Color.lerp(
        Color.lerp(top, pale, .55),
        ink,
        .23 + layer * .23,
      )!;
      for (int i = -6; i < 13; i++) {
        final x = 60 * i + layer * 25,
            y = 133 + layer * 34 + (sin(n + layer + i * 18) * 26).round();
        for (int j = 0; j < 10; j++) {
          final step = index == 1 ? j ~/ 3 * 3 : j;
          box(x - step * 5, y + j * 6, 10 + step * 10, 180, col);
        }
        if (index == 2 && layer == 0) {
          final height = 32 + (i * 19 + n) % 48;
          box(x - 6, y - height, 22, height + 12, col);
          box(x - 9, y - height, 28, 6, col);
          box(x - 6, y - height, 22, 2, const Color(0xffff8e31));
          for (int j = 0; j < 6; j++) {
            box(x - 3 + j * 3, y - height + 12, 1, 5, pale);
          }
        }
        if (index == 1 && layer == 0) {
          for (int j = -1; j <= 1; j++) {
            box(x + j * 9, y - 35, 5, 40, col);
          }
          box(x - 13, y - 39, 31, 5, col);
          for (int j = 0; j < 5; j++) {
            box(x - 13 + j * 3, y - 41 - j * 2, 31 - j * 6, 2, col);
          }
        }
        if (index == 4) {
          for (int j = 0; j < 10; j++) {
            box(x - 6 + j, y - 16 - j * 2, 21 - 2 * j, 2, col);
          }
        }
        if (index == 1 || index == 4) {
          box(x - 4, y - 16, 17, 20, col);
          box(x + 2, y - 10, 4, 8, pale);
        }
        if (index == 3) {
          if (layer == 2) {
            for (int j = 0; j < 5; j++) {
              box(x - j * 3, y - 30 + j * 7, 5 + j * 6, 8, col);
            }
          }
          box(x, y, 10, 6, cream);
          box(x - 5, y + 6, 20, 6, cream);
        }
      }
    }
    for (int i = 0; i < (reduced ? 0 : 36); i++) {
      box(
        (i * 73) % 540 - 24,
        (index == 3 ? 1 : -1) * (elapsed * (i % 4 + 7) + i * 17) % 260,
        1,
        2,
        index == 2 ? const Color(0xffffb452) : cream,
      );
    }
  }

  @override
  void render(Canvas canvas) {
    c = canvas;
    final r = room, n = r.n;
    final scale = min(size.x / 480, size.y / 270);
    if (scale <= 0) return;
    c.save();
    c.translate(size.x / 2, size.y / 2);
    c.scale(scale);
    c.translate(-240, -135);
    scenery(n, size.x / scale);
    final edge = [
      mint,
      const Color(0xffffcf61),
      const Color(0xffff834a),
      const Color(0xff9dfcff),
      const Color(0xffff7adb),
    ][(n - 1) ~/ 10];
    for (final x in [-10.0, 480.0]) {
      box(x, 32, 10, 238, ink);
      for (int i = 0; i < 12; i++) {
        box(x + 3, 35 + i * 20, 4, 6, edge);
      }
    }
    final skin = avatar.prefs.getInt('Platforms') ?? (n - 1) ~/ 10;
    final trim = const [
      Color(0xff8dee45),
      Color(0xffffd06a),
      Color(0xffff7630),
      Color(0xffbcfdff),
      Color(0xffd483ff),
    ][skin];
    for (final f in r.floors) {
      if (f.missing) continue;
      final w = f.width, x = f.pos.dx - w / 2, y = f.pos.dy;
      if (f.tiles.isNotEmpty) {
        box(x + 2, y + 2, w - 4, 20, ink);
        terrainPaint.colorFilter = skin == 0 && n <= 10
            ? null
            : ColorFilter.mode(trim.withAlpha(120), BlendMode.srcATop);
        for (final tile in f.tiles) {
          c.drawImageRect(
            terrain,
            tile.source,
            tile.target.shift(f.pos - f.home),
            terrainPaint,
          );
        }
        box(x + 1, y, w - 2, 3, trim);
        for (int i = 6; i < w - 5; i += 12) {
          if (skin == 1) {
            box(x + i - 3, y + 7, 7, 7, ink);
            box(x + i - 2, y + 8, 5, 5, trim);
            box(x + i, y + 9, 1, 3, ink);
          }
          if (skin == 2) {
            box(x + i - 2, y + 5, 4, 5, ink);
            box(x + i - 1, y + 6, 2, 2, cream);
          }
          if (skin == 3) {
            for (int j = 0; j < 4; j++) {
              box(x + i - 3 + j, y + 21 + j * 2, 7 - 2 * j, 4, trim);
            }
          }
          if (skin == 4) {
            box(x + i, y + 8, 2, 4, ink);
            box(x + i + 4, y + 8, 2, 4, ink);
          }
        }
        if (f.timer > 0) box(x, y, w, 2, const Color(0xffff9944));
      } else {
        box(x, y, w, 12, ink);
        box(x + 4, y + 12, w - 8, 3, ink);
        box(x + 9, y + 15, w - 19, 2, ink);
        if (sample || f.type == 'safe' && w > 50) {
          if (w > 45) {
            box(x + 13, y + 16, w - 28, 5, ink);
            box(x + 20, y + 21, w - 42, 4, ink);
          } else {
            box(x + 6, y + 12, w - 12, 10, ink);
          }
          const stone = Color(0xff795592);
          box(x + w / 2 - 7, y + 9, 14, 11, stone);
          box(x + w / 2 - 5, y + 11, 10, 7, ink);
          box(x + w / 2 - 3, y + 12, 2, 3, stone);
          box(x + w / 2 + 2, y + 12, 2, 3, stone);
          box(x + w / 2 - 2, y + 16, 5, 1, stone);
        }
        box(x + 1, y + 1, w - 2, 3, f.timer > 0 ? Color(0xffff5050) : edge);
        for (int i = 4; i < w - 6; i += 11) {
          box(x + i, y + 4, 4, 2, edge);
          box(x + i + 4, y + 9, 3, 2, const Color(0xff49335e));
        }
        if (f.type == 'spikes') {
          for (int i = 3; i < w - 5; i += 7) {
            for (int j = 0; j < 4; j++) {
              box(x + i - j, y - 8 + j * 2, 1 + j * 2, 2, cream);
            }
          }
        }
      }
      if (f.type == 'crumble') {
        box(x + 9, y, 2, 5, ink);
        box(x + 11, y + 5, 2, 3, ink);
      }
      if (f.type == 'move') label('<<  >>', f.pos.dx, y + 5, 6);
      if (f.spikes > 0) {
        if (f.spikes <= Ledge.spikeWarning) {
          box(x, y, w, 3, Color(0xffff4747));
        } else {
          for (double i = 6; i < w; i += 12) {
            tile(3, Offset(x + i, y - 7), 15);
          }
        }
      }
    }
    for (final hazard in r.hazards) {
      final p = hazard.center(r.t);
      if (hazard.kind == 'ghost') {
        final x = p.dx - 10, y = p.dy - 10;
        const glow = Color(0xffe7ceff);
        box(x - 2, y + 5, 24, 15, ink);
        box(x + 2, y - 2, 16, 22, ink);
        box(x, y + 4, 20, 14, glow);
        box(x + 3, y, 14, 7, glow);
        for (int j = 0; j < 3; j++) {
          box(x + j * 7, y + 17, 6, 3, glow);
        }
        for (int j in [4, 12]) {
          box(x + j, y + 6, 4, 6, ink);
          box(x + j + 1, y + 8, 2, 2, const Color(0xffff2867));
        }
        box(x + 8, y + 13, 4, 3, ink);
      } else if (hazard.kind == 'lava') {
        final hot = hazard.molten(r.t), alert = hazard.heat(r.t) > 1.4;
        final heat = hot
            ? const Color(0xffffe054)
            : alert
            ? const Color(0xffff8038)
            : const Color(0xff9d5762);
        box(p.dx - 17, p.dy, 34, 15, ink);
        box(
          p.dx - 15,
          p.dy + 2,
          30,
          11,
          hot ? const Color(0xffed3619) : const Color(0xff52344a),
        );
        for (int j = -12; j <= 12; j += 8) {
          box(p.dx + j, p.dy + 3, 3, 5, heat);
          box(p.dx + j + 2, p.dy + 8, 3, 4, heat);
          if (hot) {
            box(
              p.dx + j,
              p.dy - 6 + (sin(r.t * 12 + j) * 2).round(),
              5,
              9,
              heat,
            );
          }
        }
        box(p.dx - 16, p.dy, 32, 2, heat);
        if (alert && !hot) {
          label('!', p.dx, p.dy - 13, 11, cream);
        }
      } else if (hazard.kind == 'ball') {
        for (double i = 0; i < hazard.radius; i += 5) {
          tile(1, Offset.lerp(hazard.origin, p, i / hazard.radius)!, 7);
        }
        tile(0, p, 22);
      } else if (hazard.kind == 'saw') {
        for (double i = -hazard.radius; i <= hazard.radius; i += 6) {
          tile(1, hazard.origin + Offset(i, 0), 6);
        }
        tile(2, p, 25);
      } else if (hazard.age >= 0) {
        tile(4, p, 27);
        if (hazard.age < Hazard.warning) {
          label('!', p.dx, p.dy + 14, 12, const Color(0xffed283b));
        }
      }
    }
    if (n >= 21 && n <= 30) {
      box(-500, 246, 1480, 180, const Color(0xfff64117));
      for (int i = -100; i < 600; i += 6) {
        final y = 246 + (sin(i * .11 + r.t * 3) * 2).round();
        box(i, y, 6, 5, const Color(0xffff9718));
        box(i, y, 6, 2, const Color(0xffffea6e));
      }
    } else {
      for (int i = -100; i < 600; i += 10) {
        for (int j = 0; j < 5; j++) {
          box(i - j, 248 + j * 2, 1 + 2 * j, 2, cream);
        }
      }
    }
    box(-500, 258, 1480, 160, ink);
    for (int i = 0; i < 85; i++) {
      box(
        (i * 73) % 610 - 65,
        266 + (i * 23) % 120,
        3,
        2,
        const Color(0xff39264e),
      );
    }
    final d = r.exit;
    box(d.dx - 11, d.dy - 24, 22, 24, ink);
    box(d.dx - 8, d.dy - 27, 16, 3, ink);
    box(d.dx - 8, d.dy - 22, 16, 22, r.open ? mint : const Color(0xffa45532));
    if (!r.open) {
      for (int k = -6; k <= 6; k += 4) {
        box(d.dx + k, d.dy - 21, 1, 21, const Color(0xff672b29));
      }
      box(d.dx - 4, d.dy - 19, 8, 6, cream);
      box(d.dx - 2, d.dy - 17, 4, 4, ink);
      box(d.dx - 6, d.dy - 15, 12, 10, ink);
      box(d.dx - 5, d.dy - 14, 10, 8, const Color(0xffffc039));
      box(d.dx - 2, d.dy - 12, 4, 5, ink);
    } else {
      label('GO', d.dx, d.dy - 17, 8, ink);
    }
    for (final f in r.fruits) {
      if (f.taken || f.floor.missing) continue;
      final lit =
          r.intro > 0 &&
          r.memory &&
          f.order >= 0 &&
          r.route.indexOf(f) == r.flash;
      final p =
          f.pos + Offset(0, (reduced ? 0 : 1.4) * sin(elapsed * 4 + f.id));
      if (lit) {
        box(p.dx - 11, p.dy - 11, 22, 22, cream);
        box(p.dx - 9, p.dy - 9, 18, 18, ink);
      }
      if (!r.hidden || r.intro > 0 || r.t < 2 || (r.p - p).distance < 36) {
        fruit(f.id, p, lit ? 1.5 : 1.15);
      }
      if (f.order < 0) {
        box(p.dx + 6, p.dy - 6, 2, 2, ink);
      } else if (sin(elapsed * 5 + f.id) > .3) {
        box(p.dx + 7, p.dy - 6, 5, 1, cream);
        box(p.dx + 9, p.dy - 8, 1, 5, cream);
      }
    }
    for (final b in r.bots) {
      c.save();
      c.translate(b.dx, b.dy);
      c.scale(b.dx > 240 ? 1 : -1, 1);
      sprite(
        [
          '     ggg g   ',
          '    #gggg#   ',
          '   ##bbbb##  ',
          '  #hhbbbbbb# ',
          ' ##bbbbbhbb# ',
          '#bb###rr#bb# ',
          '#bb#k#rw#hb# ',
          ' ###bb##bbb# ',
          '  #bbbbbbb#  ',
          '   #######   ',
          '  #bb# #bb#  ',
          '  #### ####  ',
        ],
        -7,
        -7,
        const Color(0xffd98532),
      );
      c.restore();
    }
    for (final s in r.shots) {
      box(s.p.dx - 4, s.p.dy - 3, 8, 6, ink);
      box(s.p.dx - 3, s.p.dy - 2, 6, 4, const Color(0xffff7832));
      box(s.p.dx - 2, s.p.dy - 1, 3, 2, cream);
    }
    for (final delay in [144, if (n == 45) 240]) {
      if (r.trail.length > delay) {
        hero(r.trail[r.trail.length - 1 - delay], r.face, ghost: true);
      }
    }
    if (r.dead <= 0) hero(r.p, r.face, scale: 1.23);
    for (final s in r.sparks) {
      box(s.p.dx, s.p.dy, 2, 2, cream);
    }
    plaque(9, 7, 54);
    label('LV ${n.toString().padLeft(2, '0')}', 36, 10, 10);
    plaque(66, 7, 50);
    sprite(
      [
        '   ####   ',
        '  #    #  ',
        '  #    #  ',
        '##########',
        '#hhhhhhhh#',
        ' #bbbbbb# ',
        ' #hhhhhh# ',
        '  ######  ',
      ],
      70,
      13,
      const Color(0xffffba36),
    );
    label('${r.count}/${r.route.length}', 96, 10, 10);
    if (!r.free && !r.open) {
      final show = (!r.memory && !r.bubble) || r.intro > 0 && !r.memory;
      if (r.bubble && r.intro > 0) {
        final left = r.p.dx - 23;
        final y = r.p.dy - 52;
        box(left, y, r.route.length * 16 + 10, 20, ink);
        box(left + 14, y + 21, 5, 4, ink);
        box(left + 19, y + 26, 3, 2, ink);
        for (int k = 0; k < r.route.length; k++) {
          fruit(
            r.route[r.reverse ? r.route.length - 1 - k : k].id,
            Offset(left + 10 + k * 16, y + 11),
          );
        }
      }
      final w = r.route.length * 16.0;
      plaque(234 - w / 2, 7, w + 12);
      for (int i = 0; i < r.route.length; i++) {
        final j = r.reverse ? r.route.length - 1 - i : i,
            x = 248 - w / 2 + i * 16;
        if (j < r.count) {
          label('+', x, 10, 10, mint);
        } else if (show) {
          fruit(r.route[j].id, Offset(x, 18));
        } else {
          label('?', x, 11);
        }
      }
    }
    final msg = r.dead > 0
        ? r.reason
        : r.open
        ? 'REACH THE DOOR'
        : r.t < 2 || r.intro > 0
        ? r.rule
        : r.timed
        ? 'TIME  ${r.clock.ceil()}'
        : n >= 49
        ? 'STAGE ${r.stage}'
        : n == 1
        ? 'COLLECT ALL FRUIT'
        : n == 3
        ? 'TAP AGAIN TO DOUBLE JUMP'
        : n == 5
        ? 'JUMP OFF THE SIDE WALLS'
        : n == 7
        ? 'DASH ONCE PER LANDING'
        : '';
    if (msg.isNotEmpty) {
      plaque(169, 219, 142);
      label(msg, 240, 224, 7);
    }
    c.restore();
  }
}
