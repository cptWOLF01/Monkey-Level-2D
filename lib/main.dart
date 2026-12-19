import 'dart:math';
import 'dart:ui' as ui;

import 'avatar.dart';

import 'package:flame/game.dart';
import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'art.dart';
import 'room.dart';
part 'lobby.dart';
part 'trail.dart';

const playtest = bool.fromEnvironment('UNLOCK_ALL') && !sample;
final storage = Provider<SharedPreferences>(
  (ref) => throw StateError('Storage missing'),
);
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }
  final prefs = await SharedPreferences.getInstance();
  final room = await Room.load(sample ? 1 : prefs.getInt('unlocked') ?? 1);
  runApp(
    ProviderScope(
      overrides: [storage.overrideWithValue(prefs)],
      child: MaterialApp(
        title: 'Monkey Level',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(),
        home: Play(room),
      ),
    ),
  );
}

class Play extends ConsumerStatefulWidget {
  const Play(this.initial, {super.key});
  final Room initial;
  @override
  ConsumerState<Play> createState() => _PlayState();
}

class _PlayState extends ConsumerState<Play> with WidgetsBindingObserver {
  late final prefs = ref.read(storage);
  late final game = Arcade(widget.initial, refresh, Avatar(prefs));
  Room get r => game.room;
  String menu = 'Home';
  bool fromHome = true;
  void changeLook(VoidCallback fn) => setState(() {
    fn();
  });
  void back() => panel(
    fromHome
        ? 'Home'
        : r.won
        ? 'Level clear'
        : 'Pause',
  );
  bool get touch =>
      !kIsWeb ||
      [
        TargetPlatform.android,
        TargetPlatform.iOS,
      ].contains(defaultTargetPlatform) ||
      prefs.getBool('touch') == true;
  int get resumeLevel => sample ? 1 : prefs.getInt('unlocked') ?? 1;
  int get unlocked => sample
      ? 6
      : playtest
      ? 50
      : resumeLevel;
  String get savePrefix => sample
      ? 'sample.'
      : playtest
      ? 'playtest.'
      : '';
  int get deaths => prefs.getInt('${savePrefix}death${r.n}') ?? 0;
  int setting(String k) => prefs.getInt(k) ?? 1;
  Offset stick = Offset.zero;
  int? pointer;
  final keys = <LogicalKeyboardKey>{};
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(key);
    r.sound = effect;
    game.stopped = true;
    game.reduced = prefs.getBool('reduced') ?? false;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(key);
    audioQueue = audioQueue.then((_) async {
      await music?.dispose();
    });
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && menu.isEmpty) panel('Pause');
  }

  void refresh() {
    if (!mounted) return;
    if (r.won) {
      prefs.setBool('${savePrefix}clear${r.n}', true);
      if (!sample && !playtest) {
        prefs.setInt('unlocked', max(unlocked, min(50, r.n + 1)));
      }
      panel('Level clear');
    } else {
      setState(() {});
    }
  }

  Future<void> effect(int id) async {
    if (id == 9) {
      prefs.setInt('${savePrefix}death${r.n}', deaths + 1);
      if (prefs.getBool('haptic') ?? true) HapticFeedback.mediumImpact();
    }
    if (id == 9 || id == 11) refresh();
    if (!muted && (prefs.getBool('sound') ?? true)) {
      try {
        await FlameAudio.play(
          '$id.wav',
          volume: prefs.getDouble('volume') ?? .5,
        );
      } catch (e) {
        debugPrint('Audio unavailable: $e');
      }
    }
  }

  void panel(String name) {
    setState(() {
      if (name == 'Home') {
        fromHome = true;
      } else if (name.isEmpty || name == 'Pause' || name == 'Level clear') {
        fromHome = false;
      }
      menu = name;
      game.stopped = name.isNotEmpty;
      stick = r.aim = Offset.zero;
      pointer = null;
      r.held = false;
      keys.clear();
    });
    syncMusic();
  }

  bool get muted => prefs.getBool('muted') ?? false;
  AudioPlayer? music;
  int track = -1;
  Future<void> audioQueue = Future.value();
  void syncMusic() {
    audioQueue = audioQueue.then((_) async {
      if (!mounted) return;
      try {
        if (menu.isNotEmpty || muted || !(prefs.getBool('music') ?? true)) {
          if (music?.state == PlayerState.playing) {
            await music!.pause();
          }
          return;
        }
        final next = (r.n - 1) ~/ 10;
        final volume = prefs.getDouble('musicVolume') ?? .32;
        if (track != next || music == null) {
          await music?.dispose();
          music = null;
          music = await FlameAudio.loopLongAudio(
            'world$next.wav',
            volume: volume,
          );
          track = next;
        } else {
          await music!.setVolume(volume);
          if (music!.state != PlayerState.playing) {
            await music!.resume();
          }
        }
      } catch (e) {
        debugPrint('Music unavailable: $e');
      }
    });
  }

  Widget muteButton() => IconButton(
    tooltip: muted ? 'Unmute' : 'Mute',
    onPressed: () {
      setState(() {
        prefs.setBool('muted', !muted);
      });
      syncMusic();
    },
    icon: Icon(
      muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
      color: gold,
    ),
  );
  Widget pauseMenu() {
    Widget item(
      String title,
      IconData icon,
      VoidCallback tap, {
      bool primary = false,
    }) => FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: primary ? gold : const Color(0xff493176),
        foregroundColor: primary ? night : cream,
        minimumSize: Size(0, primary ? 48 : 42),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: tap,
      icon: Icon(icon, size: 21),
      label: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: primary ? 18 : 14,
        ),
      ),
    );
    return ColoredBox(
      color: const Color(0xb70e0623),
      child: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 420,
            margin: const EdgeInsets.all(8),
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
            decoration: BoxDecoration(
              color: night,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xff986ad4), width: 3),
              boxShadow: const [
                BoxShadow(color: Color(0xff120a27), offset: Offset(0, 6)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.pause_circle_filled_rounded,
                      color: gold,
                      size: 30,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'PAUSED',
                        style: TextStyle(
                          color: cream,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                          fontSize: 22,
                        ),
                      ),
                    ),
                    muteButton(),
                  ],
                ),
                Text(
                  'LEVEL ${r.n}   /   ${worlds[(r.n - 1) ~/ 10].toUpperCase()}',
                  style: const TextStyle(
                    color: mint,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        titles[r.n - 1],
                        style: const TextStyle(
                          color: cream,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    Text(
                      '🍎 ${r.count}/${r.route.length}     💀 $deaths',
                      style: const TextStyle(
                        color: cream,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                item(
                  'Resume',
                  Icons.play_arrow_rounded,
                  () => panel(''),
                  primary: true,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: item('Restart', Icons.refresh_rounded, restart),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: item(
                        'Levels',
                        Icons.map_rounded,
                        () => panel('Levels'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: item(
                        'Controls',
                        Icons.tune_rounded,
                        () => panel('Controls'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: item(
                        'Home',
                        Icons.home_rounded,
                        () => panel('Home'),
                      ),
                    ),
                  ],
                ),
                if (!touch)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text(
                      'Arrows / WASD   Move     Space   Jump     Shift   Dash',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xffceb6eb), fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> load(int n) async {
    if (n > unlocked || menu == 'Loading') return;
    if (n == r.n) {
      restart();
      return;
    }
    panel('Loading');
    try {
      final next = await Room.load(n);
      if (!mounted) return;
      game.room = next..sound = effect;
      panel('');
    } catch (e) {
      if (mounted) panel('Map unavailable');
    }
  }

  void restart() {
    r.reset();
    panel('');
  }

  bool key(KeyEvent e) {
    final k = e.logicalKey;
    if (e is KeyRepeatEvent) return false;
    final down = e is KeyDownEvent;
    if (k == LogicalKeyboardKey.escape && down && menu != 'Loading') {
      if (menu.isEmpty) {
        panel('Pause');
      } else if (menu == 'Pause') {
        panel('');
      } else if (menu != 'Home' && menu != 'Level clear') {
        back();
      }
      return true;
    }
    if (menu == 'Home' && down && k == LogicalKeyboardKey.enter) {
      load(resumeLevel);
      return true;
    }
    if (menu.isNotEmpty) return false;
    if (down) {
      keys.add(k);
    } else {
      keys.remove(k);
    }
    int has(LogicalKeyboardKey a, LogicalKeyboardKey b) =>
        keys.contains(a) || keys.contains(b) ? 1 : 0;
    final dir = Offset(
      (has(LogicalKeyboardKey.keyD, LogicalKeyboardKey.arrowRight) -
              has(LogicalKeyboardKey.keyA, LogicalKeyboardKey.arrowLeft))
          .toDouble(),
      (has(LogicalKeyboardKey.keyS, LogicalKeyboardKey.arrowDown) -
              has(LogicalKeyboardKey.keyW, LogicalKeyboardKey.arrowUp))
          .toDouble(),
    );
    r.aim = dir.distance > 0 ? dir / dir.distance : stick;
    if (k == LogicalKeyboardKey.space) {
      if (down) {
        r.jump();
      } else {
        r.held = false;
      }
    }
    if (down &&
        (k == LogicalKeyboardKey.shiftLeft ||
            k == LogicalKeyboardKey.shiftRight)) {
      r.rush();
    }
    if (down && k == LogicalKeyboardKey.keyR) restart();
    return true;
  }

  Widget joystick(double d) {
    void move(PointerEvent e) {
      if (pointer != e.pointer) return;
      final delta = e.localPosition - Offset(d / 2, d / 2);
      final a = (delta.direction / (pi / 4)).round() * pi / 4;
      setState(() {
        stick = r.aim =
            delta.distance < d * [.23, .15, .08][setting('Sensitivity')]
            ? Offset.zero
            : Offset.fromDirection(a);
      });
    }

    void release(PointerEvent e) {
      if (pointer != e.pointer) return;
      setState(() {
        pointer = null;
        stick = r.aim = Offset.zero;
      });
    }

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        pointer ??= e.pointer;
        move(e);
      },
      onPointerMove: move,
      onPointerCancel: release,
      onPointerUp: release,
      child: Container(
        width: d,
        height: d,
        decoration: ring(false),
        child: Stack(
          alignment: Alignment.center,
          children: [
            for (int i = 0; i < 8; i++)
              Transform.translate(
                offset: Offset.fromDirection(i * pi / 4, d * .39),
                child: Transform.rotate(
                  angle: i * pi / 4,
                  child: Icon(Icons.chevron_right, size: d * .2),
                ),
              ),
            Transform.translate(
              offset: stick * (d * .25),
              child: Container(
                width: d * .38,
                height: d * .38,
                decoration: ring(pointer != null),
              ),
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration ring(bool active) => BoxDecoration(
    shape: BoxShape.circle,
    color: active ? mint : ink.withAlpha(155),
    border: Border.all(color: Colors.white, width: 2),
  );
  Widget action(bool jump, double d) => Listener(
    onPointerDown: (_) {
      if (jump) {
        r.jump();
      } else {
        r.rush();
      }
      setState(() {});
    },
    onPointerCancel: (_) {
      if (jump) setState(() => r.held = false);
    },
    onPointerUp: (_) {
      if (jump) setState(() => r.held = false);
    },
    child: Container(
      width: d,
      height: d,
      decoration: ring(jump && r.held),
      child: Icon(
        jump
            ? Icons.arrow_upward_rounded
            : r.n < 7
            ? Icons.lock_outline
            : Icons.bolt_rounded,
        size: d * .6,
        color: jump && r.held
            ? ink
            : !jump && r.spent
            ? Colors.white30
            : Colors.white,
      ),
    ),
  );
  Widget button(String text, VoidCallback? onTap) => Padding(
    padding: const EdgeInsets.all(4),
    child: FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: mint,
        foregroundColor: ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
    ),
  );
  Widget settings() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        children: [
          const Text('Effects volume'),
          Expanded(
            child: Slider(
              value: prefs.getDouble('volume') ?? .5,
              onChanged: (v) => setState(() {
                prefs.setDouble('volume', v);
              }),
            ),
          ),
        ],
      ),
      Row(
        children: [
          const Text('Music volume'),
          Expanded(
            child: Slider(
              value: prefs.getDouble('musicVolume') ?? .32,
              onChanged: (v) => setState(() {
                prefs.setDouble('musicVolume', v);
              }),
            ),
          ),
          muteButton(),
        ],
      ),
      for (final k in ['Background', 'Platforms'])
        Row(
          children: [
            Expanded(child: Text(k)),
            DropdownButton<int>(
              value: prefs.getInt(k) ?? -1,
              items: [
                for (int i = -1; i < 5; i++)
                  DropdownMenuItem(
                    value: i,
                    child: Text(
                      i == -1
                          ? 'World default'
                          : ['Jungle', 'Temple', 'Lava', 'Ice', 'Nightmare'][i],
                    ),
                  ),
              ],
              onChanged: (i) => setState(() {
                if (i == -1) {
                  prefs.remove(k);
                } else {
                  prefs.setInt(k, i!);
                }
              }),
            ),
          ],
        ),
      for (final k in ['Joystick', 'Buttons', 'Sensitivity', 'Opacity'])
        Row(
          children: [
            Expanded(child: Text(k)),
            DropdownButton<int>(
              value: setting(k),
              items: [
                for (int i = 0; i < 3; i++)
                  DropdownMenuItem(
                    value: i,
                    child: Text(
                      (k == 'Sensitivity'
                          ? ['Low', 'Medium', 'High']
                          : k == 'Opacity'
                          ? ['25%', '40%', '80%']
                          : ['Small', 'Medium', 'Big'])[i],
                    ),
                  ),
              ],
              onChanged: (i) => setState(() {
                prefs.setInt(k, i!);
              }),
            ),
          ],
        ),
      for (final pair in [
        ('sound', 'Sound effects'),
        ('music', 'Music'),
        ('haptic', 'Vibration'),
        ('left', 'Left-handed controls'),
        ('reduced', 'Reduce scenery motion'),
        if (kIsWeb) ('touch', 'Show touch controls'),
      ])
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(pair.$2),
          value:
              prefs.getBool(pair.$1) ??
              (['sound', 'haptic', 'music'].contains(pair.$1)),
          onChanged: (b) => setState(() {
            prefs.setBool(pair.$1, b);
            if (pair.$1 == 'reduced') game.reduced = b;
          }),
        ),
      button('Reset controls', () {
        for (final k in [
          'Joystick',
          'Buttons',
          'Sensitivity',
          'Opacity',
          'touch',
          'haptic',
          'left',
          'volume',
          'musicVolume',
          'music',
          'muted',
          'Platforms',
          'Background',
          'sound',
          'reduced',
        ]) {
          prefs.remove(k);
        }
        setState(() {
          game.reduced = false;
        });
      }),
    ],
  );

  bool cleared(int n) => prefs.getBool('${savePrefix}clear$n') ?? false;
  Widget overlay() => menu == 'Pause'
      ? pauseMenu()
      : ColoredBox(
          color: const Color(0x990f0820),
          child: Center(
            child: SingleChildScrollView(
              child: Container(
                width: menu == 'Character' ? 720 : 410,
                padding: const EdgeInsets.all(18),
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ink,
                  border: Border.all(color: cream, width: 2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      menu.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 22,
                        color: mint,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (menu == 'Character')
                      wardrobe()
                    else if (menu == 'Controls' || menu == 'Settings')
                      Material(color: ink, child: settings())
                    else if (menu != 'Loading') ...[
                      Text(
                        'Lv ${r.n}   •   ${titles[r.n - 1]}   •   $deaths deaths',
                      ),
                      const SizedBox(height: 10),
                      if (!touch)
                        const Text(
                          'WASD / arrows   Move     Space   Jump\nShift   Dash     R   Retry     Esc   Pause',
                          textAlign: TextAlign.center,
                        ),
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          if (!r.won)
                            button('Resume', () => panel(''))
                          else if (r.n < (sample ? 6 : 50))
                            button('Next level', () => load(r.n + 1))
                          else
                            const Text(
                              sample
                                  ? 'Sample complete!'
                                  : 'All 50 levels complete!',
                            ),
                          button('Restart', restart),
                          button('Levels', () => panel('Levels')),
                          button('Controls', () => panel('Controls')),
                          button('Home', () => panel('Home')),
                        ],
                      ),
                    ],
                    if ([
                      'Controls',
                      'Character',
                      'Settings',
                    ].contains(menu))
                      button('Back', back),
                  ],
                ),
              ),
            ),
          ),
        );
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ink,
    body: LayoutBuilder(
      builder: (context, b) {
        final left = prefs.getBool('left') ?? false;
        final h = min(b.maxWidth / 1.78, b.maxHeight);
        final inset = max(0.0, (b.maxHeight - h) / 2);
        final d = (h * [.15, .185, .215][setting('Buttons')]).clamp(
          44.0,
          104.0,
        );
        final j = (h * [.24, .30, .35][setting('Joystick')]).clamp(78.0, 172.0);
        return Stack(
          fit: StackFit.expand,
          children: [
            GameWidget(game: game),
            SafeArea(
              child: Stack(
                children: [
                  Positioned(
                    right: 10,
                    top: 5 + inset,
                    child: Container(
                      decoration: BoxDecoration(
                        color: ink,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: cream, width: 2),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Levels',
                            onPressed: () => panel('Levels'),
                            icon: const Icon(Icons.map_rounded, color: mint),
                          ),
                          const Text('💀', style: TextStyle(fontSize: 17)),
                          Text(
                            ' $deaths',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: cream,
                            ),
                          ),
                          muteButton(),
                          IconButton(
                            tooltip: 'Pause',
                            icon: const Icon(Icons.pause_rounded),
                            onPressed: () => panel('Pause'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (touch)
                    Positioned.fill(
                      child: Opacity(
                        opacity: [.25, .4, .8][setting('Opacity')],
                        child: Stack(
                          children: [
                            Positioned(
                              left: left ? null : 16,
                              right: left ? 16 : null,
                              bottom: 10 + inset,
                              child: joystick(j),
                            ),
                            Positioned(
                              right: left ? null : 14,
                              left: left ? 14 : null,
                              bottom: d * .66 + inset,
                              child: action(true, d),
                            ),
                            Positioned(
                              right: left ? null : d + 22,
                              left: left ? d + 22 : null,
                              bottom: 10 + inset,
                              child: action(false, d * .92),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (fromHome)
              Lobby(
                level: resumeLevel,
                open: panel,
                play: () => load(resumeLevel),
              ),
            if (menu == 'Levels')
              _Trail(
                key: ValueKey((b.maxWidth, b.maxHeight)),
                play: this,
                width: b.maxWidth,
                height: b.maxHeight,
              )
            else if (menu.isNotEmpty && menu != 'Home')
              overlay(),
            if ((!fromHome || menu == "Character") &&
                b.maxHeight > b.maxWidth &&
                (b.maxWidth < 550 || !kIsWeb))
              const ColoredBox(
                color: ink,
                child: Center(child: Text('Rotate your device to landscape')),
              ),
          ],
        );
      },
    ),
  );
}
