// Brand lab: a development-only screen for refining the logo. Not part of the
// app; run it on its own with
//
//   flutter run -d chrome -t lib/brand_lab/main.dart
//   (or -d macos)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:whats_in_store_app/brand/brand_palette.dart';
import 'package:whats_in_store_app/brand/geometry/shopping_bag.dart';
import 'package:whats_in_store_app/brand/logo.dart';
import 'package:whats_in_store_app/brand/wordmark.dart';
import 'package:whats_in_store_app/brand_lab/controls.dart';
import 'package:whats_in_store_app/brand_lab/splash_player.dart';
import 'package:whats_in_store_app/theme.dart';

void main() => runApp(
  MaterialApp(
    title: 'whatsinstore. brand lab',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: const BrandLabPage(),
  ),
);

class BrandLabPage extends StatefulWidget {
  const BrandLabPage({super.key});

  @override
  State<BrandLabPage> createState() => _BrandLabPageState();
}

class _BrandLabPageState extends State<BrandLabPage> {
  LogoSpec _spec = const LogoSpec();

  void _set(LogoSpec s) => setState(() => _spec = s);
  void _bag(ShoppingBag b) => _set(_spec.copyWith(bag: b));
  void _word(WordmarkStyle w) => _set(_spec.copyWith(wordmark: w));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Row(
        children: [
          Expanded(child: _Preview(spec: _spec)),
          const VerticalDivider(width: 1),
          SizedBox(width: 340, child: _controls()),
        ],
      ),
    );
  }

  Widget _controls() {
    final s = _spec, b = s.bag, w = s.wordmark, p = s.palette;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _set(const LogoSpec()),
                child: const Text('Reset'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: specToDart(s)));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Spec copied as Dart')),
                  );
                },
                child: const Text('Copy spec'),
              ),
            ),
          ],
        ),
        const _Heading('Colours'),
        ColorField(
          label: 'Indigo',
          value: p.indigo,
          onChanged: (c) => _set(s.copyWith(palette: p.copyWith(indigo: c))),
        ),
        ColorField(
          label: 'Golden yellow',
          value: p.yellow,
          onChanged: (c) => _set(s.copyWith(palette: p.copyWith(yellow: c))),
        ),
        ColorField(
          label: 'White',
          value: p.white,
          onChanged: (c) => _set(s.copyWith(palette: p.copyWith(white: c))),
        ),

        const _Heading('Location pin'),
        LabSlider(
          label: 'Thickness',
          value: s.ringThickness,
          min: 0.15,
          max: 0.45,
          onChanged: (v) => _set(s.copyWith(ringThickness: v)),
        ),
        LabSlider(
          label: 'Length',
          value: s.pinLength,
          min: 1.3,
          max: 2.4,
          onChanged: (v) => _set(s.copyWith(pinLength: v)),
        ),
        LabSlider(
          label: 'Curvature',
          value: s.pinCurvature,
          min: 0,
          max: 0.8,
          onChanged: (v) => _set(s.copyWith(pinCurvature: v)),
        ),
        LabSlider(
          label: 'Tip roundness',
          value: s.pinTipRadius,
          min: 0.02,
          max: 0.6,
          onChanged: (v) => _set(s.copyWith(pinTipRadius: v)),
        ),

        const _Heading('Magnifying glass'),
        LabSlider(
          label: 'Handle width',
          value: s.handleWidth,
          min: 0.25,
          max: 0.7,
          onChanged: (v) => _set(s.copyWith(handleWidth: v)),
        ),
        LabSlider(
          label: 'Handle length',
          value: s.handleLength,
          min: 1.6,
          max: 2.8,
          onChanged: (v) => _set(s.copyWith(handleLength: v)),
        ),

        const _Heading('Shopping bag'),
        LabSlider(
          label: 'Size',
          value: b.size,
          min: 0.4,
          max: 0.85,
          onChanged: (v) => _bag(b.copyWith(size: v)),
        ),
        LabSlider(
          label: 'Height / width',
          value: b.aspect,
          min: 0.6,
          max: 1.15,
          onChanged: (v) => _bag(b.copyWith(aspect: v)),
        ),
        LabSlider(
          label: 'Corner radius',
          value: b.cornerRadius,
          min: 0,
          max: 0.25,
          onChanged: (v) => _bag(b.copyWith(cornerRadius: v)),
        ),
        LabSlider(
          label: 'Vertical position',
          value: b.offsetY,
          min: -0.3,
          max: 0.3,
          onChanged: (v) => _bag(b.copyWith(offsetY: v)),
        ),
        LabSlider(
          label: 'Handle span',
          value: b.handleSpan,
          min: 0.25,
          max: 0.8,
          onChanged: (v) => _bag(b.copyWith(handleSpan: v)),
        ),
        LabSlider(
          label: 'Handle height',
          value: b.handleHeight,
          min: 0.12,
          max: 0.5,
          onChanged: (v) => _bag(b.copyWith(handleHeight: v)),
        ),
        LabSlider(
          label: 'Handle thickness',
          value: b.handleStroke,
          min: 0.04,
          max: 0.16,
          decimals: 3,
          onChanged: (v) => _bag(b.copyWith(handleStroke: v)),
        ),
        LabSlider(
          label: 'Dot size',
          value: b.dotRadius,
          min: 0.02,
          max: 0.1,
          decimals: 3,
          onChanged: (v) => _bag(b.copyWith(dotRadius: v)),
        ),
        LabSlider(
          label: 'Dot inset',
          value: b.dotInset,
          min: 0.06,
          max: 0.3,
          onChanged: (v) => _bag(b.copyWith(dotInset: v)),
        ),

        const _Heading('Wordmark'),
        LabSlider(
          label: 'Weight',
          value: w.weight,
          min: 500,
          max: 1000,
          decimals: 0,
          onChanged: (v) => _word(w.copyWith(weight: v.roundToDouble())),
        ),
        LabSlider(
          label: 'Letter spacing (em)',
          value: w.letterSpacing,
          min: -0.08,
          max: 0.06,
          decimals: 3,
          onChanged: (v) => _word(w.copyWith(letterSpacing: v)),
        ),

        const _Heading('Layout'),
        LabSlider(
          label: 'Stacked: icon size',
          value: s.stackedIconSize,
          min: 1.2,
          max: 3,
          onChanged: (v) => _set(s.copyWith(stackedIconSize: v)),
        ),
        LabSlider(
          label: 'Stacked: icon–wordmark gap',
          value: s.stackedGap,
          min: 0,
          max: 0.8,
          onChanged: (v) => _set(s.copyWith(stackedGap: v)),
        ),
        LabSlider(
          label: 'Horizontal: icon size',
          value: s.horizontalIconSize,
          min: 0.8,
          max: 2,
          onChanged: (v) => _set(s.copyWith(horizontalIconSize: v)),
        ),
        LabSlider(
          label: 'Horizontal: icon–wordmark gap',
          value: s.horizontalGap,
          min: 0.05,
          max: 0.6,
          onChanged: (v) => _set(s.copyWith(horizontalGap: v)),
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;
  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 4),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: AppColors.muted,
      ),
    ),
  );
}

