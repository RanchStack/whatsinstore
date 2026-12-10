/// The splash story, in order: search → discover → reveal → locate.
enum SplashStage {
  wordmark('Wordmark appears'),
  scan('Magnifier scans'),
  focus('Finds the period'),
  reveal('Period becomes a box'),
  open('Box opens'),
  emerge('Bag emerges'),
  lift('Magnifier lifts'),
  morph('Becomes the pin'),
  settle('Glides into place');

  final String label;
  const SplashStage(this.label);
}

/// How long each [SplashStage] lasts, in seconds. A frame is a pure function
/// of time on this timeline, which is what makes scrubbing, slow motion and
/// jumping to a stage trivial.
class SplashTimeline {
  /// Durations in [SplashStage] order.
  final List<double> durations;

  const SplashTimeline([this.durations = _defaults]);

  static const _defaults = [0.25, 1.45, 0.35, 0.6, 0.5, 1.1, 0.7, 0.6, 0.6];

  /// The short version: one quick sweep, the period pops straight into the
  /// bag (no box: reveal and open take no time), then lift, pin and glide.
  static const quick = SplashTimeline([
    0.05, 0.6, 0.1, 0, 0, 0.2, 0.35, 0.25, 0.25, //
  ]);

  /// Whether the bag arrives in a box or straight from the period.
  bool get hasBox => durations[SplashStage.reveal.index] > 0;

  double get total => durations.fold(0, (a, b) => a + b);

  double start(SplashStage stage) {
    var t = 0.0;
    for (var i = 0; i < stage.index; i++) {
      t += durations[i];
    }
    return t;
  }

  double end(SplashStage stage) => start(stage) + durations[stage.index];

  /// Progress through [stage] at time [t], clamped to 0–1.
  double progress(SplashStage stage, double t) {
    final d = durations[stage.index];
    if (d <= 0) return t >= start(stage) ? 1 : 0;
    return ((t - start(stage)) / d).clamp(0.0, 1.0);
  }

  /// The stage playing at time [t].
  SplashStage stageAt(double t) {
    for (final s in SplashStage.values) {
      if (t < end(s)) return s;
    }
    return SplashStage.settle;
  }
}

/// Which version of the splash to play.
enum SplashMode {
  /// The whole story (about 6.2s). Meant for new and returning
  /// people (see SplashPolicy).
  full,

  /// A quick magnifier sweep that finds the bag and becomes the pin, without
  /// the box (about 1.8s). Meant for everyday launches.
  short,

  /// The final logo, faded in. For reduced-motion users.
  still,
}
