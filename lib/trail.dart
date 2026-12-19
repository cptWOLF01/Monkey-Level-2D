part of 'main.dart';

class _Trail extends StatefulWidget {
  const _Trail({
    super.key,
    required this.play,
    required this.width,
    required this.height,
  });
  final _PlayState play;
  final double width, height;
  @override
  State<_Trail> createState() => _TrailState();
}

class _TrailState extends State<_Trail> {
  late final play = widget.play;
  late final focus = play.r.won ? min(total, play.r.n + 1) : play.r.n;
  late final gap = (widget.width / 8.3).clamp(94.0, 210.0);
  late final pad = gap * .95;
  late final extent = pad * 2 + (total - 1) * gap;
  late final size = Size(extent, widget.height);
  late final done = [for (int i = 1; i <= total; i++) play.cleared(i)];
  static const total = sample ? 6 : 50;
  late final scroll = ScrollController(
    initialScrollOffset: offsetFor(focus - 1),
  )..addListener(track);
  double offsetFor(int i) => (pad + i * gap - widget.width / 2).clamp(
    0.0,
    max(0.0, extent - widget.width),
  );
  late int world = (focus - 1) ~/ 10;
  void track() {
    final current =
        ((scroll.offset + widget.width / 2 - pad) / gap).round().clamp(
          0,
          total - 1,
        ) ~/
        10;
    if (world != current) setState(() => world = current);
  }