class _Preview extends StatelessWidget {
  final LogoSpec spec;
  const _Preview({required this.spec});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        const _Section('Splash animation'),
        SplashPlayer(spec: spec),

        const _Section('Primary stacked logo'),
        SizedBox(height: 340, child: BrandLogo(spec: spec)),

        const _Section('Horizontal logo'),
        Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            height: 96,
            child: BrandLogo(spec: spec, variant: LogoVariant.horizontal),
          ),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            height: 36,
            child: BrandLogo(spec: spec, variant: LogoVariant.horizontal),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: spec.palette.indigo,
            borderRadius: BorderRadius.circular(12),
          ),
          child: BrandLogo(
            spec: spec,
            variant: LogoVariant.horizontal,
            surface: LogoSurface.indigo,
          ),
        ),

        const _Section('Icon and search symbol'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SizedBox(
              height: 200,
              child: BrandLogo(spec: spec, variant: LogoVariant.icon),
            ),
            const SizedBox(width: 48),
            SizedBox(
              height: 200,
              child: BrandLogo(spec: spec, variant: LogoVariant.search),
            ),
          ],
        ),

        const _Section('Small sizes'),
        Wrap(
          spacing: 20,
          runSpacing: 16,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            for (final px in [16.0, 20.0, 24.0, 32.0, 48.0, 64.0])
              _Sized(
                px,
                child: BrandLogo(spec: spec, variant: LogoVariant.icon),
              ),
            _AppIconTile(spec: spec, label: 'app icon · white'),
            _AppIconTile(
              spec: spec,
              label: 'app icon · indigo',
              inverted: true,
            ),
          ],
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String text;
  const _Section(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 40, bottom: 16),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

