import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:whats_in_store_app/brand/logo.dart';
import 'package:whats_in_store_app/brand/splash/splash_scene.dart';
import 'package:whats_in_store_app/brand/splash/splash_timeline.dart';

void main() {
  const timeline = SplashTimeline();

  test('stages run back to back for about 6.15 seconds', () {
    expect(timeline.total, closeTo(6.15, 1e-9));
    for (final s in SplashStage.values.skip(1)) {
      expect(timeline.start(s), timeline.end(SplashStage.values[s.index - 1]));
    }
    expect(timeline.stageAt(0), SplashStage.wordmark);
    expect(timeline.stageAt(2.0), SplashStage.focus);
    expect(timeline.stageAt(99), SplashStage.settle);
    expect(timeline.progress(SplashStage.scan, 0), 0);
    expect(timeline.progress(SplashStage.scan, 99), 1);
  });

  test('every moment of every mode paints', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    final scene = SplashScene(const LogoSpec());
    for (final mode in SplashMode.values) {
      final d = scene.duration(mode);
      for (var t = 0.0; t <= d + 0.05; t += 0.05) {
        final rec = ui.PictureRecorder();
        scene.paintMode(ui.Canvas(rec), mode, t);
        rec.endRecording().dispose();
      }
    }
    expect(scene.duration(SplashMode.short), closeTo(2.9, 1e-9));
    scene.dispose();
  });
}
