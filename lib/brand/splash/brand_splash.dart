import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:whats_in_store_app/brand/logo.dart';
import 'package:whats_in_store_app/brand/splash/splash_scene.dart';
import 'package:whats_in_store_app/brand/splash/splash_timeline.dart';

/// Which version of the splash plays when. `null` skips the splash.
/// Reduced-motion users always get [SplashMode.still].
class SplashPolicy {
  /// The first launch ever, and signed-out launches once [repeatAfter] has
  /// passed since the last time: likely someone new or returning.
  final SplashMode? intro;

  /// Every other launch.
  final SplashMode? everyday;

  /// How long before a signed-out launch may play the intro again.
  final Duration repeatAfter;

  const SplashPolicy({
    this.intro = SplashMode.full,
    this.everyday = SplashMode.short,
    this.repeatAfter = const Duration(days: 30),
  });

  SplashMode? pick({
    required DateTime? lastIntro,
    required bool signedIn,
    required DateTime now,
  }) {
    if (lastIntro == null) return intro;
    if (!signedIn && now.difference(lastIntro) >= repeatAfter) return intro;
    return everyday;
  }
}

/// Remembers when this device last played the intro.
abstract class SplashMemory {
  /// Null if it never has.
  Future<DateTime?> lastIntro();
  Future<void> markIntro();
}

/// Keeps a marker file in the app support directory; its modified time is
/// when the intro last played. If storage isn't available (e.g. on the web),
/// it reports "just now" so nobody gets the intro on every launch.
class FileSplashMemory implements SplashMemory {
  const FileSplashMemory();

  Future<File?> _marker() async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationSupportDirectory();
      return File('${dir.path}/splash_seen');
    } catch (_) {
      return null;
    }
  }

  @override
  Future<DateTime?> lastIntro() async {
    final f = await _marker();
    if (f == null) return DateTime.now();
    try {
      return f.existsSync() ? f.lastModifiedSync() : null;
    } catch (_) {
      return DateTime.now();
    }
  }

  @override
  Future<void> markIntro() async {
    try {
      final f = await _marker();
      await f?.create(recursive: true);
      await f?.setLastModified(DateTime.now());
    } catch (_) {}
  }
}

/// Shows the brand splash over [child] at launch. The app builds underneath
/// straight away, so the splash never delays loading; it just covers it,
/// then fades out. Tapping skips it.
class SplashGate extends StatefulWidget {
  final Widget child;

  /// Whether someone is signed in at launch. Only read when the app starts,
  /// so signing in or out later never replays the splash.
  final bool signedIn;
  final SplashPolicy policy;
  final SplashMemory memory;
  final LogoSpec spec;

