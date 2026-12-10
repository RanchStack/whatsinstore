// Exports the static brand assets from the same code the app draws them
// with. Skipped in normal test runs; regenerate with:
//
//   EXPORT_BRAND=1 flutter test test/brand/export_brand_assets_test.dart
//
// Writes:
//   branding/                      logos and icons for other uses
//   ios/.../AppIcon.appiconset/    iOS app icons (opaque, as Apple requires)
//   android/.../mipmap-*/          Android adaptive + legacy launcher icons
//   web/favicon.png, web/icons/    web favicon and PWA icons
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_in_store_app/brand/brand_palette.dart';
import 'package:whats_in_store_app/brand/logo.dart';

const _palette = BrandPalette();

/// The app icon: indigo pin and bag on white. If
/// this changes, change ic_launcher_background.xml (Android) to match.
const _appIconSurface = LogoSurface.lightMono;

void main() {
  final skip = !Platform.environment.containsKey('EXPORT_BRAND');

  testWidgets('export brand assets', skip: skip, (tester) async {
    await tester.runAsync(() async {
      final font = FontLoader('Nunito')..addFont(
        Future.value(
          ByteData.sublistView(
            File('assets/fonts/Nunito.ttf').readAsBytesSync(),
          ),
        ),
      );
      await font.load();
    });
    tester.view.physicalSize = const Size(4000, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final r = _Renderer(tester);

    // Logos for other uses, on transparent backgrounds.
    Directory('branding').createSync();
    for (final (name, surface) in [
      ('', LogoSurface.light),
      ('-on-indigo', LogoSurface.indigo),
    ]) {
      await r.logo(
        'branding/logo-stacked$name.png',
        LogoVariant.stacked,
        surface,
        width: 2400,
      );
      await r.logo(
        'branding/logo-horizontal$name.png',
        LogoVariant.horizontal,
        surface,
        width: 3000,
      );
      await r.logo(
        'branding/icon$name.png',
        LogoVariant.icon,
        surface,
        height: 1024,
      );
    }
    await r.logo(
      'branding/search-symbol.png',
      LogoVariant.search,
      LogoSurface.light,
      height: 1024,
    );
    await r.tile(
      'branding/app-icon-indigo-1024.png',
      1024,
      LogoSurface.indigo,
      markHeight: 0.7,
    );
    await r.tile(
      'branding/app-icon-white-1024.png',
      1024,
      _appIconSurface,
      markHeight: 0.7,
    );

    // iOS: full-bleed, opaque squares (iOS rounds the corners itself).
    const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final contents = jsonDecode(File('$ios/Contents.json').readAsStringSync());
    for (final image in contents['images'] as List) {
      final points = double.parse((image['size'] as String).split('x').first);
      final scale = double.parse(
        (image['scale'] as String).replaceAll('x', ''),
      );
      await r.tile(
        '$ios/${image['filename']}',
        (points * scale).round(),
        _appIconSurface,
        markHeight: 0.7,
      );
    }

    // Android: an adaptive icon (white background colour + the mark as a
    // transparent foreground inside the 66dp safe zone), plus legacy squares.
    const res = 'android/app/src/main/res';
    for (final (density, scale) in [
      ('mdpi', 1.0),
      ('hdpi', 1.5),
      ('xhdpi', 2.0),
      ('xxhdpi', 3.0),
      ('xxxhdpi', 4.0),
    ]) {
      await r.tile(
        '$res/mipmap-$density/ic_launcher.png',
        (48 * scale).round(),
        _appIconSurface,
        markHeight: 0.7,
      );
      await r.tile(
        '$res/mipmap-$density/ic_launcher_foreground.png',
        (108 * scale).round(),
        _appIconSurface,
        markHeight: 0.57,
        transparent: true,
      );
    }

    // Web: favicon and PWA icons (maskable ones keep the mark in the safe circle).
    await r.tile('web/favicon.png', 32, _appIconSurface, markHeight: 0.78);
    for (final size in [192, 512]) {
      await r.tile(
        'web/icons/Icon-$size.png',
        size,
        _appIconSurface,
        markHeight: 0.7,
      );
      await r.tile(
        'web/icons/Icon-maskable-$size.png',
        size,
        _appIconSurface,
        markHeight: 0.62,
      );
    }
  });
}

class _Renderer {
  final WidgetTester tester;
  _Renderer(this.tester);

  /// A logo at an exact width or height, on a transparent background.
  Future<void> logo(
    String path,
    LogoVariant variant,
    LogoSurface surface, {
    double? width,
    double? height,
  }) async {
    final image = await _render(
      SizedBox(
        width: width,
        height: height,
        child: BrandLogo(variant: variant, surface: surface),
      ),
    );
    _write(path, await _png(image, opaque: false));
  }

  /// A square icon tile: the pin centred at [markHeight] of the side, on the
  /// surface colour (or transparent, for Android's adaptive foreground).
  Future<void> tile(
    String path,
    int size,
    LogoSurface surface, {
    required double markHeight,
    bool transparent = false,
  }) async {
    final s = size.toDouble();
    final image = await _render(
      Container(
        width: s,
        height: s,
        color:
            transparent
                ? null
                : (surface == LogoSurface.indigo
                    ? _palette.indigo
                    : _palette.white),
        alignment: Alignment.center,
        child: SizedBox(
          height: s * markHeight,
          child: BrandLogo(variant: LogoVariant.icon, surface: surface),
        ),
      ),
    );
    _write(path, await _png(image, opaque: !transparent));
  }

  Future<ui.Image> _render(Widget child) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(key: key, child: child),
        ),
      ),
    );
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    return (await tester.runAsync(() => boundary.toImage()))!;
  }

  /// PNG bytes. Opaque images are written as RGB with no alpha channel,
  /// which App Store Connect requires for app icons.
  Future<Uint8List> _png(ui.Image image, {required bool opaque}) async {
    if (!opaque) {
      final data = await tester.runAsync(
        () => image.toByteData(format: ui.ImageByteFormat.png),
      );
      return data!.buffer.asUint8List();
    }
    final rgba =
        (await tester.runAsync(
          () => image.toByteData(format: ui.ImageByteFormat.rawStraightRgba),
        ))!;
    return _encodeRgbPng(image.width, image.height, rgba.buffer.asUint8List());
  }

  void _write(String path, Uint8List bytes) {
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);
    // ignore: avoid_print
    print('wrote $path');
  }
}

Uint8List _encodeRgbPng(int width, int height, Uint8List rgba) {
  final raw = BytesBuilder();
  for (var y = 0; y < height; y++) {
    raw.addByte(0); // no filter
    for (var x = 0; x < width; x++) {
      final i = (y * width + x) * 4;
      raw.add([rgba[i], rgba[i + 1], rgba[i + 2]]);
    }
  }
  final out = BytesBuilder()..add([137, 80, 78, 71, 13, 10, 26, 10]);
  void chunk(String type, List<int> data) {
    final typed = [...ascii.encode(type), ...data];
    out
      ..add(_u32(data.length))
      ..add(typed)
      ..add(_u32(_crc32(typed)));
  }

  chunk('IHDR', [..._u32(width), ..._u32(height), 8, 2, 0, 0, 0]);
  chunk('IDAT', ZLibEncoder().convert(raw.takeBytes()));
  chunk('IEND', const []);
  return out.takeBytes();
}

List<int> _u32(int v) => [
  (v >> 24) & 255,
  (v >> 16) & 255,
  (v >> 8) & 255,
  v & 255,
];

int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final b in bytes) {
    crc ^= b;
    for (var k = 0; k < 8; k++) {
      crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}
