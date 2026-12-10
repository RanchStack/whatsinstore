import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:whats_in_store_app/brand/logo.dart';
import 'package:whats_in_store_app/brand/splash/splash_scene.dart';
import 'package:whats_in_store_app/brand/splash/splash_timeline.dart';
import 'package:whats_in_store_app/theme.dart';

/// Plays the splash with debugging controls: play/pause, replay, speed,
/// scrubbing, jumping to (and looping) a single stage, and the three modes.
class SplashPlayer extends StatefulWidget {
  final LogoSpec spec;
  const SplashPlayer({super.key, required this.spec});

  @override
  State<SplashPlayer> createState() => _SplashPlayerState();
}

class _SplashPlayerState extends State<SplashPlayer>
    with SingleTickerProviderStateMixin {
  static const _speeds = [0.1, 0.25, 0.5, 1.0, 2.0];

  late SplashScene _scene = SplashScene(widget.spec);
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  SplashMode _mode = SplashMode.full;
  double _t = 0;
  double _speed = 1;
  bool _playing = false;
  SplashStage? _loopStage;

  double get _duration => _scene.duration(_mode);

  @override
  void initState() {
    super.initState();
    _play(from: 0);
  }

  @override
  void didUpdateWidget(SplashPlayer old) {
    super.didUpdateWidget(old);
    if (old.spec != widget.spec) {
      _scene.dispose();
      _scene = SplashScene(widget.spec);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _scene.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    setState(() {
      _t += dt * _speed;
      final loop = _loopStage;
      if (loop != null && _mode == SplashMode.full) {
        final tl = _scene.timeline;
        if (_t >= tl.end(loop)) _t = tl.start(loop);
      } else if (_t >= _duration) {
        _t = _duration;
        _pause();
      }
    });
  }

  void _play({double? from}) {
    if (from != null) _t = from;
    if (_t >= _duration) _t = 0;
    _playing = true;
    _last = Duration.zero;
    if (_ticker.isActive) _ticker.stop();
    _ticker.start();
  }

  void _pause() {
    _playing = false;
    _ticker.stop();
  }

  void _toggle() => setState(() => _playing ? _pause() : _play());

  void _replay() => setState(() {
    _loopStage = null;
    _play(from: 0);
  });

  void _jumpTo(SplashStage stage) => setState(() {
    _mode = SplashMode.full;
    _loopStage = _loopStage == stage ? null : stage;
    _play(from: _scene.timeline.start(stage));
  });

  @override
  Widget build(BuildContext context) {
    final tl = _scene.timeline;
    final stage = _mode == SplashMode.full ? tl.stageAt(_t) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 380,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.all(16),
          child: FittedBox(
            child: CustomPaint(
              size: _scene.size,
              painter: _ScenePainter(_scene, _mode, _t),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            IconButton.filled(
              tooltip: _playing ? 'Pause' : 'Play',
              onPressed: _toggle,
              icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
            ),
            IconButton(
              tooltip: 'Replay',
              onPressed: _replay,
              icon: const Icon(Icons.replay),
            ),
            IconButton(
              tooltip: 'Final frame',
              onPressed:
                  () => setState(() {
                    _pause();
                    _t = _duration;
                  }),
              icon: const Icon(Icons.skip_next),
            ),
            Expanded(
              child: Slider(
                value: _t.clamp(0, _duration),
                max: _duration,
                onChanged:
                    (v) => setState(() {
                      _pause();
                      _t = v;
                    }),
              ),
            ),
            SizedBox(
              width: 96,
              child: Text(
                '${_t.toStringAsFixed(2)} / ${_duration.toStringAsFixed(2)}s',
                style: const TextStyle(
                  fontSize: 12,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SegmentedButton<SplashMode>(
              segments: const [
                ButtonSegment(value: SplashMode.full, label: Text('Full')),
                ButtonSegment(value: SplashMode.short, label: Text('Short')),
                ButtonSegment(
                  value: SplashMode.still,
                  label: Text('Reduced motion'),
                ),
              ],
              selected: {_mode},
              onSelectionChanged:
                  (s) => setState(() {
                    _mode = s.first;
                    _loopStage = null;
                    _play(from: 0);
                  }),
            ),
            SegmentedButton<double>(
              segments: [
                for (final s in _speeds)
                  ButtonSegment(value: s, label: Text('${s}x')),
              ],
              selected: {_speed},
              onSelectionChanged: (s) => setState(() => _speed = s.first),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Stages: tap to jump there and loop it; tap again to stop looping.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final s in SplashStage.values)
              FilterChip(
                label: Text('${s.index + 1}. ${s.label}'),
                selected: s == _loopStage,
                showCheckmark: false,
                side: BorderSide(
                  color: s == stage ? AppColors.primary : AppColors.line,
                  width: s == stage ? 2 : 1,
                ),
                onSelected: (_) => _jumpTo(s),
              ),
          ],
        ),
      ],
    );
  }
}

class _ScenePainter extends CustomPainter {
  final SplashScene scene;
  final SplashMode mode;
  final double t;
  _ScenePainter(this.scene, this.mode, this.t);

  @override
  void paint(Canvas canvas, Size size) => scene.paintMode(canvas, mode, t);

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.scene != scene || old.mode != mode || old.t != t;
}
