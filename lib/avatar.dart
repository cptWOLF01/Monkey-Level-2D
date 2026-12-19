import 'dart:ui';

import 'package:flutter/rendering.dart' show CustomPainter;
import 'package:shared_preferences/shared_preferences.dart';

const species = ['Monkey', 'Gorilla', 'Orangutan', 'Wukong'];
const items = ['Crown', 'Hat', 'Wings', 'Horns'];
const swatches = [
  Color(0xffa55027),
  Color(0xff494460),
  Color(0xffe96520),
  Color(0xfff8ad2b),
  Color(0xffff354f),
  Color(0xfffa71ba),
  Color(0xffa06aff),
  Color(0xff3388ee),
  Color(0xff20c6c6),
  Color(0xff72db57),
  Color(0xffffea80),
  Color(0xfffff3df),
];

class Avatar {
  final SharedPreferences prefs;
  Avatar(this.prefs);
  int get kind => prefs.getInt('hero') ?? 0;
  String key(String part) => 'hero.$kind.$part';
  int colorIndex(String part) =>
      prefs.getInt(key(part)) ??
      (part == 'Fur'
          ? kind
          : part == 'Scarf'
          ? 4
          : part == 'Wings'
          ? 11
          : 3);
  Color color(String part) => swatches[colorIndex(part)];
  bool wears(String item) => prefs.getBool(key('wear$item')) ?? false;
  void equip(String item) {
    final next = !wears(item);
    if (next && item != 'Wings') {
      for (final other in items.where((v) => v != 'Wings' && v != item)) {
        prefs.setBool(key('wear$other'), false);
      }
    }
    prefs.setBool(key('wear$item'), next);
  }

  void reset() {
    for (final k
        in prefs.getKeys().where((k) => k.startsWith('hero.$kind.')).toList()) {
      prefs.remove(k);
    }
  }
}

const bodies = [
  [
    '           ## ##    ',
    '         ##bb#bb#   ',
    '        #hbbbbbbb#  ',
    '       #hbbbfffffb# ',
    '      ##bbffkffkf#  ',
    '     #hf#bffkffkf#  ',
    '     #bf#bffffffff# ',
    ' ##   ##bbff#fff#f# ',
    '#rr###  #bbff###f#  ',
    ' ###rr##rrrrrrrr#   ',
    '    ##rr#bbbbbr#    ',
    ' ###  ##bhbfffb#    ',
    '#bb#   #bb#fff#b#   ',
    '#b##  #bff#fff#f#   ',
    '#b####bb##bbbb##    ',
    ' #bbbb##bb##bb#     ',
    '  #### #ff##fff#    ',
    '       #### ####    ',
  ],
  [
    '        ########   ',
    '       #hhbbbbbb#  ',
    '      #hbbbbbbsbb# ',
    '      #bssssssssb# ',
    '     ##bwwkksswk#  ',
    '     #bbssbbbbbbb# ',
    '      #bbsskskssb# ',
    '       #bssssssss# ',
    '  ##  ##bb######b# ',
    ' #rr##b#rrrrrrrr#  ',
    '  ##rr#hhbbssssbb# ',
    '    ##hhbbbsfsfsbb#',
    '   #hhbbbbbsfsfsbb#',
    '   #bbbbbb#ssssbbb#',
    '   #bbbbb#bbbb#bbb#',
    '   #ssss##bbbbb#ss#',
    '   ######ss##ss### ',
    '        #######    ',
  ],
  [
    '         # ## #    ',
    '       ##h#hh#b##  ',
    '      #hhbbbbbbbh# ',
    '     #hbbfffffffbb#',
    '    #hbbbfkkfffkfb#',
    '    #bbbfssssssssb#',
    '    #hbbfsfkkffksb#',
    '    #bbbffssssssfb#',
    '    #hbbbf######b# ',
    ' ### #bbrrrrrrrrb# ',
    '#rrr##hhbbbffbbbh# ',
    ' ###rhbbbbfffb#bb# ',
    '   ##bbb#bfff#bbb# ',
    '   #hbb#bbbbbb#bb# ',
    '   #bb#bb#bb#b#bb# ',
    '   #ff#bb#bb#b#ff# ',
    '   ###fff# #fff### ',
    '      ###   ###    ',
  ],
  [
    '       # ##  ##     ',
    '     ##b#hh##h#     ',
    '      #hhbbbbb##    ',
    '     #byyyyyyyyy#   ',
    '     ##bbfffffff#   ',
    '     #fbffkkffkk#   ',
    '      #bbffrrffrf#  ',
    '  ## ##bbfffffff#   ',
    ' #rr#  #bbf###f#    ',
    '  ##rr###rrrrrr#    ',
    '    ##rr#yybbyy#    ',
    ' ###  ##byyyyybb#   ',
    '#by#   #ffbrbbff#   ',
    '#b##  #b##yyyy##    ',
    '#b####bb#bbbbbb#    ',
    ' #bbbb##bb##bb#     ',
    '  #### #ff##fff#    ',
    '       #### ####    ',
  ],
];

