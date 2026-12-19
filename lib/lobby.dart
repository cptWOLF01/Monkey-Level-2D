part of 'main.dart';

const gold = Color(0xffffc63d);
const night = Color(0xff251442);

class IslandSky extends CustomPainter {
  const IslandSky();
  @override
  void paint(Canvas c, Size s) {
    final b = Paint()..isAntiAlias = false;
    c.drawRect(
      Offset.zero & s,
      b
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, s.height),
          const [Color(0xff6842cf), Color(0xffac76f6), Color(0xffffbd99)],
          [0, .54, .94],
        ),
    );
    b.shader = null;
    final px = s.height / 110;
    void rect(double x, double y, double w, double h, Color color) =>
        c.drawRect(
          Rect.fromLTWH(x * px, y * px, w * px, h * px),
          b..color = color,
        );
    final width = s.width / px;
    for (int i = 0; i < 60; i++) {
      final x = (i * 67.3) % width, y = (i * 31.74) % 79;
      rect(x, y, .55, .55, cream);
      if (i % 7 == 0) {
        rect(x - .8, y, 2, .45, cream);
        rect(x, y - .8, .45, 2, cream);
      }
    }
    for (int i = 0; i < 7; i++) {
      final x = (i * 71.0) % width - 12, y = 17 + i * 11.0;
      const cloud = Color(0x55ffedde);
      rect(x, y, 25, 2, cloud);
      rect(x + 4, y - 2, 17, 2, cloud);
      rect(x + 9, y - 4, 8, 2, cloud);
    }
    for (int i = 0; i < 3; i++) {
      final shade = const [
        Color(0xff9559c3),
        Color(0xff65409c),
        Color(0xff43276f),
      ][i];
      for (double x = -25; x < width + 28; x += 27) {
        final y = (76 + i * 10 + sin(x * 4 + i) * 10).roundToDouble();
        for (int k = 0; k < 9; k++) {
          rect(x - 2 * k, y + k * 2, 6 + 4.0 * k, 46, shade);
        }
      }
    }
    rect(0, 104, width, 6, night);
    for (double x = 0; x < width; x += 6) {
      rect(x, 102, 4, 2, night);
    }
  }

  @override
  bool shouldRepaint(IslandSky oldDelegate) => false;
}

