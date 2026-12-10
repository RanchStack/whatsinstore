# whatsinstore. brand assets

Generated from the app's own logo code (`lib/brand/`), so they always match
what the app draws. Regenerate after any logo change:

    EXPORT_BRAND=1 flutter test test/brand/export_brand_assets_test.dart

That also rewrites the iOS, Android and web app icons.

| File | Use |
|---|---|
| `logo-stacked.png` | Primary logo: pin above the wordmark, for white backgrounds |
| `logo-horizontal.png` | Pin beside the wordmark: headers, wide layouts |
| `icon.png` | The pin alone: avatars, small placements |
| `*-on-indigo.png` | The same, for indigo backgrounds (white pin, bag and letters) |
| `search-symbol.png` | Magnifier with the bag: search and loading moments |
| `app-icon-indigo-1024.png` | The indigo app-icon alternative |
| `app-icon-white-1024.png` | The app icon (the one installed on devices) |

All PNGs except the app icons have transparent backgrounds.

## Colours

| | Hex | In the logo |
|---|---|---|
| Blue indigo | `#3634BD` | Pin, letters |
| Golden yellow | `#FFD02F` | Bag, the period |
| Crisp white | `#FFFFFF` | Background, pin interior |

Spring green `#55DE80` and vibrant rose `#F04473` are app status colours and
never appear in the logo.

## Type

The wordmark is always lowercase `whatsinstore.` in Nunito ExtraBold (800),
tracked at -0.055em, with the period in golden yellow. Nunito is under the
SIL Open Font License (`assets/fonts/OFL-Nunito.txt`).