void drawHero(Canvas c, Avatar a, bool stride) {
  final brush = Paint()..isAntiAlias = false;
  const black = Color(0xff21132e);
  final fur = a.color('Fur');
  final palette = {
    '#': black,
    'k': black,
    'b': fur,
    'f': const Color(0xffffce93),
    'h': Color.lerp(fur, const Color(0xffffffff), .34)!,
    's': const Color(0xff997873),
    'y': const Color(0xffffce3b),
    'w': const Color(0xffffffff),
    'r': a.color('Scarf'),
  };
  void pixels(List<String> rows, int x, int y, [String? part]) {
    if (part != null) {
      palette['a'] = a.color(part);
      palette['d'] = Color.lerp(a.color(part), black, .35)!;
    }
    for (int j = 0; j < rows.length; j++) {
      for (int i = 0; i < rows[j].length; i++) {
        final color = palette[rows[j][i]];
        if (color != null) {
          c.drawRect(
            Rect.fromLTWH((i + x).toDouble(), (j + y).toDouble(), 1, 1),
            brush..color = color,
          );
        }
      }
    }
  }

  if (a.wears('Wings')) {
    pixels(
      [
        '##        ',
        '#wa##     ',
        '#waaa###  ',
        ' #waaaaa# ',
        '#waaaaddd#',
        ' #aaadddd#',
        '  #adddd# ',
        '   #####  ',
      ],
      -14,
      stride ? -16 : -14,
      'Wings',
    );
  }
  pixels(bodies[a.kind], -12, -18);
  if (stride) pixels(['######', '#fff# ', '####  '], -7, -3);
  if (a.wears('Crown')) {
    pixels(
      [
        '#    #    #',
        '#a# #a# #a#',
        '#aa#aaa#aa#',
        '#aaawawaaa#',
        ' #ddddddd# ',
        '  #######  ',
      ],
      -4,
      -22,
      'Crown',
    );
  }
  if (a.wears('Hat')) {
    pixels(
      [
        '   #######   ',
        '  #waaaaaa#  ',
        '  #aaaaaaa#  ',
        '  #ddddddd#  ',
        '##aaaaaaaaa##',
        '#############',
      ],
      -6,
      -21,
      'Hat',
    );
  }
  if (a.wears('Horns')) {
    pixels(
      [
        '##       ##',
        '#a#     #a#',
        '#aa#   #aa#',
        ' #ad# #da# ',
        '  ### ###  ',
      ],
      -5,
      -21,
      'Horns',
    );
  }
}

class Portrait extends CustomPainter {
  Portrait(this.avatar);
  final Avatar avatar;
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 27;
    canvas.save();
    canvas.translate(size.width / 2 + scale * 2, size.height / 2 + scale * 11);
    canvas.scale(scale);
    drawHero(canvas, avatar, false);
    canvas.restore();
  }

  @override
  bool shouldRepaint(Portrait oldDelegate) => true;
}