  const SplashGate({
    super.key,
    required this.child,
    required this.signedIn,
    this.policy = const SplashPolicy(),
    this.memory = const FileSplashMemory(),
    this.spec = const LogoSpec(),
  });

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> with TickerProviderStateMixin {
  static const _fadeOut = Duration(milliseconds: 300);

  late final SplashScene _scene = SplashScene(widget.spec);
  AnimationController? _play;
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: _fadeOut,
    value: 1,
  );
  SplashMode? _mode;
  bool _done = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _start(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    }
  }

  Future<void> _start(bool reduceMotion) async {
    final signedIn = widget.signedIn;
    final lastIntro = await widget.memory.lastIntro();
    if (!mounted) return;
    final mode =
        reduceMotion
            ? SplashMode.still
            : widget.policy.pick(
              lastIntro: lastIntro,
              signedIn: signedIn,
              now: DateTime.now(),
            );
    if (mode == null) return _finish(immediately: true);
    if (mode == SplashMode.full) unawaited(widget.memory.markIntro());

    final controller = AnimationController(
      vsync: this,
      duration: Duration(microseconds: (_scene.duration(mode) * 1e6).round()),
    );
    controller.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
    setState(() {
      _mode = mode;
      _play = controller;
    });
    unawaited(controller.forward());
  }

  void _finish({bool immediately = false}) {
    if (_done || !mounted) return;
    _play?.stop();
    if (immediately) {
      setState(() => _done = true);
      return;
    }
    _fade.reverse().whenComplete(() {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _play?.dispose();
    _fade.dispose();
    _scene.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    final play = _play, mode = _mode;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(child: widget.child),
        FadeTransition(
          opacity: _fade,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _finish,
            child: Semantics(
              label: 'whatsinstore',
              hint: 'Tap to skip',
              child: ColoredBox(
                color: widget.spec.palette.white,
                child:
                    play == null || mode == null
                        ? null
                        : ValueListenableBuilder<Rect?>(
                          valueListenable: SplashTarget.rect,
                          builder:
                              (context, target, _) => CustomPaint(
                                size: Size.infinite,
                                painter: _SplashPainter(
                                  _scene,
                                  mode,
                                  play,
                                  target,
                                ),
                              ),
                        ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SplashPainter extends CustomPainter {
  final SplashScene scene;
  final SplashMode mode;
  final AnimationController play;

  /// The box the page's own logo sits in, in screen coordinates.
  final Rect? target;

  _SplashPainter(this.scene, this.mode, this.play, this.target)
    : super(repaint: play);

  @override
  void paint(Canvas canvas, Size size) {
    final t = play.value * scene.duration(mode);
    final logo = scene.logoRect;
    final aspect = logo.width / logo.height;

    // The page's logo, fitted into the box it reported (or centred if no
    // page shows one).
    final box = target;
    final Rect page;
    if (box != null) {
      final w = math.min(box.width, box.height * aspect);
      page = Rect.fromCenter(center: box.center, width: w, height: w / aspect);
    } else {
      final w = math.min(size.width * 0.75, 440.0);
      page = Rect.fromCenter(
        center: size.center(Offset.zero),
        width: w,
        height: w / aspect,
      );
    }

    // While the story plays, the whole scene (magnifier included) fits on
    // screen, centred horizontally and in line with the page's logo. At the
    // end it glides smoothly onto the page's logo, so the fade reveals the
    // same logo in the same place.
    final fit = math.min(
      size.width * 0.94 / scene.size.width,
      page.width / logo.width,
    );
    final story = Rect.fromCenter(
      center: Offset(size.width / 2, page.center.dy),
      width: logo.width * fit,
      height: logo.height * fit,
    );
    final glide = Curves.easeInOutCubic.transform(scene.landing(mode, t));
    final land = Rect.lerp(story, page, glide)!;

    final scale = land.width / logo.width;
    canvas.translate(
      land.left - logo.left * scale,
      land.top - logo.top * scale,
    );
    canvas.scale(scale);
    scene.paintMode(canvas, mode, t);
  }

  @override
  bool shouldRepaint(_SplashPainter old) =>
      old.scene != scene ||
      old.mode != mode ||
      old.play != play ||
      old.target != target;
}

/// Marks where a page shows the stacked logo, so the splash can end exactly
/// on top of it. Wrap the page's [BrandLogo] (stacked) in this.
class SplashTarget extends StatefulWidget {
  /// The current target box in screen coordinates, or null if none is shown.
  static final rect = ValueNotifier<Rect?>(null);

  final Widget child;
  const SplashTarget({super.key, required this.child});

  @override
  State<SplashTarget> createState() => _SplashTargetState();
}

class _SplashTargetState extends State<SplashTarget> {
  Rect? _reported;

  void _report(Duration _) {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box is RenderBox && box.hasSize && box.attached) {
      final r = box.localToGlobal(Offset.zero) & box.size;
      if (r != _reported) {
        _reported = r;
        SplashTarget.rect.value = r;
      }
    }
  }

  @override
  void dispose() {
    if (SplashTarget.rect.value == _reported) SplashTarget.rect.value = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback(_report);
    return widget.child;
  }
}