/// An icon at an exact pixel height, labelled.
class _Sized extends StatelessWidget {
  final double px;
  final Widget child;
  const _Sized(this.px, {required this.child});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(height: px, child: child),
      const SizedBox(height: 6),
      Text(
        '${px.round()}px',
        style: const TextStyle(fontSize: 11, color: AppColors.muted),
      ),
    ],
  );
}

/// The icon on a rounded app-icon tile: indigo pin on white, or (inverted)
/// white pin and bag on indigo.
class _AppIconTile extends StatelessWidget {
  final LogoSpec spec;
  final String label;
  final bool inverted;
  const _AppIconTile({
    required this.spec,
    required this.label,
    this.inverted = false,
  });

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 96,
        height: 96,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: inverted ? spec.palette.indigo : spec.palette.white,
          borderRadius: BorderRadius.circular(22),
          border: inverted ? null : Border.all(color: AppColors.line),
        ),
        child: BrandLogo(
          spec: spec,
          variant: LogoVariant.icon,
          surface: inverted ? LogoSurface.indigo : LogoSurface.lightMono,
        ),
      ),
      const SizedBox(height: 6),
      Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
    ],
  );
}

/// The spec as Dart source, to paste in as the approved defaults.
String specToDart(LogoSpec s) {
  String n(double v) => v.toStringAsFixed(3);
  String c(Color v) => 'Color(0xFF${hexOf(v).substring(1)})';
  final b = s.bag, w = s.wordmark;
  return '''const LogoSpec(
  palette: BrandPalette(indigo: ${c(s.palette.indigo)}, yellow: ${c(s.palette.yellow)}, white: ${c(s.palette.white)}),
  ringThickness: ${n(s.ringThickness)},
  pinLength: ${n(s.pinLength)},
  pinCurvature: ${n(s.pinCurvature)},
  pinTipRadius: ${n(s.pinTipRadius)},
  handleWidth: ${n(s.handleWidth)},
  handleLength: ${n(s.handleLength)},
  bag: ShoppingBag(
    size: ${n(b.size)},
    aspect: ${n(b.aspect)},
    cornerRadius: ${n(b.cornerRadius)},
    offsetY: ${n(b.offsetY)},
    handleSpan: ${n(b.handleSpan)},
    handleHeight: ${n(b.handleHeight)},
    handleStroke: ${n(b.handleStroke)},
    dotRadius: ${n(b.dotRadius)},
    dotInset: ${n(b.dotInset)},
  ),
  wordmark: WordmarkStyle(weight: ${w.weight.round()}, letterSpacing: ${n(w.letterSpacing)}),
  stackedIconSize: ${n(s.stackedIconSize)},
  stackedGap: ${n(s.stackedGap)},
  horizontalIconSize: ${n(s.horizontalIconSize)},
  horizontalGap: ${n(s.horizontalGap)},
)''';
}