class Lobby extends StatelessWidget {
  const Lobby({
    super.key,
    required this.level,
    required this.open,
    required this.play,
  });
  final int level;
  final ValueChanged<String> open;
  final VoidCallback play;
  Widget action(
    String text,
    IconData icon,
    VoidCallback tap, {
    bool primary = false,
  }) {
    final fill = primary ? gold : const Color(0xff442576);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: night, width: 4),
          borderRadius: BorderRadius.circular(14),
        ),
        child: InkWell(
          onTap: tap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            margin: const EdgeInsets.all(4),
            height: primary ? 78 : 57,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  width: 6,
                  color: primary ? const Color(0xffdf7628) : night,
                ),
                top: BorderSide(
                  width: 3,
                  color: primary ? cream : const Color(0xff875ab5),
                ),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: primary ? night : gold,
                  size: primary ? 42 : 28,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: Text(
                      text,
                      style: TextStyle(
                        color: primary ? night : cream,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        fontSize: primary ? 30 : 19,
                      ),
                    ),
                  ),
                ),
                if (primary)
                  Text(
                    'LV ${level.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: night,
                    ),
                  )
                else
                  const Icon(Icons.chevron_right, color: cream),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const IslandSky(),
    child: SafeArea(
      child: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 900,
            height: 468,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 422,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 217,
                        height: 217,
                        decoration: BoxDecoration(
                          color: night,
                          borderRadius: BorderRadius.circular(43),
                          border: Border.all(width: 6, color: night),
                          boxShadow: const [
                            BoxShadow(
                              offset: Offset(0, 8),
                              color: Color(0x66411375),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(36),
                          child: Image.asset(
                            'assets/images/logo.png',
                            filterQuality: FilterQuality.low,
                            semanticLabel: 'Confused monkey',
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      for (final word in ['MONKEY', 'LEVEL'])
                        Stack(
                          children: [
                            for (final outline in [true, false])
                              Text(
                                word,
                                style: TextStyle(
                                  height: .98,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 67,
                                  letterSpacing: word == 'LEVEL' ? 9 : 1,
                                  foreground: Paint()
                                    ..style = outline
                                        ? PaintingStyle.stroke
                                        : PaintingStyle.fill
                                    ..strokeWidth = 12
                                    ..strokeJoin = StrokeJoin.round
                                    ..color = outline
                                        ? night
                                        : word == 'MONKEY'
                                        ? cream
                                        : gold,
                                  shadows: outline
                                      ? const [
                                          Shadow(
                                            color: night,
                                            offset: Offset(0, 7),
                                          ),
                                        ]
                                      : null,
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 38),
                SizedBox(
                  width: 330,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      action(
                        'PLAY',
                        Icons.play_arrow_rounded,
                        play,
                        primary: true,
                      ),
                      action(
                        'SELECT LEVEL',
                        Icons.grid_view_rounded,
                        () => open('Levels'),
                      ),
                      action(
                        'CHARACTER',
                        Icons.face_rounded,
                        () => open('Character'),
                      ),
                      action(
                        'SETTINGS',
                        Icons.settings_rounded,
                        () => open('Settings'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

extension _Wardrobe on _PlayState {
  Widget wardrobe() {
    final a = game.avatar;
    final chosen = a.kind;
    Widget swatchesFor(String part) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 71,
            child: Text(
              part,
              style: const TextStyle(color: cream, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 3,
              runSpacing: 3,
              children: [
                for (int i = 0; i < swatches.length; i++)
                  Semantics(
                    label: '$part color ${i + 1}',
                    button: true,
                    selected: a.colorIndex(part) == i,
                    child: GestureDetector(
                      onTap: () =>
                          changeLook(() => prefs.setInt(a.key(part), i)),
                      child: Container(
                        width: 36,
                        height: 35,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: swatches[i],
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: i == a.colorIndex(part)
                                ? Colors.white
                                : Colors.white24,
                            width: i == a.colorIndex(part) ? 3 : 1,
                          ),
                        ),
                        child: ifSelected(a.colorIndex(part) == i),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 207,
          child: Column(
            children: [
              Container(
                height: 165,
                width: 188,
                decoration: BoxDecoration(
                  color: const Color(0xffa68ae8),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: CustomPaint(painter: Portrait(a)),
              ),
              const SizedBox(height: 7),
              for (int i = 0; i < 4; i++)
                SizedBox(
                  width: 185,
                  child: choice(
                    species[i],
                    i == chosen,
                    () => changeLook(() => prefs.setInt('hero', i)),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              swatchesFor('Fur'),
              swatchesFor('Scarf'),
              const Divider(),
              const Text(
                'Accessories',
                style: TextStyle(color: gold, fontWeight: FontWeight.bold),
              ),
              const Text(
                'Choose headwear and optional wings.',
                style: TextStyle(fontSize: 12),
              ),
              Wrap(
                spacing: 6,
                children: [
                  for (final item in items)
                    choice(
                      item,
                      a.wears(item),
                      () => changeLook(() => a.equip(item)),
                    ),
                ],
              ),
              for (final item in items)
                if (a.wears(item)) swatchesFor(item),
              TextButton(
                onPressed: () => changeLook(a.reset),
                child: const Text(
                  'Reset this look',
                  style: TextStyle(color: cream),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget? ifSelected(bool selected) =>
      selected ? const Icon(Icons.check, color: night, size: 17) : null;
  Widget choice(String label, bool active, VoidCallback onPressed) =>
      FilledButton(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          backgroundColor: active ? mint : const Color(0xff503777),
          foregroundColor: active ? night : cream,
        ),
        onPressed: onPressed,
        child: Text(label),
      );
}