  void go(int index) {
    final to = offsetFor(index * 10 + 4);
    if (play.game.reduced) {
      scroll.jumpTo(to);
    } else {
      scroll.animateTo(
        to,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Widget stop(int i) {
    final level = i + 1, open = level <= play.unlocked, here = level == focus;
    final pos = _point(i, size, gap, pad);
    final d = (gap * .53).clamp(48.0, 74.0);
    final rim = done[i] || here
        ? gold
        : open
        ? cream
        : const Color(0xff9ea0b6);
    final fill = here
        ? gold
        : done[i]
        ? const Color(0xff09865d)
        : open
        ? const Color(0xff403075)
        : const Color(0xff463e59);
    return Positioned(
      left: pos.dx - d / 2,
      top: pos.dy - d / 2,
      width: d,
      height: d,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  if (here)
                    const BoxShadow(
                      color: Color(0x99ffdc50),
                      blurRadius: 20,
                      spreadRadius: 8,
                    ),
                  const BoxShadow(
                    color: Color(0x660f0a24),
                    spreadRadius: 4,
                    offset: Offset(0, 8),
                  ),
                  const BoxShadow(
                    color: ink,
                    spreadRadius: 2,
                    offset: Offset(0, 5),
                  ),
                  BoxShadow(
                    color: here ? const Color(0xffcf6121) : ink,
                    spreadRadius: 1,
                    offset: const Offset(0, 3),
                  ),
                  const BoxShadow(color: ink, spreadRadius: 2),
                ],
              ),
              child: Semantics(
                label:
                    'Level $level ${done[i]
                        ? "cleared"
                        : open
                        ? "available"
                        : "locked"}',
                child: FilledButton(
                  onPressed: open ? () => play.load(level) : null,
                  style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero,
                    shape: const CircleBorder(),
                    side: BorderSide(color: rim, width: 3),
                    backgroundColor: fill,
                    disabledBackgroundColor: fill,
                    foregroundColor: here ? ink : cream,
                    disabledForegroundColor: Colors.white70,
                  ),
                  child: Text(
                    level.toString().padLeft(2, '0'),
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: d * .43,
                      letterSpacing: -1,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (here)
            Positioned(
              left: -d * .08,
              top: -d * 1.07,
              child: IgnorePointer(
                child: CustomPaint(
                  size: Size.square(d * 1.12),
                  painter: Portrait(play.game.avatar),
                ),
              ),
            ),
          if (done[i] || !open)
            Positioned(
              bottom: -12,
              left: (d - 24) / 2,
              child: IgnorePointer(
                child: CircleAvatar(
                  radius: 12,
                  backgroundColor: ink,
                  child: Icon(
                    done[i] ? Icons.star_rounded : Icons.lock_rounded,
                    size: 18,
                    color: done[i] ? gold : cream,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget badge(Widget child) => DecoratedBox(
    decoration: BoxDecoration(
      color: night,
      border: Border.all(color: const Color(0xff9871c4), width: 2),
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(color: Color(0x990b0822), offset: Offset(0, 4)),
      ],
    ),
    child: child,
  );
  @override
  Widget build(BuildContext context) {
    final tiny = widget.width < 610;
    return Material(
      color: ink,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            onPointerSignal: (event) {
              if (event is PointerScrollEvent &&
                  event.scrollDelta.dy != 0 &&
                  event.scrollDelta.dx == 0) {
                scroll.jumpTo(
                  (scroll.offset + event.scrollDelta.dy).clamp(
                    0.0,
                    scroll.position.maxScrollExtent,
                  ),
                );
              }
            },
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: ui.PointerDeviceKind.values.toSet(),
                scrollbars: false,
              ),
              child: SingleChildScrollView(
                controller: scroll,
                scrollDirection: Axis.horizontal,
                child: SizedBox.fromSize(
                  size: size,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(painter: _Atlas(gap, pad, done)),
                      ),
                      for (int i = 0; i < total; i++) stop(i),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 12,
            right: 12,
            child: SafeArea(
              bottom: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  badge(
                    tiny
                        ? IconButton(
                            tooltip: 'Back',
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: cream,
                            ),
                            onPressed: play.back,
                          )
                        : TextButton.icon(
                            onPressed: play.back,
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: gold,
                            ),
                            label: const Text(
                              'Back',
                              style: TextStyle(
                                color: cream,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                  ),
                  Flexible(
                    child: badge(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Previous world',
                            onPressed: world == 0 ? null : () => go(world - 1),
                            icon: const Icon(Icons.chevron_left_rounded),
                            color: cream,
                          ),
                          Flexible(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'WORLD 0${world + 1}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: gold,
                                    letterSpacing: 2,
                                  ),
                                ),
                                FittedBox(
                                  child: Text(
                                    worlds[world],
                                    style: TextStyle(
                                      color: cream,
                                      fontWeight: FontWeight.w900,
                                      fontSize: tiny ? 14 : 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Next world',
                            onPressed: world == (total - 1) ~/ 10
                                ? null
                                : () => go(world + 1),
                            icon: const Icon(Icons.chevron_right_rounded),
                            color: cream,
                          ),
                        ],
                      ),
                    ),
                  ),
                  badge(
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: tiny ? 5 : 13,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.star_rounded, color: gold, size: 21),
                          Text(
                            ' ${done.where((v) => v).length}/$total',
                            style: const TextStyle(
                              color: cream,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Offset _point(int i, Size size, double gap, double pad) {
  const bends = [
    .44,
    .73,
    .91,
    .69,
    .28,
    .08,
    .26,
    .72,
    .90,
    .63,
    .29,
    .13,
    .53,
    .87,
    .69,
    .30,
    .06,
    .42,
    .87,
    .72,
  ];
  final top = min(size.height * .45, 90 + gap * .80);
  return Offset(
    pad + gap * i,
    top + (size.height - top - 64) * bends[i % bends.length],
  );
}

class _Atlas extends CustomPainter {
  _Atlas(this.gap, this.pad, this.done);
  final double gap, pad;
  final List<bool> done;
  // Ground, canopy, highlights, rock and road in each chapter.
  static const palette = [
    [0xff479b63, 0xff125747, 0xffa9da52, 0xff184048, 0xffffc06a],
    [0xffc28654, 0xff80514b, 0xffffd480, 0xff553647, 0xffffdc8c],
    [0xff593747, 0xff392438, 0xffff8138, 0xff241b33, 0xffff5739],
    [0xff78b9ce, 0xff356599, 0xffdcffff, 0xff253d72, 0xffbdf9ff],
    [0xff523977, 0xff241c4b, 0xffdb9cff, 0xff15122f, 0xffca83ff],
  ];
  Color tone(double x, int k) {
    final f = ((x - pad) / gap + 0.5) / 10;
    final a = (f - .5).floor().clamp(0, 4), b = (a + 1).clamp(0, 4);
    final t = ((f - a - .80) / .40).clamp(0.0, 1.0);
    return Color.lerp(
      Color(palette[a][k]),
      Color(palette[b][k]),
      t * t * (3 - 2 * t),
    )!;
  }

  @override
  void paint(Canvas c, Size size) {
    final rand = Random(129);
    final brush = Paint();
    final points = [
      for (int i = 0; i < done.length; i++) _point(i, size, gap, pad),
    ];
    final unit = (gap / 125).clamp(.82, 1.65);
    void oval(num x, num y, num a, num b, Color color) => c.drawOval(
      Rect.fromCenter(
        center: Offset(x.toDouble(), y.toDouble()),
        width: a * 2.0,
        height: b * 2.0,
      ),
      brush..color = color,
    );
    void poly(List<num> p, Color col) {
      final path = Path();
      for (int j = 0; j < p.length; j += 2) {
        if (j == 0) {
          path.moveTo(p[j].toDouble(), p[j + 1].toDouble());
        } else {
          path.lineTo(p[j].toDouble(), p[j + 1].toDouble());
        }
      }
      c.drawPath(path..close(), brush..color = col);
    }

    final stops = List.generate(
      done.length * 3 + 1,
      (i) => i / (done.length * 3),
    );
    ui.Gradient grade(int k) => ui.Gradient.linear(
      Offset.zero,
      Offset(size.width, 0),
      [for (final t in stops) tone(size.width * t, k)],
      stops,
    );
    c.drawRect(Offset.zero & size, Paint()..shader = grade(0));
    // Offsets in the terrain contours keep the shoreline irregular.
    for (final bottom in [false, true]) {
      c.save();
      if (bottom) {
        c.translate(0, size.height);
        c.scale(1, -1);
      }
      final bank = Path()..moveTo(-40, -100);
      for (double x = -40; x < size.width + 60; x += 22 * unit) {
        final y =
            (bottom ? 26 : 59) +
            unit *
                (21 * sin(x / gap * 1.4) +
                    17 * cos(x / gap * 2.51) +
                    rand.nextDouble() * 8);
        bank.lineTo(x, y);
      }
      bank.lineTo(size.width + 80, -100);
      bank.close();
      for (final (dy, k) in [(22.0, 3), (15.0, 1), (7.0, 2), (4.0, 1)]) {
        c.drawPath(bank.shift(Offset(0, dy)), Paint()..shader = grade(k));
      }
      c.restore();
    }
    for (int j = 0; j < done.length * 45; j++) {
      final x = rand.nextDouble() * size.width,
          y = rand.nextDouble() * size.height;
      final r = unit * (1 + rand.nextDouble() * 5);
      oval(
        x,
        y,
        r * 1.5,
        r * .6,
        tone(x, rand.nextBool() ? 1 : 2).withAlpha(88),
      );
      if (j % 4 == 0) {
        oval(x + r * 2, y - r, r * .5, r * .3, tone(x, 2).withAlpha(110));
      }
    }
    // Scatter landmarks behind the road, mixing neighbouring assets at borders.
    final step = 52 * unit;
    for (double row = 15; row < size.height + step; row += step * .8) {
      for (double col = 0; col < size.width + step; col += step) {
        final x = col + rand.nextDouble() * step * .8,
            y = row + rand.nextDouble() * step * .65;
        final u = (x - pad) / gap;
        final nearest = u.round().clamp(0, points.length - 1);
        final dense = y < 75 || y > size.height - 40;
        if (!dense &&
            ((points[nearest] - Offset(x, y)).distance < gap * .72 ||
                rand.nextDouble() < .56)) {
          continue;
        }
        final biome = ((u + .5 + rand.nextDouble() * 3 - 1.5) / 10)
            .floor()
            .clamp(0, 4);
        final dark = tone(x, 3), light = tone(x, 2), mid = tone(x, 1);
        final shade = Color.lerp(mid, light, .38)!;
        final scale = unit * (.56 + rand.nextDouble() * .69);
        c.save();
        c.translate(x, y);
        c.scale(scale);
        oval(1, 4, 26, 9, dark.withAlpha(100));
        final v = rand.nextInt(6);
        if (v == 0) {
          poly([-19, 2, -10, -13, 3, -18, 15, -9, 20, 3, 5, 7], dark);
          poly([-19, 0, -10, -13, 3, -18, 9, -12, 3, -4], shade);
          poly([3, -4, 9, -12, 15, -9, 20, 1, 3, 4], mid);
        } else if (biome == 0) {
          poly([-6, 4, -3, -24, 6, -21, 5, 3, 13, 6, -12, 6], dark);
          for (final (a, b, r) in [
            (-11, -19, 15),
            (11, -21, 16),
            (0, -33, 17),
          ]) {
            oval(a, b + 3, r + 2, r + 1, dark);
            oval(a, b, r + 1, r, mid);
            oval(a, b - 4, r, r - 4, shade);
            oval(a - 3, b - 9, r - 6, r - 10, light);
          }
          if (v == 2) {
            for (int j = 0; j < 3; j++) {
              oval(j * 9 - 10, -23 + j % 2 * 5, 3, 3, const Color(0xffff8755));
            }
          }
        } else if (biome == 1) {
          for (int i = 0; i < (v.isEven ? 4 : 2); i++) {
            final w = 26 - i * 5, h = -i * 9;
            poly([-w, h, w, h, w, h - 10, -w, h - 10], dark);
            poly([
              -w,
              h - 2,
              w * .35,
              h - 2,
              w * .35,
              h - 10,
              -w,
              h - 10,
            ], shade);
            poly([-w, h - 10, -w + 5, h - 14, w - 5, h - 14, w, h - 10], light);
          }
          poly([-6, 0, -6, -12, 0, -16, 6, -12, 6, 0], dark);
        } else if (biome == 2) {
          poly([
            -31,
            3,
            -20,
            -12,
            -11,
            -33,
            10,
            -33,
            20,
            -9,
            30,
            3,
            6,
            8,
          ], dark);
          poly([-26, 2, -12, -19, -10, -31, -2, -30, -10, -4], mid);
          oval(0, -32, 11, 4, light);
          oval(0, -33, 7, 2, cream);
          poly([
            -6,
            -31,
            3,
            -32,
            2,
            -22,
            8,
            -16,
            6,
            -8,
            3,
            -15,
            -3,
            -21,
          ], light);
          for (int j = 0; j < 4; j++) {
            oval(
              rand.nextDouble() * 16 - 8,
              -40 - rand.nextDouble() * 17,
              1.8,
              2.4,
              light,
            );
          }
        } else if (biome == 3) {
          for (int j = -1; j <= 1; j++) {
            final a = j * 13, b = j == 0 ? -48 : -27;
            poly([
              a - 9,
              0,
              a - 10,
              b + 12,
              a,
              b,
              a + 8,
              b + 12,
              a + 6,
              2,
            ], mid);
            poly([a - 8, 0, a - 9, b + 12, a, b, a + 1, -3], light);
            poly([a, b, a + 8, b + 12, a + 1, b + 15], cream);
          }
        } else if (v < 3) {
          oval(0, -16, 16, 18, light);
          poly([-16, -17, 16, -17, 16, 3, 7, -2, 0, 5, -8, -2, -16, 4], light);
          for (int j in [-6, 6]) {
            oval(j, -17, 3, 5, dark);
          }
        } else {
          poly([
            -8,
            3,
            -3,
            -22,
            -20,
            -32,
            -22,
            -47,
            -15,
            -35,
            -4,
            -30,
            -7,
            -54,
            1,
            -41,
            4,
            -23,
            17,
            -34,
            21,
            -50,
            22,
            -29,
            6,
            -15,
            9,
            4,
          ], dark);
          oval(-2, -18, 2, 3, light);
          oval(4, -20, 2, 3, light);
        }
        c.restore();
      }
    }
    final road = Path()..moveTo(points.first.dx, points.first.dy);
    final lit = Path();
    for (int i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final p = a + Offset(gap * .47, 0), q = b - Offset(gap * .47, 0);
      road.cubicTo(p.dx, p.dy, q.dx, q.dy, b.dx, b.dy);
      if (done[i - 1]) {
        lit.moveTo(a.dx, a.dy);
        lit.cubicTo(p.dx, p.dy, q.dx, q.dy, b.dx, b.dy);
      }
    }
    void stroke(
      Path path,
      double width,
      Color color, {
      double dy = 0,
      ui.Shader? shader,
    }) {
      c.drawPath(
        path.shift(Offset(0, dy * unit)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width * unit
          ..color = color
          ..shader = shader,
      );
    }

    stroke(road, 43, const Color(0x550e112c), dy: 6);
    stroke(road, 39, ink, dy: 3);
    stroke(road, 37, ink, shader: grade(3));
    stroke(road, 32, cream, shader: grade(4));
    stroke(road, 26, const Color(0x2c531541));
    stroke(lit, 32, gold);
    stroke(lit, 21, const Color(0xffff9234));
    for (final metric in road.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 16 * unit) {
        final p = metric.getTangentForOffset(d)!.position;
        oval(p.dx, p.dy, 2.5 * unit, 2.5 * unit, cream.withAlpha(195));
      }
    }
  }

  @override
  bool shouldRepaint(_Atlas old) => old.gap != gap || old.done != done;
}
