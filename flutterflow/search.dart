// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_map/flutter_map.dart';
// Prefixed, and it has to be. FlutterFlow's flutter_flow_util.dart
// re-exports its own flutter_flow/lat_lng.dart, which declares a
// different class also called LatLng. Importing latlong2 plainly makes
// the name ambiguous and the build fails on every use of it.
import 'package:latlong2/latlong.dart' as ll;
import 'package:share_plus/share_plus.dart';

// ═══════════════════════════════════════════════════════════════
//  DEPENDENCIES for this widget's box in FlutterFlow
//
//      flutter_map: ^8.3.2
//      latlong2: ^0.10.1
//
//  latlong2 has to be listed as well: flutter_map depends on it but
//  does not re-export LatLng, so importing it directly needs its own
//  entry or the build fails on "Couldn't resolve the package".
// ═══════════════════════════════════════════════════════════════

// ═══════════════════════════════════════════════════════════════
//  HOW THE MAP LOOKS
//
//  Changing the map's whole appearance is one line: _mapStyle. No
//  extra package is involved — a basemap is just a URL that serves
//  PNG tiles, and all three of these are rendered from the same
//  OpenStreetMap data, styled differently.
// ═══════════════════════════════════════════════════════════════

enum _MapStyle {
  /// Pale, low-contrast land with just enough green and blue left to
  /// read as a map. The look every property portal uses, and the one
  /// the price pins sit on best.
  muted,

  /// OpenStreetMap's own palette — green parks, yellow trunk roads.
  /// The most legible as a map and the busiest behind pins.
  standard,
}

/// The one line to change.
///
/// This was `dark` for a while. Inverting the tiles made a strong map,
/// but it fought everything around it: the sheet, the cards and the
/// website are all white, and a night-time map under a daytime app
/// reads as a widget borrowed from somewhere else.
const _MapStyle _mapStyle = _MapStyle.muted;

/*
  OpenStreetMap's own tiles, for both styles.

  There is no second URL here any more. CARTO's dark basemap was used
  until it began returning a single "API KEY REQUIRED" placeholder for
  every tile — the request still answers 200 with a valid PNG, which is
  exactly why a status check did not catch it. Every coordinate came
  back byte-identical.

  So the look is made here instead of fetched: the same tiles,
  desaturated and lifted on the device. No key, no second provider,
  and nothing to expire.

  Tiles are still the heaviest thing this app downloads. The map opens
  at one sensible zoom and the sheet covers most of it on purpose, so
  an ordinary search fetches a screen's worth and no more.

  Before real users arrive, move to your own tile source or a paid
  plan, or OSM will cut them off.
*/
const String _tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

/// Credit for the tiles — a licence requirement, not decoration.
/// OpenStreetMap only, now that no second party draws them: filtering
/// someone's tiles on a phone does not make them a new work.
const String _tileCredit = '© OpenStreetMap';

/// Sent with every tile request, as OSM's policy asks.
const String _tileAgent = 'ug.zubia.app';

/// Where the map looks when there is nothing to centre on yet.
const ll.LatLng _kampala = ll.LatLng(0.3476, 32.5825);

/*
  The three numbers that make the basemap, and they are deliberately
  the same three the website uses.

  web/app/globals.css applies `saturate(0.45) contrast(0.93)
  brightness(1.06)` to Leaflet's tile pane. These are those values. If
  you change one here, change it there too, or the phone and the site
  stop looking like the same product.
*/

/// How much colour the tiles keep: 0 grey, 1 untouched.
const double _mapColour = 0.45;

/// Lifts the whole map toward white.
const double _mapBright = 1.06;

/// Flattens it, so nothing on the basemap competes with a pin.
const double _mapContrast = 0.93;

/// The filter that makes the map.
///
/// CSS applies saturate, then contrast, then brightness as three
/// passes. Flutter takes one 4x5 matrix, so the three are composed by
/// hand into a single pass:
///
///   out = brightness(contrast(saturate(v)))
///       = b * (c * (M · v) + 127.5 * (1 - c))
///       = (b * c) * (M · v) + b * 127.5 * (1 - c)
///
/// So every coefficient scales by b*c and the offset is a constant.
/// Brightness contributes no offset of its own because it is a pure
/// multiply; contrast pivots around mid-grey, which is where the
/// 127.5 comes from.
///
/// That order is load-bearing, and it is why contrast sits in the
/// middle on the website too. A browser clamps to 0-255 after every
/// function in its chain, and this matrix has no intermediate to
/// clamp. Contrast below 1 compresses toward mid-grey and so can
/// never overflow, which leaves the final brightness as the only
/// place either side clips — and a final clamp is the same in both.
/// Put brightness in the middle instead and white overflows in the
/// browser but not here, so every road pixel lands 9/255 apart.
/// Checked swatch by swatch against the CSS chain, pure green and
/// pure blue included: zero difference on all of them.
///
/// Applied to the tile layer only. Filtering the whole map would wash
/// out the price pins along with the streets.
ColorFilter get _mapFilter {
  // At night the streets are turned over: dark land, paler roads, and
  // the names light enough to read.
  if (_dark) {
    const lr = 0.213, lg = 0.715, lb = 0.072;
    const s = 0.25, k = -0.8, o = 237.0;
    const r = lr * (1 - s), g = lg * (1 - s), b = lb * (1 - s);
    return const ColorFilter.matrix(<double>[
      k * (r + s), k * g, k * b, 0, o,
      k * r, k * (g + s), k * b, 0, o,
      k * r, k * g, k * (b + s), 0, o,
      0, 0, 0, 1, 0,
    ]);
  }

  if (_mapStyle == _MapStyle.standard) {
    return const ColorFilter.matrix(<double>[
      1, 0, 0, 0, 0,
      0, 1, 0, 0, 0,
      0, 0, 1, 0, 0,
      0, 0, 0, 1, 0,
    ]);
  }

  // sRGB luminance weights, so grey comes out neutral, not tinted.
  const lr = 0.213, lg = 0.715, lb = 0.072;
  const s = _mapColour;

  // Saturation coefficients. Each row sums to 1, so white stays white.
  const rr = lr + (1 - lr) * s, rg = lg - lg * s, rb = lb - lb * s;
  const gr = lr - lr * s, gg = lg + (1 - lg) * s, gb = lb - lb * s;
  const br = lr - lr * s, bg = lg - lg * s, bb = lb + (1 - lb) * s;

  const k = _mapBright * _mapContrast;
  const o = _mapBright * 127.5 * (1 - _mapContrast);

  return const ColorFilter.matrix(<double>[
    k * rr, k * rg, k * rb, 0, o,
    k * gr, k * gg, k * gb, 0, o,
    k * br, k * bg, k * bb, 0, o,
    0, 0, 0, 1, 0,
  ]);
}

/// What shows behind the tiles before they arrive.
///
/// Close to the filtered land colour, so a tile that has not loaded
/// reads as missing detail rather than a flash of a different map.
///
/// Written as a switch over every style rather than a test for one, so
/// adding a style makes this fail to compile until it is given a
/// backdrop — rather than silently falling through to the wrong one.
Color get _mapBackdrop => switch (_mapStyle) {
      _MapStyle.muted => _mapBg,
      _MapStyle.standard => _tile,
    };

// ═══════════════════════════════════════════════════════════════
//  WHERE THE WEB APP LIVES
//
//  The one line to change when you deploy. The same value has to be
//  in all five widgets - search, listing, saved, profile and agents,
//  because
//  FlutterFlow compiles each one on its own and they cannot share a
//  constant.
//
//    live        https://zubia-rentals.vercel.app   <- the default
//    local dev   http://localhost:3000   <- what "npm run dev" serves
//    Android emulator talking to your laptop:  http://10.0.2.2:3000
//
//  The default is the deployed site, not localhost, because a phone
//  cannot reach your laptop's localhost - on a real device every
//  screen would open on its network error state. Point it at
//  localhost only while you are running the app on this machine, and
//  put it back before you build anything anyone else will install.
//
//  When you move to your own domain, this is the line - in all five
//  widgets.
// ═══════════════════════════════════════════════════════════════
const String _apiBase = 'https://zubia-rentals.vercel.app';

// The listing type Search opens on travels in `ZubiaSearch.openType` —
// a static on the widget class, declared further down. See the note in
// listing.dart for why it cannot be a top-level variable.

// ═══════════════════════════════════════════════════════════════
//  LIGHT AND DARK
//
//  Follows the phone unless somebody chose one in Profile. The choice
//  is kept on the phone, which is how five widgets that cannot share
//  code agree on it. Every colour below asks _dark, so none of them
//  can be used in a const.
// ═══════════════════════════════════════════════════════════════
bool _dark = false;

/// 'auto', 'light' or 'dark'.
String _look = 'auto';
const String _lookKey = 'zubia.look';

/// True when the choice changed since this widget last read it.
Future<bool> _loadLook() async {
  final was = _look;
  final prefs = await SharedPreferences.getInstance();
  _look = prefs.getString(_lookKey) ?? 'auto';
  return _look != was;
}

bool _isDark(MediaQueryData mq) =>
    _look == 'dark' ||
    (_look == 'auto' && mq.platformBrightness == Brightness.dark);

/// The clock and battery, over the page.
SystemUiOverlayStyle get _bars =>
    _dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;

// ═══════════════════════════════════════════════════════════════
//  TOKENS — identical in all five widgets.
//
//  Flat and white, in the manner of the big property apps: hairline
//  rules instead of boxes, bold section headings, generous air, one
//  accent colour. What floats over the map or the list is glass.
//
//  Green carries every action, link and trust mark, taken value for
//  value from web/app/globals.css so the phone and the website stay
//  one product. No amber in the app. Clay stays muted for the move-in
//  cost.
// ═══════════════════════════════════════════════════════════════
Color get _white =>
    _dark ? const Color(0xFF1A211D) : const Color(0xFFFFFFFF);
Color get _bg =>
    _dark ? const Color(0xFF0F1412) : const Color(0xFFFFFFFF);

/// Headings and prices.
Color get _ink =>
    _dark ? const Color(0xFFF1F5F2) : const Color(0xFF10291F);

/// Body copy and the facts line.
Color get _body =>
    _dark ? const Color(0xFFD0DAD4) : const Color(0xFF26443A);

/// Captions, addresses, anything secondary.
Color get _mid =>
    _dark ? const Color(0xFFA5B2AA) : const Color(0xFF5C6B62);

/// Placeholders and disabled glyphs. Never load-bearing.
Color get _light =>
    _dark ? const Color(0xFF7D8A83) : const Color(0xFF9BA8A0);

/// The hairline. Does the work a card border used to.
Color get _line =>
    _dark ? const Color(0xFF2C3530) : const Color(0xFFE9E6DF);

/// The thick grey band that separates one block of content from the
/// next, instead of a card edge round each.
Color get _band =>
    _dark ? const Color(0xFF0A0E0C) : const Color(0xFFEFEDE6);

Color get _tile =>
    _dark ? const Color(0xFF0F1412) : const Color(0xFFF8F7F3);
Color get _brand =>
    _dark ? const Color(0xFF7CCB7E) : const Color(0xFF1C771D);
Color get _brandPale =>
    _dark ? const Color(0xFF1D3521) : const Color(0xFFEDF7ED);

Color get _clay =>
    _dark ? const Color(0xFFF0A080) : const Color(0xFFA8441F);
Color get _clayPale =>
    _dark ? const Color(0xFF38241B) : const Color(0xFFFBF1EC);

/// For marks on a dark photo, where the brand green is too close to
/// the dark behind it to read.
const Color _mint = Color(0xFF9BD79C);

/// White whatever the setting: words on green, marks on a photo.
const Color _snow = Color(0xFFFFFFFF);
const Color _clayFill = Color(0xFFA8441F);

/// Green behind white words. In the dark it is not the green that
/// words are written in, which has to be much paler to read.
Color get _brandFill =>
    _dark ? const Color(0xFF23862A) : const Color(0xFF1C771D);

/// Grabbers and outlines.
Color get _grab =>
    _dark ? const Color(0xFF46514A) : const Color(0xFFD9D5CB);

/// The message at the foot of the screen.
Color get _toast =>
    _dark ? const Color(0xFF2E3B34) : const Color(0xFF10291F);

/// Behind the map while it loads.
Color get _mapBg =>
    _dark ? const Color(0xFF242826) : const Color(0xFFF2F3F4);

/// The tab bar.
Color get _navGlass =>
    _dark ? const Color(0xB3192019) : const Color(0xB8FFFFFF);

/// What slides under the chosen tab.
Color get _navLens =>
    _dark ? const Color(0x2EFFFFFF) : const Color(0x99D3E5D3);

const Cubic _ease = Cubic(0.23, 1, 0.32, 1);
const double _tabBarHeight = 64;

double _ui = 1.0;

// ══════════════════════════════════════════════════════════════
//  THE TYPEFACE
//
//  Geist — the same family the website loads, and the only one it
//  loads. The app used the system font before (SF Pro on an iPhone,
//  Roboto on Android), which meant the phone and the website were
//  visibly different products side by side. They are one product.
//
//  google_fonts fetches Geist once and caches it on the device. The
//  first launch on a cold device with no network falls back to the
//  system font for that session — a legible fallback, not a blank
//  screen — and picks Geist up on the next launch.
// ══════════════════════════════════════════════════════════════

double _trackingFor(double s) {
  if (s >= 24) return -0.022;
  if (s >= 20) return -0.018;
  if (s >= 17) return -0.012;
  if (s >= 15) return -0.006;
  return 0.0;
}

/// Whether the resolved google_fonts actually carries Geist. Null
/// until the first call has found out. See _font below.
bool? _geistAvailable;

TextStyle _font(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color? color,
  double height = 1.3,
}) {
  final s = size * _ui;

  final base = TextStyle(
    fontSize: s,
    fontWeight: weight,
    color: color ?? _body,
    height: height,
    letterSpacing: s * _trackingFor(s),
  );

  /*
    getFont('Geist'), not GoogleFonts.geist.

    GoogleFonts.geist is a generated static member, and it only exists
    in versions of google_fonts new enough to have been regenerated
    since Geist was published. FlutterFlow resolves its own version,
    which was older, so the build failed outright with "Member not
    found: 'GoogleFonts.geist'" - not at runtime, at compile time, on
    every widget at once.

    getFont() takes the family as a string and looks it up in the
    manifest, so this compiles against any version. If the resolved
    version's manifest has no Geist it throws, and the catch hands
    back the same TextStyle without a family - the system font, which
    is what the app looked like before Geist anyway. A wrong-looking
    font is a far smaller problem than an app that will not build.

    The answer is remembered rather than thrown and caught on every
    string drawn on every frame.
  */
  if (_geistAvailable == false) return base;
  try {
    final styled = GoogleFonts.getFont('Geist', textStyle: base);
    _geistAvailable = true;
    return styled;
  } catch (_) {
    _geistAvailable = false;
    return base;
  }
}

TextStyle _title(double size,
        {FontWeight weight = FontWeight.w700, Color? color}) =>
    _font(size, weight: weight, color: color ?? _ink, height: 1.18);

TextStyle _txt(double size,
        {FontWeight weight = FontWeight.w400,
        Color? color,
        double height = 1.3}) =>
    _font(size, weight: weight, color: color, height: height);

/// The soft lift used on the two things that float above the page: the
/// search bar and the tab bar. Everything else sits flat.
const List<BoxShadow> _lift = [
  BoxShadow(color: Color(0x1A0E1C16), blurRadius: 18, offset: Offset(0, 4)),
  BoxShadow(color: Color(0x0D0E1C16), blurRadius: 3, offset: Offset(0, 1)),
];

/// A card's lift: a tight edge and a wide soft drop, the pair the
/// website's cards use.
const List<BoxShadow> _cardLift = [
  BoxShadow(color: Color(0x14102A1F), blurRadius: 2, offset: Offset(0, 1)),
  BoxShadow(
      color: Color(0x24102A1F),
      blurRadius: 20,
      spreadRadius: -8,
      offset: Offset(0, 8)),
];

// ═══════════════════════════════════════════════════════════════
//  SHARED PIECES
// ═══════════════════════════════════════════════════════════════

// ═══════════════════════════════════════════════════════════════
//  GLASS
//
//  Blur, a tint, and a rim that is bright where light would catch it.
//  The rim is what makes it read as glass and not as a grey box.
//
//  Used only on what floats: the bars, the round buttons, the map
//  controls, the tab bar. Panels you read from stay solid white.
//  Glass behind a paragraph is harder to read, and every blur is work
//  for a cheap phone.
//
//  With "Increase contrast" switched on in the phone's settings, the
//  blur goes and the tint turns solid.
// ═══════════════════════════════════════════════════════════════
Color get _glassLight =>
    _dark ? const Color(0xA61C2420) : const Color(0xB3FFFFFF);
const Color _glassDark = Color(0x94101F18);

/// The controls over the map: thicker, because people type in them.
Color get _controlGlass =>
    _dark ? const Color(0xD11C2420) : const Color(0xD1FFFFFF);

class _Glass extends StatelessWidget {
  const _Glass({
    required this.child,
    this.radius = const BorderRadius.all(Radius.circular(24)),
    this.dark = false,
    this.tint,
    this.blur = 22,
    this.padding = EdgeInsets.zero,
    this.lift = true,
  });

  final Widget child;
  final BorderRadius radius;
  final bool dark;
  final Color? tint;
  final double blur;
  final EdgeInsets padding;
  final bool lift;

  @override
  Widget build(BuildContext context) {
    final solid = MediaQuery.of(context).highContrast;
    final base = tint ?? (dark ? _glassDark : _glassLight);
    final fill = solid ? base.withOpacity(1) : base;

    Widget body = DecoratedBox(
      decoration: BoxDecoration(color: fill, borderRadius: radius),
      child: CustomPaint(
        foregroundPainter: _RimPainter(radius, dark, _dark),
        child: Padding(padding: padding, child: child),
      ),
    );
    if (!solid) {
      body = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: body,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        // Outer only. A normal shadow is also drawn underneath, where
        // it shows through the glass as a dirty smudge.
        boxShadow: lift
            ? const [
                BoxShadow(
                    color: Color(0x2E102A1F),
                    blurRadius: 22,
                    offset: Offset(0, 6),
                    blurStyle: BlurStyle.outer),
              ]
            : null,
      ),
      child: ClipRRect(borderRadius: radius, child: body),
    );
  }
}

class _RimPainter extends CustomPainter {
  const _RimPainter(this.radius, this.dark, this.night);

  final BorderRadius radius;
  final bool dark;
  final bool night;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    canvas.drawRRect(
      radius.toRRect(rect).deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: night
              ? const [Color(0x59FFFFFF), Color(0x0FFFFFFF), Color(0x33FFFFFF)]
              : dark
              ? const [Color(0x99FFFFFF), Color(0x1AFFFFFF), Color(0x59FFFFFF)]
              : const [Color(0xFFFFFFFF), Color(0x40FFFFFF), Color(0xCCFFFFFF)],
          stops: const [0, 0.5, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.dark != dark || old.night != night || old.radius != radius;
}

/// A price tag with a point under it.
class _PinPainter extends CustomPainter {
  const _PinPainter(this.fill);

  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final body = size.height - 8;
    final mid = size.width / 2;
    final tag = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, body), Radius.circular(body / 2)));
    final tip = Path()
      ..moveTo(mid - 7, body - 1)
      ..lineTo(mid, size.height)
      ..lineTo(mid + 7, body - 1)
      ..close();
    final path = Path.combine(PathOperation.union, tag, tip);
    canvas.drawShadow(path, const Color(0xFF102A1F), 3, false);
    canvas.drawPath(path, Paint()..color = fill);
  }

  @override
  bool shouldRepaint(_PinPainter old) => old.fill != fill;
}

/// Anything tappable: it dims and scales very slightly. Restrained on
/// purpose — a flat white page with bouncy buttons reads as a toy.
class _Press extends StatefulWidget {
  const _Press({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.97,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<_Press> createState() => _PressState();
}

class _PressState extends State<_Press> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                widget.onTap!();
              },
        child: AnimatedScale(
          scale: _down ? widget.scale : 1.0,
          duration: Duration(milliseconds: _down ? 90 : 150),
          curve: _ease,
          child: AnimatedOpacity(
            opacity: _down ? 0.7 : 1,
            duration: const Duration(milliseconds: 90),
            child: widget.child,
          ),
        ),
      );
}

/// The one primary button: a full-width green pill. Used for the main
/// action on a screen and nothing else.
class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.onTap,
    this.height = 52,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onTap;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) => _Press(
        scale: 0.985,
        onTap: onTap,
        child: Container(
          height: height,
          width: expand ? double.infinity : null,
          padding: expand ? null : const EdgeInsets.symmetric(horizontal: 24),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _brandFill,
            borderRadius: BorderRadius.circular(height / 2),
          ),
          // White on the brand green is 5.67:1. The primary action is
          // green across the app now - the same green as the listing
          // page's "Request a viewing" - so the one amber it used to be
          // does not read as a different kind of button.
          child: Text(label,
              style: _txt(16, weight: FontWeight.w700, color: _snow)),
        ),
      );
}

/// A white pill with a hairline border — "Reset", "Clear all".
class _GhostPill extends StatelessWidget {
  const _GhostPill({
    required this.label,
    required this.onTap,
    this.color,
  });

  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => _Press(
        scale: 0.95,
        onTap: onTap,
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: _line),
          ),
          child: Text(label,
              style: _txt(14.5,
                  weight: FontWeight.w600, color: color ?? _brand)),
        ),
      );
}

/// A round icon button on a light fill — back, close.
class _CircleBtn extends StatelessWidget {
  const _CircleBtn({
    required this.icon,
    required this.onTap,
    this.size = 38,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => _Press(
        scale: 0.9,
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: _tile, shape: BoxShape.circle),
          child: Icon(icon, size: size * 0.5, color: _ink),
        ),
      );
}

/// A selectable pill. Flat, not glass: pale green with a green rule
/// when on, white with a hairline when off.
class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.showClear = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Draws an ✕ when selected, for the row of applied filters where
  /// tapping means "take this one off".
  final bool showClear;

  @override
  Widget build(BuildContext context) => _Press(
        scale: 0.95,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: _ease,
          padding:
              EdgeInsets.fromLTRB(14, 9, showClear && selected ? 9 : 14, 9),
          decoration: BoxDecoration(
            color: selected ? _brandPale : _white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? _brand : _line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label,
                  style: _txt(14,
                      weight: FontWeight.w600,
                      color: selected ? _brand : _body)),
              if (showClear && selected) ...[
                const SizedBox(width: 5),
                Icon(Icons.close_rounded, size: 15, color: _brand),
              ],
            ],
          ),
        ),
      );
}

/// The dots on a photo, in their own dark capsule. Five at most: past
/// that they stop being countable.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.at});

  final int count;
  final int at;

  @override
  Widget build(BuildContext context) {
    final shown = math.min(count, 5);
    final first = (at - 2).clamp(0, count - shown).toInt();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x80101F18),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = first; i < first + shown; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: _ease,
              margin: EdgeInsets.only(left: i == first ? 0 : 8),
              width: i == at ? 9 : 6,
              height: i == at ? 9 : 6,
              decoration: BoxDecoration(
                color: i == at ? _snow : const Color(0xA6FFFFFF),
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}

/// A card's photos, swiped in place.
///
/// The cards used to draw a row of dots over one still photo, which
/// promised a swipe that did nothing. Shared by Search and Saved; each
/// file carries its own copy because FlutterFlow compiles every custom
/// widget alone.
class _PhotoStrip extends StatefulWidget {
  const _PhotoStrip({required this.photos});

  final List<String> photos;

  @override
  State<_PhotoStrip> createState() => _PhotoStripState();
}

class _PhotoStripState extends State<_PhotoStrip> {
  int _at = 0;

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    final blank = ColoredBox(
      color: _tile,
      child: Icon(Icons.image_not_supported_outlined, color: _light, size: 28),
    );
    if (photos.isEmpty) return blank;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Mouse as well as touch, or the swipe is dead in a browser
        // preview.
        ScrollConfiguration(
          behavior: ScrollConfiguration.of(context)
              .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
          child: PageView.builder(
            itemCount: photos.length,
            onPageChanged: (i) => setState(() => _at = i),
            itemBuilder: (_, i) => CachedNetworkImage(
              imageUrl: photos[i],
              fit: BoxFit.cover,
              memCacheWidth: 900,
              placeholder: (_, __) => ColoredBox(color: _tile),
              errorWidget: (_, __, ___) => blank,
            ),
          ),
        ),
        if (photos.length > 1)
          Positioned(
            left: 0,
            right: 0,
            bottom: 12,
            child: IgnorePointer(
              child: Center(child: _Dots(count: photos.length, at: _at)),
            ),
          ),
      ],
    );
  }
}

/// A bold section heading.
class _SectionHead extends StatelessWidget {
  const _SectionHead(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Text(title, style: _title(18));
}

class _Skeleton extends StatefulWidget {
  const _Skeleton(this.width, this.height, {this.radius = 10});

  final double width;
  final double height;
  final double radius;

  @override
  State<_Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<_Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: Color.lerp(_tile, _line, _c.value),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════
//  THE TAB BAR
//
//  A capsule of glass with a lens in it that marks where you are. Tap a
//  tab and the lens slides there, swelling as it goes; or hold it and
//  drag it across.
//
//  Each tab is its own page with its own bar, so the lens has to cross
//  from one page's bar to the next one's. A Hero does it: Flutter lifts
//  the bar above both pages while they swap, and the bar carries where
//  its lens was in a MetaData. The same code in all four files. Only
//  the active tab differs.
// ═══════════════════════════════════════════════════════════════
class _NavBar extends StatefulWidget {
  const _NavBar({required this.active});

  /// Left to right: 0 Search, 1 Agents, 2 Saved, 3 Profile.
  final int active;

  @override
  State<_NavBar> createState() => _NavBarState();
}

class _NavBarState extends State<_NavBar> {
  /// What [ZubiaSearch.openTab] calls each of them.
  static const _pages = [0, 3, 1, 2];

  /// Where a finger is holding the lens, or null.
  double? _held;

  /// Its width, for turning a touch into a tab.
  double _width = 1;

  double _slotAt(double dx) =>
      ((dx - 6) / ((_width - 12) / 4) - 0.5).clamp(0.0, 3.0).toDouble();

  void _open(int slot) {
    if (slot == widget.active) {
      setState(() => _held = null);
      return;
    }
    HapticFeedback.selectionClick();
    ZubiaSearch.openTab(context, _pages[slot]);
  }

  void _drag(double dx) {
    final to = _slotAt(dx);
    if (to.round() != (_held ?? widget.active).round()) {
      HapticFeedback.selectionClick();
    }
    setState(() => _held = to);
  }

  @override
  Widget build(BuildContext context) {
    final at = _held ?? widget.active.toDouble();
    final lift = _held == null ? 0.0 : 1.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          12, 0, 12, math.max(MediaQuery.of(context).padding.bottom, 12)),
      child: LayoutBuilder(
        builder: (_, c) {
          _width = c.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: (e) => _open(_slotAt(e.localPosition.dx).round()),
            onHorizontalDragStart: (e) => _drag(e.localPosition.dx),
            onHorizontalDragUpdate: (e) => _drag(e.localPosition.dx),
            onHorizontalDragEnd: (_) =>
                _open((_held ?? widget.active).round()),
            onHorizontalDragCancel: () => setState(() => _held = null),
            child: Hero(
              tag: 'zubia-tab-bar',
              flightShuttleBuilder: _flight,
              child: MetaData(
                metaData: (at, lift),
                child: SizedBox(
                  height: _tabBarHeight,
                  child: ListenableBuilder(
                    listenable: _SavedStore(),
                    builder: (_, __) => TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: lift),
                      duration: const Duration(milliseconds: 220),
                      curve: _ease,
                      builder: (_, grown, __) => TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: at),
                        duration:
                            Duration(milliseconds: _held == null ? 320 : 60),
                        curve: _ease,
                        builder: (_, x, __) =>
                            _NavFace(at: x, lift: grown, onOpen: _open),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// The bar while the pages change under it.
  static Widget _flight(
    BuildContext context,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext from,
    BuildContext to,
  ) {
    (double, double) lens(BuildContext c) {
      final child = (c.widget as Hero).child;
      final data = child is MetaData ? child.metaData : null;
      return data is (double, double) ? data : (0.0, 0.0);
    }

    final (a, held) = lens(from);
    final (b, _) = lens(to);
    final still = MediaQuery.of(context).disableAnimations;

    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: Listenable.merge([animation, _SavedStore()]),
        builder: (_, __) {
          final t = animation.value.clamp(0.0, 1.0).toDouble();
          return _NavFace(
            at: still ? b : a + (b - a) * t,
            lift: still
                ? 0
                : math.max(math.sin(math.pi * t), held * (1 - t)),
          );
        },
      ),
    );
  }
}

/// The bar drawn with its lens anywhere along it.
class _NavFace extends StatelessWidget {
  const _NavFace({required this.at, required this.lift, this.onOpen});

  /// 0 on Search to 3 on Profile, and everywhere between.
  final double at;

  /// 0 at rest, 1 lifted off the bar.
  final double lift;

  final ValueChanged<int>? onOpen;

  static const _tabs = [
    (Icons.search_rounded, Icons.search_rounded, 'Search'),
    (Icons.real_estate_agent_outlined, Icons.real_estate_agent, 'Agents'),
    (Icons.favorite_border_rounded, Icons.favorite_rounded, 'Saved'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, c) {
          final slot = (c.maxWidth - 12) / 4;
          final w = slot * (1 + 0.24 * lift);
          final h = _tabBarHeight - 12 + 20 * lift;
          const round = BorderRadius.all(Radius.circular(_tabBarHeight / 2));

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: _Glass(
                  radius: round,
                  tint: _navGlass,
                  blur: 26,
                  // Light falling on the top edge.
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _snow.withOpacity(_dark ? 0.08 : 0.45),
                          _snow.withOpacity(0),
                        ],
                        stops: const [0, 0.55],
                      ),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
              Positioned(
                left: 6 + slot * (at + 0.5) - w / 2,
                top: (_tabBarHeight - h) / 2,
                width: w,
                height: h,
                child: _lens(h),
              ),
              Positioned.fill(
                left: 6,
                right: 6,
                child: Row(
                  children: [
                    for (var i = 0; i < _tabs.length; i++)
                      Expanded(child: _tab(i)),
                  ],
                ),
              ),
            ],
          );
        },
      );

  /// A tinted pill at rest. Lifted, it clears, catches the light on its
  /// rim and throws a shadow.
  Widget _lens(double h) {
    final radius = BorderRadius.all(Radius.circular(h / 2));
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Color.lerp(
            _navLens, _snow.withOpacity(_dark ? 0.12 : 0.38), lift),
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF102A1F).withOpacity(0.22 * lift),
              blurRadius: 18,
              offset: const Offset(0, 5),
              blurStyle: BlurStyle.outer),
        ],
      ),
      child: lift == 0
          ? null
          : Opacity(
              opacity: lift.clamp(0.0, 1.0).toDouble(),
              child: CustomPaint(painter: _RimPainter(radius, false, _dark)),
            ),
    );
  }

  Widget _tab(int i) {
    final (icon, chosen, label) = _tabs[i];
    // How much of the lens is over this tab. It magnifies what it covers.
    final near = (1 - (at - i).abs()).clamp(0.0, 1.0).toDouble();
    final on = near > 0.5;
    final color = Color.lerp(_body, _brand, near);
    final badge = i == 2 ? _SavedStore().ids.length : 0;

    return Semantics(
      button: true,
      selected: on,
      label: label,
      excludeSemantics: true,
      onTap: onOpen == null ? null : () => onOpen!(i),
      child: Transform.scale(
        scale: 1 + near * 0.16 * lift,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(on ? chosen : icon, size: 24, color: color),
                if (badge > 0)
                  Positioned(
                    left: 14,
                    top: -5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4.5, vertical: 1),
                      constraints: const BoxConstraints(minWidth: 17),
                      decoration: BoxDecoration(
                        color: _clayFill,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: _white, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: Text(badge > 99 ? '99+' : '$badge',
                          style: _txt(9.5,
                              weight: FontWeight.w700,
                              color: _snow,
                              height: 1.2)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(label,
                maxLines: 1,
                style: _txt(11,
                    weight: on ? FontWeight.w700 : FontWeight.w600,
                    color: color,
                    height: 1.1)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  THE WEB APP'S API
// ═══════════════════════════════════════════════════════════════

class _ApiError implements Exception {
  _ApiError(this.message);
  final String message;
  @override
  String toString() => message;
}

Future<Map<String, dynamic>> _apiGet(
  String path, [
  Map<String, String>? query,
]) async {
  final uri = Uri.parse(_apiBase).resolve(path).replace(queryParameters: query);
  http.Response res;
  try {
    res = await http
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 20));
  } catch (_) {
    throw _ApiError("Can't reach Zubia. Check your connection.");
  }

  Map<String, dynamic> body;
  try {
    body = jsonDecode(res.body) as Map<String, dynamic>;
  } catch (_) {
    throw _ApiError('The server sent something unexpected. Try again.');
  }

  final error = body['error'];
  if (error is Map<String, dynamic>) {
    throw _ApiError(error['message'] as String? ?? 'Something went wrong.');
  }
  final data = body['data'];
  if (data is Map<String, dynamic>) return data;
  throw _ApiError('The server sent no data.');
}

String _shortUgx(int amount) {
  if (amount >= 1000000000) {
    final b = (amount / 1000000000).toStringAsFixed(2);
    return '${b.replaceFirst(RegExp(r'\.?0+$'), '')}B';
  }
  if (amount >= 1000000) {
    final m = amount / 1000000;
    final t = m >= 100 || m == m.roundToDouble()
        ? m.round().toString()
        : m.toStringAsFixed(1);
    return '${t}M';
  }
  if (amount >= 1000) return '${(amount / 1000).round()}K';
  return '$amount';
}

String _fullUgx(int amount) =>
    'UGX ${amount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

class _Listing {
  _Listing(this.json);

  final Map<String, dynamic> json;

  String get id => json['id'] as String? ?? '';
  String get type => json['type'] as String? ?? 'rent';
  bool get isRent => type == 'rent';
  String get titleText => json['title'] as String? ?? '';
  int get priceUGX => (json['priceUGX'] as num?)?.toInt() ?? 0;
  String get area => json['area'] as String? ?? '';
  String get district => json['district'] as String? ?? '';
  int? get bedrooms => (json['bedrooms'] as num?)?.toInt();
  int? get bathrooms => (json['bathrooms'] as num?)?.toInt();
  int get sizeDecimals => (json['sizeDecimals'] as num?)?.toInt() ?? 0;
  bool get featured => json['featured'] as bool? ?? false;
  bool get titleChecked => json['titleChecked'] as bool? ?? false;
  bool? get selfContained => json['selfContained'] as bool?;

  double? get lat => (json['lat'] as num?)?.toDouble();
  double? get lng => (json['lng'] as num?)?.toDouble();

  /// Null when the listing has no usable coordinates, so it is simply
  /// left off the map rather than dropped at 0,0 in the Gulf of Guinea.
  ll.LatLng? get point {
    final a = lat, b = lng;
    if (a == null || b == null) return null;
    if (a == 0 && b == 0) return null;
    return ll.LatLng(a, b);
  }

  /// The server's own wording — "Boys' quarters", not the raw "bq".
  /// Falling back to the code with its underscores stripped would put
  /// "bq" on the card, which means nothing to anyone.
  String? get unitLabel =>
      (json['unitLabel'] as String?) ??
      (json['unitType'] as String?)?.replaceAll('_', ' ');

  List<String> get photos => ((json['photos'] as List?) ?? const [])
      .map((p) => Uri.parse(_apiBase).resolve(p as String).toString())
      .toList(growable: false);

  int? get moveInTotal =>
      ((json['moveIn'] as Map<String, dynamic>?)?['totalUGX'] as num?)?.toInt();

  /// How this price sits against what the area normally asks. The
  /// server decides; the card only reports it.
  String? get priceVerdict =>
      (json['typicalRent'] as Map<String, dynamic>?)?['verdict'] as String?;

  String get priceLabel => 'UGX ${_shortUgx(priceUGX)}${isRent ? '/mo' : ''}';

  /// The facts line, pipe-separated the way every property listing in
  /// the world sets it.
  String get facts {
    if (isRent) {
      /*
        The bedroom count only when the unit type does not already
        carry it.

        The server's labels for rentals are things like "Bedsitter",
        "Single room" and "2 bedrooms" - that last one states the
        count, so adding it again printed
        "2 bedrooms  |  Self-contained  |  2 bd" on the card. Spotted
        on screen, not in the code: it reads perfectly in the source.

        Tested on the label rather than on the unit code, because the
        labels are served and can be reworded without a release - a
        list of codes here would quietly stop matching the day one of
        them changed.
      */
      final labelHasCount =
          unitLabel != null && RegExp(r'\d').hasMatch(unitLabel!);

      return <String>[
        if (unitLabel != null) unitLabel!,
        if (selfContained == true) 'Self-contained',
        if (bedrooms != null && !labelHasCount) '$bedrooms bd',
      ].join('  |  ');
    }
    return <String>[
      if (bedrooms != null) '$bedrooms bds',
      if (bathrooms != null) '$bathrooms ba',
      '$sizeDecimals decimals',
      type == 'land' ? 'Land for sale' : 'For sale',
    ].join('  |  ');
  }

  /*
    Where it is. Not what it is called.

    This was "$titleText, $area, $district", and on a card that already
    carries the unit type in its facts line it printed
    "Boys' quarters, Munyonyo, Munyonyo, Kampala" - the title repeated
    the area and the facts line repeated the title. Three of the four
    words on the bottom two lines of the card were the same word.

    A Ugandan listing has no street address to fall back on, so the
    area and the district are the whole of the location, and that is
    what this is for.
  */
  String get address => '$area, $district';

  /*
    "Listed 33 days ago", the way every property app opens a card.

    Age is the first thing a renter uses to guess whether a listing is
    still real, and it is the one fact that cannot be baked into a
    cached response - so the server sends the timestamp and this works
    the phrase out at the moment the card is drawn.

    toLocal() before subtracting: the server sends UTC, and comparing a
    UTC instant against a local DateTime.now() in Kampala would read
    three hours into the future and show "Just listed" all day.

    A listing dated in the future is a clock problem, not a new
    listing, so it clamps to "Just listed" rather than printing a
    negative number of days.
  */
  DateTime? get listedAt {
    final raw = json['createdAt'] as String?;
    if (raw == null) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  String? get listedAgo {
    final at = listedAt;
    if (at == null) return null;
    final days = DateTime.now().difference(at).inDays;
    if (days <= 0) return 'Just listed';
    if (days == 1) return '1 day ago';
    if (days < 60) return '$days days ago';
    final months = (days / 30.44).round();
    return '$months months ago';
  }
}

/// The vocabulary and filter options, served rather than hardcoded.
///
/// This matters more than it looks. The people using this are on cheap
/// Android phones that update apps rarely, over data they pay for by
/// the megabyte. Serving the labels means rewording "Single room
/// (muzigo)" does not need a store release.
class _Meta {
  _Meta(this.json);

  final Map<String, dynamic> json;

  static _Meta? current;

  List<Map<String, dynamic>> get unitTypes =>
      ((json['unitTypes'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .toList(growable: false);

  /// A unit code in words, from the vocabulary the server serves.
  ///
  /// Static because the filter chips need it and they are built from a
  /// plain model with no widget to read from. _Meta.current is set as
  /// soon as the first /meta response lands, which is before any
  /// filter can have been applied.
  ///
  /// Falls back to the code with its underscores stripped only if meta
  /// has not arrived at all - that fallback is what used to put "bq"
  /// on the chip, so it is now the exception rather than the rule.
  static String unitLabelFor(String value) {
    for (final u in current?.unitTypes ?? const <Map<String, dynamic>>[]) {
      if (u['value'] == value) {
        final label = u['label'] as String?;
        if (label != null && label.isNotEmpty) return label;
      }
    }
    return value.replaceAll('_', ' ');
  }

  List<String> get districts =>
      ((json['districts'] as List?) ?? const []).cast<String>().toList();

  List<int> _ints(String key) => ((json[key] as List?) ?? const [])
      .map((v) => (v as num).toInt())
      .toList(growable: false);

  List<int> stepsFor(String type) => switch (type) {
        'buy' => _ints('buySteps'),
        'land' => _ints('landSteps'),
        _ => _ints('rentSteps'),
      };

  List<int> get moveInSteps => _ints('moveInSteps');

  /// (value, label) pairs. The first is what the server does unasked.
  List<(String, String)> sortsFor(String type) =>
      (((json['sorts'] as Map<String, dynamic>?)?[type] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map((s) => ('${s['value']}', '${s['label']}'))
          .toList(growable: false);
}

/// The search filters.
///
/// Field for field and name for name, the same thing web/lib/search.ts
/// parses, including leaving defaults out — so a link shared from the
/// app and one shared from the website mean exactly the same search.
class _Filters {
  const _Filters({
    this.type = 'rent',
    this.q = '',
    this.district = '',
    this.minPrice,
    this.maxPrice,
    this.beds,
    this.titleChecked = false,
    this.unit,
    this.selfContained = false,
    this.maxMoveIn,
    this.sort,
  });

  final String type;
  final String q;
  final String district;
  final int? minPrice;
  final int? maxPrice;
  final int? beds;
  final bool titleChecked;
  final String? unit;
  final bool selfContained;

  /// The most cash this person can raise to move in: advance, deposit
  /// and any broker fee together. The filter nobody else in this market
  /// offers, and the one that decides whether a viewing is worth the
  /// trip across town.
  final int? maxMoveIn;

  /// Null for the server's own order. Not a filter: it hides nothing, so
  /// it is left out of the badge and the chips.
  final String? sort;

  _Filters copyWith({
    String? type,
    String? q,
    String? district,
    int? minPrice,
    int? maxPrice,
    int? beds,
    bool? titleChecked,
    String? unit,
    bool? selfContained,
    int? maxMoveIn,
    String? sort,
    // Dart cannot tell copyWith(x: null) from copyWith(), so each
    // nullable field needs an explicit way to be cleared.
    bool clearMinPrice = false,
    bool clearMaxPrice = false,
    bool clearBeds = false,
    bool clearUnit = false,
    bool clearMaxMoveIn = false,
  }) =>
      _Filters(
        type: type ?? this.type,
        q: q ?? this.q,
        district: district ?? this.district,
        minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
        maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
        beds: clearBeds ? null : (beds ?? this.beds),
        titleChecked: titleChecked ?? this.titleChecked,
        unit: clearUnit ? null : (unit ?? this.unit),
        selfContained: selfContained ?? this.selfContained,
        maxMoveIn: clearMaxMoveIn ? null : (maxMoveIn ?? this.maxMoveIn),
        sort: sort ?? this.sort,
      );

  Map<String, String> toQuery() {
    final p = <String, String>{'type': type};
    if (q.trim().isNotEmpty) p['q'] = q.trim();
    if (district.isNotEmpty) p['district'] = district;
    if (minPrice != null) p['min'] = '$minPrice';
    if (maxPrice != null) p['max'] = '$maxPrice';
    // Bedroom counts mean nothing on a plot of land.
    if (beds != null && type != 'land') p['beds'] = '$beds';
    if (titleChecked) p['title'] = '1';
    if (unit != null) p['unit'] = unit!;
    if (selfContained) p['sc'] = '1';
    if (maxMoveIn != null) p['movein'] = '$maxMoveIn';
    if (sort != null) p['sort'] = sort!;
    return p;
  }

  /// How many filters are set beyond the listing type. Drives the badge
  /// on the filter button.
  int get activeCount => toQuery().length - 1 - (sort == null ? 0 : 1);

  /// The applied filters as removable chips, in the order someone would
  /// read them. Each carries the edit that takes it off again.
  ///
  /// Without this row, a filter set three screens ago silently hides
  /// half the market and there is nothing on screen saying so.
  List<(String, _Filters)> get chips {
    final out = <(String, _Filters)>[];
    if (q.trim().isNotEmpty) out.add((q.trim(), copyWith(q: '')));
    if (district.isNotEmpty) out.add((district, copyWith(district: '')));
    if (minPrice != null && maxPrice != null) {
      out.add((
        '${_shortUgx(minPrice!)} – ${_shortUgx(maxPrice!)}',
        copyWith(clearMinPrice: true, clearMaxPrice: true),
      ));
    } else if (maxPrice != null) {
      out.add(('Up to ${_shortUgx(maxPrice!)}', copyWith(clearMaxPrice: true)));
    } else if (minPrice != null) {
      out.add(('From ${_shortUgx(minPrice!)}', copyWith(clearMinPrice: true)));
    }
    if (maxMoveIn != null) {
      out.add((
        'Move in ≤ ${_shortUgx(maxMoveIn!)}',
        copyWith(clearMaxMoveIn: true),
      ));
    }
    if (beds != null) out.add(('$beds+ bd', copyWith(clearBeds: true)));
    if (unit != null) {
      out.add((_Meta.unitLabelFor(unit!), copyWith(clearUnit: true)));
    }
    if (selfContained) {
      out.add(('Self-contained', copyWith(selfContained: false)));
    }
    if (titleChecked) {
      out.add(('Title checked', copyWith(titleChecked: false)));
    }
    return out;
  }
}

class _SavedStore extends ChangeNotifier {
  factory _SavedStore() => _instance;
  _SavedStore._();
  static final _SavedStore _instance = _SavedStore._();

  static const _key = 'zubia.saved';
  SharedPreferences? _prefs;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    notifyListeners();
  }

  List<String> get ids => _prefs?.getStringList(_key) ?? const [];
  bool isSaved(String id) => ids.contains(id);

  Future<void> toggle(String id) async {
    if (_prefs == null) await load();
    final list = [...ids];
    if (!list.remove(id)) list.insert(0, id);
    await _prefs!.setStringList(_key, list);
    notifyListeners();
  }
}

// ═══════════════════════════════════════════════════════════════
//  THE WIDGET
// ═══════════════════════════════════════════════════════════════

/// Results, with the filters that produced them.
///
/// A list, not a map. A map looks impressive and is the wrong default
/// here: it costs tiles on metered data, and the thing people compare
/// is the price and the move-in cost, which a list shows and a pin
/// does not.
///
/// Takes no parameters. It opens on [ZubiaSearch.openType], which
/// whoever navigated here sets first, and works out for itself whether
/// it is the Search tab or a page pushed on top of Home.
class ZubiaSearch extends StatefulWidget {
  const ZubiaSearch({super.key, this.width, this.height});

  /// "rent", "buy" or "land". Renting is the default because far more
  /// people are looking for a room to live in than are buying land.
  ///
  /// Set it, then navigate:
  ///
  ///     ZubiaSearch.openType = 'buy';
  ///     Navigator.of(context).push(
  ///       MaterialPageRoute(builder: (_) => const ZubiaSearch()),
  ///     );
  static String openType = 'rent';

  /// Opens one of the four tab pages, replacing the current one.
  ///
  /// 0 Search, 1 Saved, 2 Profile, 3 Agents. Agents is second in the
  /// bar but came last, and renumbering would send Saved to the wrong
  /// page in any widget not pasted again.
  ///
  /// A static on this class, not a top-level function: FlutterFlow's
  /// `custom_code/widgets/index.dart` exports each file with
  /// `show <WidgetName>`, so a widget class is the only thing another
  /// custom widget can see. It lives on Search because Search is the
  /// page the app opens on and is always present.
  ///
  /// `pushReplacement`, not `push`: tapping Search from Saved must land
  /// on Search, not stack a second Search on top of it.
  static Future<void> openTab(BuildContext context, int index) {
    final Widget page = switch (index) {
      1 => const ZubiaSaved(),
      2 => const ZubiaProfile(),
      3 => const ZubiaAgents(),
      _ => const ZubiaSearch(),
    };
    return Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        // The page is there in a fifth of a second. The rest is the tab
        // bar's: see _NavBar.
        transitionsBuilder: (_, a, __, child) => FadeTransition(
            opacity: a.drive(CurveTween(curve: const Interval(0, 0.4))),
            child: child),
        transitionDuration: const Duration(milliseconds: 540),
      ),
    );
  }

  /// FlutterFlow fills these in from the canvas when "Width and Height"
  /// is switched on. They are not something to wire up, but the
  /// constructor has to accept them or saving fails with:
  /// Parameter "width" not found.
  final double? width;
  final double? height;

  @override
  State<ZubiaSearch> createState() => _ZubiaSearchState();
}

class _ZubiaSearchState extends State<ZubiaSearch> {
  late _Filters _filters = _Filters(type: ZubiaSearch.openType);
  final TextEditingController _query = TextEditingController();
  final MapController _map = MapController();
  final DraggableScrollableController _sheetCtl =
      DraggableScrollableController();

  /// How much of the screen the results sheet currently covers.
  ///
  /// A ValueNotifier rather than setState: this changes on every frame
  /// of a drag, and rebuilding the whole page — map, tiles, pins and
  /// the whole list — sixty times a second would make the drag stutter
  /// on exactly the cheap phones this app is for. Only the three small
  /// things that care about the position listen to it.
  final ValueNotifier<double> _extent = ValueNotifier<double>(_sheetMid);

  /// The sheet's resting positions.
  static const double _sheetLow = 0.28;
  static const double _sheetMid = 0.6;

  /// Set in build: as high as the controls above it allow, so the count
  /// and the sort are never underneath them.
  double _sheetHigh = 0.8;

  /// Past this the map is effectively gone, so the page stops being a
  /// map with a list on it and becomes a list.
  double get _listMode => _sheetHigh - 0.04;

  /// Set once the map is built, so a result set that arrives first does
  /// not try to move a map that is not there yet.
  bool _mapReady = false;

  /// The pin someone has tapped, if any. Tapping a pin previews the
  /// place rather than opening it: on a map you are comparing, and
  /// being thrown into a full page for every pin you poke at is how
  /// you lose your place.
  String? _selected;

  List<_Listing> _listings = const [];
  int _total = 0;
  bool _loading = true;
  String? _error;

  bool _hasMore = false;
  bool _loadingMore = false;

  /// Counts searches, so a slow answer to an old one cannot overwrite
  /// the answer to the one on screen.
  int _search = 0;

  /// True when Search was pushed on top of another page, false when it
  /// is the Search tab. Decides whether there is a back button and
  /// whether room is left at the bottom for the tab bar.
  ///
  /// Worked out on the first build and then kept, not asked again every
  /// build: once a listing is pushed on top of the Search tab, the
  /// question would start answering true and the tab would grow a back
  /// arrow it should not have.
  bool? _pushedCache;
  bool get _pushed => _pushedCache ??= Navigator.of(context).canPop();

  @override
  void initState() {
    super.initState();
    _loadLook().then((changed) {
      if (changed && mounted) setState(() {});
    });
    _SavedStore().load();
    _loadMeta();
    _load();
  }

  @override
  void dispose() {
    _query.dispose();
    _map.dispose();
    _sheetCtl.dispose();
    _extent.dispose();
    super.dispose();
  }

  /// Tapping a pin drops the sheet out of the way and brings the
  /// preview card up in its place.
  void _selectPin(String id) {
    HapticFeedback.selectionClick();
    setState(() => _selected = id);
    if (_sheetCtl.isAttached && _extent.value > _sheetLow + 0.02) {
      _sheetCtl.animateTo(
        _sheetLow,
        duration: const Duration(milliseconds: 260),
        curve: _ease,
      );
    }
  }

  /// Sends the sheet back down so the map is readable again.
  void _showMap() {
    if (!_sheetCtl.isAttached) return;
    _sheetCtl.animateTo(
      _sheetLow,
      duration: const Duration(milliseconds: 300),
      curve: _ease,
    );
  }

  /// Puts the map over whatever the search just returned.
  ///
  /// The middle pin rather than the average, and a zoom that fits the
  /// nearest half rather than all of them: one listing 200km
  /// away would otherwise pile every pin in Kampala on top of the others.
  ///
  /// Placed in the strip of map that is actually showing, above the
  /// sheet, instead of behind it.
  void _recentre() {
    if (!_mapReady) return;
    final pts = _listings.map((l) => l.point).whereType<ll.LatLng>().toList();
    if (pts.isEmpty) return;

    final lats = pts.map((p) => p.latitude).toList()..sort();
    final lngs = pts.map((p) => p.longitude).toList()..sort();
    final mid = ll.LatLng(lats[lats.length ~/ 2], lngs[lngs.length ~/ 2]);

    double reach(Iterable<double> away) {
      final d = away.map((v) => v.abs()).toList()..sort();
      return d[((d.length - 1) * 0.5).round()];
    }

    final size = MediaQuery.sizeOf(context);
    final top = MediaQuery.of(context).padding.top + 122;
    final shown = size.height * (1 - _sheetMid) - top;
    double fit(double px, double degrees) => degrees < 0.0005
        ? 15
        : math.log(px * 360 / (256 * degrees)) / math.ln2;
    final zoom = math
        .min(
          fit(size.width / 2 - 36, reach(lngs.map((v) => v - mid.longitude))),
          fit(shown / 2, reach(lats.map((v) => v - mid.latitude))),
        )
        .clamp(9.0, 15.0)
        .floorToDouble();

    _map.move(mid, zoom,
        offset: Offset(0, top + shown / 2 - size.height / 2));
  }

  /// Nothing waits on this: the filter sheet simply has fewer options
  /// until it arrives, and the results do not depend on it at all.
  Future<void> _loadMeta() async {
    try {
      _Meta.current = _Meta(await _apiGet('/api/v1/meta'));
      if (mounted) setState(() {});
    } on _ApiError {
      // Fine. The sheet falls back to the options it already has.
    }
  }

  Future<void> _load() async {
    final search = ++_search;
    setState(() {
      _loading = true;
      _error = null;
      _selected = null;
      _loadingMore = false;
    });

    try {
      final data = await _apiGet('/api/v1/listings', {
        ..._filters.toQuery(),
        'limit': '30',
        'offset': '0',
      });
      if (!mounted || search != _search) return;
      setState(() {
        _listings = _read(data);
        _total = (data['total'] as num?)?.toInt() ?? 0;
        _hasMore = data['hasMore'] as bool? ?? false;
        _loading = false;
      });
      _recentre();
    } on _ApiError catch (e) {
      if (!mounted || search != _search) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  List<_Listing> _read(Map<String, dynamic> data) =>
      ((data['listings'] as List?) ?? const [])
          .map((j) => _Listing(j as Map<String, dynamic>))
          .toList(growable: false);

  /// The next page. The list used to stop dead at forty, however many
  /// the count above it promised.
  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    final search = _search;
    setState(() => _loadingMore = true);
    try {
      final data = await _apiGet('/api/v1/listings', {
        ..._filters.toQuery(),
        'limit': '30',
        'offset': '${_listings.length}',
      });
      if (!mounted || search != _search) return;
      final next = _read(data);
      setState(() {
        _listings = [..._listings, ...next];
        _hasMore = next.isNotEmpty && (data['hasMore'] as bool? ?? false);
        _loadingMore = false;
      });
    } on _ApiError {
      if (mounted && search == _search) setState(() => _loadingMore = false);
    }
  }

  void _apply(_Filters next) {
    _filters = next;
    // Clearing a chip has to clear the box it came from as well.
    if (_query.text.trim() != next.q) _query.text = next.q;
    _load();
  }

  /// Counts matches for a filter set that has not been applied yet.
  /// Asks for one listing rather than none, because `total` is what is
  /// wanted and a page of zero would still be a round trip.
  Future<int?> _count(_Filters candidate) async {
    try {
      final data = await _apiGet('/api/v1/listings', {
        ...candidate.toQuery(),
        'limit': '1',
        'offset': '0',
      });
      return (data['total'] as num?)?.toInt() ?? 0;
    } on _ApiError {
      // A broken count must not block the sheet: the search itself will
      // report the failure properly.
      return null;
    }
  }

  void _openListing(String id) {
    ZubiaListing.openId = id;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ZubiaListing()),
    );
  }

  Future<void> _openFilters() async {
    final chosen = await showModalBottomSheet<_Filters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FiltersSheet(
        start: _filters,
        count: _count,
        // The histogram is drawn from the prices already on screen:
        // honest, and free — no extra request on a metered connection.
        prices: _listings.map((l) => l.priceUGX).toList(growable: false),
      ),
    );
    if (chosen != null) _apply(chosen);
  }

  double get _padH =>
      (MediaQuery.sizeOf(context).width * 0.045).clamp(16.0, 24.0);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    _ui = (mq.size.width / 390).clamp(0.86, 1.08);
    _dark = _isDark(mq);

    final controls =
        mq.padding.top + 68 + 54 + (_chips.isEmpty ? 0 : 46);
    _sheetHigh = (1 - controls / mq.size.height).clamp(0.6, 0.94);

    return MediaQuery(
      data: mq.copyWith(
        textScaler:
            mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: _bars
            .copyWith(statusBarColor: Colors.transparent),
        child: Container(
          width: widget.width ?? mq.size.width,
          height: widget.height ?? mq.size.height,
          color: _bg,
          child: Scaffold(
            backgroundColor: _bg,
            body: NotificationListener<DraggableScrollableNotification>(
              // Feeds the sheet's position to the three things that
              // care about it, without rebuilding the map on every
              // frame of the drag.
              onNotification: (n) {
                _extent.value = n.extent;
                return false;
              },
              child: Stack(
                children: [
                  // The map fills the screen; the results sheet covers
                  // the bottom of it and can be dragged up over the lot.
                  Positioned.fill(child: _mapView()),

                  // The credit, which the tile licences require. It
                  // rides just above the sheet instead of sitting at a
                  // fixed height, or the sheet buries it the moment
                  // anyone drags it up.
                  ValueListenableBuilder<double>(
                    valueListenable: _extent,
                    builder: (_, e, __) => Positioned(
                      left: 10,
                      bottom: mq.size.height * e + 8,
                      child: AnimatedOpacity(
                        // Pointless once the map is covered.
                        opacity: e > _listMode ? 0 : 1,
                        duration: const Duration(milliseconds: 150),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: _white.withOpacity(0.82),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(_tileCredit,
                              style: _txt(10, color: _mid, height: 1.2)),
                        ),
                      ),
                    ),
                  ),

                  // The preview for a tapped pin, between the map and
                  // the sheet.
                  ValueListenableBuilder<double>(
                    valueListenable: _extent,
                    builder: (_, e, __) => Positioned(
                      left: 14,
                      right: 14,
                      bottom: mq.size.height * e + 12,
                      child: _preview(),
                    ),
                  ),

                  // The sheet. Its lowest stop leaves the map readable,
                  // its highest covers it completely, so the same
                  // screen serves someone browsing an area and someone
                  // reading through a list.
                  DraggableScrollableSheet(
                    controller: _sheetCtl,
                    initialChildSize: _sheetMid,
                    minChildSize: _sheetLow,
                    maxChildSize: _sheetHigh,
                    snap: true,
                    snapSizes: [_sheetLow, _sheetMid, _sheetHigh],
                    builder: (context, controller) =>
                        _sheet(controller, mq.padding.bottom),
                  ),

                  // Controls ride on top of the map, not in a bar above
                  // it: the map is the page, so nothing should push it
                  // down. Once the sheet covers the map they need a
                  // solid backdrop, or the list scrolls up through
                  // them.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    child: ValueListenableBuilder<double>(
                      valueListenable: _extent,
                      builder: (_, e, child) {
                        final listing = e > _listMode;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          decoration: BoxDecoration(
                            color: listing ? _tile : _tile.withOpacity(0),
                          ),
                          child: child,
                        );
                      },
                      child: Column(
                        children: [
                          _searchBar(mq.padding.top),
                          _typeBar(),
                          if (_chips.isNotEmpty) _chipRow(),
                        ],
                      ),
                    ),
                  ),

                  // "Map" — the way back out of the list, as every
                  // property app does it. Only there once the map has
                  // actually gone.
                  if (!_pushed)
                    ValueListenableBuilder<double>(
                      valueListenable: _extent,
                      builder: (_, e, __) {
                        final show = e > _listMode;
                        return AnimatedPositioned(
                          duration: const Duration(milliseconds: 220),
                          curve: _ease,
                          left: 0,
                          right: 0,
                          bottom: mq.padding.bottom +
                              _tabBarHeight +
                              (show ? 28 : -60),
                          child: AnimatedOpacity(
                            opacity: show ? 1 : 0,
                            duration: const Duration(milliseconds: 180),
                            child: Center(child: _mapButton()),
                          ),
                        );
                      },
                    ),

                  if (!_pushed)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _NavBar(active: 0),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- Map ---------------------------------------------------------------

  Widget _mapView() {
    final pins = _listings.where((l) => l.point != null).toList(growable: false);

    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: _kampala,
        initialZoom: 12,
        minZoom: 5,
        maxZoom: 18,
        backgroundColor: _mapBackdrop,
        // Tapping bare map puts the preview away, the way tapping off
        // anything ought to close it.
        onTap: (_, __) {
          if (_selected != null) setState(() => _selected = null);
        },
        // Rotation is a nuisance on a property map: people spin it by
        // accident with two fingers and cannot find north again.
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.pinchZoom |
              InteractiveFlag.drag |
              InteractiveFlag.doubleTapZoom |
              InteractiveFlag.flingAnimation,
        ),
        onMapReady: () {
          _mapReady = true;
          _recentre();
        },
      ),
      children: [
        // The filter wraps the tiles only, never the whole map:
        // washing out the pins too would lose the one strong colour.
        ColorFiltered(
          colorFilter: _mapFilter,
          child: TileLayer(
            urlTemplate: _tileUrl,
            userAgentPackageName: _tileAgent,
          ),
        ),
        MarkerLayer(
          markers: [
            // The chosen pin is built last so it draws over its
            // neighbours. On a dense map it would otherwise grow
            // underneath them and look clipped.
            for (final l in [
              ...pins.where((p) => p.id != _selected),
              ...pins.where((p) => p.id == _selected),
            ])
              Marker(
                point: l.point!,
                width: 92,
                height: 44,
                // The tip of the pin on the spot, not its middle.
                alignment: Alignment.topCenter,
                child: _MapPin(
                  label: _shortUgx(l.priceUGX),
                  selected: l.id == _selected,
                  saved: _SavedStore().isSaved(l.id),
                  onTap: () => _selectPin(l.id),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// The dark pill that sends you back to the map.
  Widget _mapButton() => _Press(
        scale: 0.94,
        onTap: _showMap,
        child: _Glass(
          dark: true,
          tint: const Color(0xCC101F18),
          radius: const BorderRadius.all(Radius.circular(22)),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.map_outlined, size: 17, color: _snow),
                const SizedBox(width: 8),
                Text('Map',
                    style: _txt(15, weight: FontWeight.w700, color: _snow)),
              ],
            ),
          ),
        ),
      );

  // --- Pin preview -------------------------------------------------------

  /// The card that rises when a pin is tapped.
  ///
  /// `AnimatedSwitcher` with a slide and a fade — stock Flutter. It is
  /// keyed on the listing id, so moving from one pin straight to
  /// another swaps the card rather than leaving it sitting there
  /// showing the wrong place.
  Widget _preview() {
    final id = _selected;
    final l = id == null
        ? null
        : _listings.where((x) => x.id == id).cast<_Listing?>().firstWhere(
              (x) => true,
              orElse: () => null,
            );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: _ease,
      switchOutCurve: _ease,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.25),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: l == null
          ? const SizedBox(key: ValueKey('none'), width: double.infinity)
          : _previewCard(l),
    );
  }

  Widget _previewCard(_Listing l) {
    final photos = l.photos;

    return _Press(
      key: ValueKey(l.id),
      scale: 0.98,
      onTap: () => _openListing(l.id),
      child: Container(
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: _lift,
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            SizedBox(
              width: 116,
              height: 116,
              child: photos.isEmpty
                  ? ColoredBox(color: _tile)
                  : CachedNetworkImage(
                      imageUrl: photos.first,
                      fit: BoxFit.cover,
                      memCacheWidth: 320,
                      placeholder: (_, __) => ColoredBox(color: _tile),
                      errorWidget: (_, __, ___) =>
                          ColoredBox(color: _tile),
                    ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.priceLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _title(19, weight: FontWeight.w900)),
                    if (l.moveInTotal != null) ...[
                      const SizedBox(height: 2),
                      Text('Move in ${_fullUgx(l.moveInTotal!)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _txt(11.5,
                              weight: FontWeight.w600, color: _clay)),
                    ],
                    const SizedBox(height: 4),
                    Text(l.facts,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(12.5, color: _body)),
                    const SizedBox(height: 2),
                    Text(l.address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(12.5, color: _mid)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ListenableBuilder(
                listenable: _SavedStore(),
                builder: (_, __) => _Press(
                  scale: 0.82,
                  onTap: () => _SavedStore().toggle(l.id),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      _SavedStore().isSaved(l.id)
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 22,
                      color: _SavedStore().isSaved(l.id) ? _clay : _mid,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- The results sheet -------------------------------------------------

  Widget _sheet(ScrollController controller, double safeBottom) {
    return Container(
      decoration: BoxDecoration(
        // A tint, not white. The result cards are white with a
        // hairline round them, and a white card on a white sheet is
        // only that hairline - which is the first thing to disappear
        // on a cheap screen outdoors.
        color: _tile,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(color: Color(0x1F0E1C16), blurRadius: 20, offset: Offset(0, -4)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: _results(controller, safeBottom),
    );
  }

  /// The count and the sort stay put while the list moves under them.
  Widget _pinnedHead() => SliverPersistentHeader(
        pinned: true,
        delegate: _HeadDelegate(
          height: 70,
          child: ColoredBox(
            color: _tile,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: _padH),
              child: _sheetHead(),
            ),
          ),
        ),
      );

  /// One tap for the things people filter by most, each only where it
  /// means something. The full set is behind the filter button.
  Widget _quickRow() {
    final f = _filters;
    final rent = f.type == 'rent';
    final cap = rent ? 500000 : 100000000;
    final quick = <(String, bool, _Filters)>[
      (
        'Under ${_shortUgx(cap)}',
        f.maxPrice == cap,
        f.maxPrice == cap
            ? f.copyWith(clearMaxPrice: true)
            : f.copyWith(maxPrice: cap, clearMinPrice: true),
      ),
      if (rent)
        (
          'Self-contained',
          f.selfContained,
          f.copyWith(selfContained: !f.selfContained),
        ),
      if (rent)
        (
          'Move in under 1M',
          f.maxMoveIn == 1000000,
          f.maxMoveIn == 1000000
              ? f.copyWith(clearMaxMoveIn: true)
              : f.copyWith(maxMoveIn: 1000000),
        ),
      if (f.type == 'buy')
        (
          '3+ bedrooms',
          f.beds == 3,
          f.beds == 3 ? f.copyWith(clearBeds: true) : f.copyWith(beds: 3),
        ),
      (
        'Title checked',
        f.titleChecked,
        f.copyWith(titleChecked: !f.titleChecked),
      ),
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: _padH),
        itemCount: quick.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => _Chip(
          label: quick[i].$1,
          selected: quick[i].$2,
          onTap: () => _apply(quick[i].$3),
        ),
      ),
    );
  }

  /// The grabber, the count and the sort.
  Widget _sheetHead() {
    final sorts = _Meta.current?.sortsFor(_filters.type) ?? const [];
    final noun = switch (_filters.type) {
      'buy' => _total == 1 ? 'home for sale' : 'homes for sale',
      'land' => _total == 1 ? 'plot for sale' : 'plots for sale',
      _ => _total == 1 ? 'place to rent' : 'places to rent',
    };

    return Column(
      children: [
        Container(
          width: 40,
          height: 5,
          margin: const EdgeInsets.only(top: 9, bottom: 12),
          decoration: BoxDecoration(
            color: _grab,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        // One height with the Sort button or without it, or the count
        // jumps when the results land.
        SizedBox(
          height: 40,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _loading
                      ? 'Searching…'
                      : _error != null
                          ? 'Search'
                          : '$_total $noun',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _title(19, weight: FontWeight.w800),
                ),
              ),
              if (sorts.isNotEmpty && _total > 1)
                _Press(
                  onTap: () => _openSort(sorts),
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.only(left: 14, right: 10),
                    decoration: BoxDecoration(
                      color: _white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _line),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.swap_vert_rounded,
                            size: 18, color: _brand),
                        const SizedBox(width: 5),
                        Text('Sort',
                            style: _txt(14,
                                weight: FontWeight.w700, color: _brand)),
                        const SizedBox(width: 4),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 2),
      ],
    );
  }

  /// The orders the server offers for this type, in its own words.
  Future<void> _openSort(List<(String, String)> sorts) async {
    final current = _filters.sort ?? sorts.first.$1;
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
              child:
                  Text('Sort by', style: _title(20, weight: FontWeight.w800)),
            ),
            for (final (value, label) in sorts)
              _Press(
                scale: 0.99,
                onTap: () => Navigator.of(sheet).pop(value),
                child: Container(
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(label,
                            style: _txt(16,
                                weight: value == current
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: value == current ? _brand : _ink)),
                      ),
                      if (value == current)
                        Icon(Icons.check_rounded,
                            size: 22, color: _brand),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
    if (picked != null && picked != current) {
      _apply(_filters.copyWith(sort: picked));
    }
  }

  // --- Search bar --------------------------------------------------------

  /// Rent, Buy or Land.
  ///
  /// The app had no way to change this. It opened on rentals and every
  /// house and plot for sale - half the listings - could not be reached
  /// from anywhere in it. It is the first question a visitor has, so it
  /// sits directly under the search field and never hides in a sheet.
  Widget _typeBar() => Padding(
        padding: EdgeInsets.fromLTRB(_padH, 0, _padH, 10),
        child: _Glass(
          radius: const BorderRadius.all(Radius.circular(22)),
          tint: _controlGlass,
          padding: const EdgeInsets.all(4),
          child: SizedBox(
            height: 36,
            child: Row(
              children: [
                _typeTab('rent', 'Rent'),
                _typeTab('buy', 'Buy'),
                _typeTab('land', 'Land'),
              ],
            ),
          ),
        ),
      );

  Widget _typeTab(String type, String label) {
    final on = _filters.type == type;
    return Expanded(
      child: Semantics(
        button: true,
        selected: on,
        child: _Press(
          onTap: on ? null : () => _setType(type),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: _ease,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? _brandFill : _brandFill.withOpacity(0),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(label,
                style: _txt(14.5,
                    weight: FontWeight.w700, color: on ? _snow : _body)),
          ),
        ),
      ),
    );
  }

  /// Keeps the place, drops the rest: a rent budget means nothing
  /// against the price of a house.
  void _setType(String type) {
    ZubiaSearch.openType = type;
    _apply(_Filters(type: type, q: _filters.q, district: _filters.district));
  }

  /// A floating glass bar, the way every property app opens: one field,
  /// one filter button, nothing else competing.
  Widget _searchBar(double top) {
    final active = _filters.activeCount;

    return Padding(
      padding: EdgeInsets.fromLTRB(_padH, top + 10, _padH, 10),
      child: Row(
        children: [
          if (_pushed) ...[
            _Press(
              scale: 0.9,
              onTap: () => Navigator.of(context).maybePop(),
              child: _Glass(
                tint: _controlGlass,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(Icons.arrow_back_rounded, size: 21, color: _ink),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: _Glass(
              tint: _controlGlass,
              padding: const EdgeInsets.only(left: 16, right: 6),
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    Icon(Icons.search_rounded, size: 20, color: _brand),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _query,
                        textInputAction: TextInputAction.search,
                        cursorColor: _brand,
                        style: _txt(15, color: _ink),
                        onSubmitted: (t) => _apply(_filters.copyWith(q: t.trim())),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: 'Area, district or landmark',
                          hintStyle: _txt(15, color: _mid),
                        ),
                      ),
                    ),
                    // Listens to the field, so the X is there from the first
                    // letter rather than from the next search.
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _query,
                      builder: (_, value, __) => value.text.isEmpty
                          ? const SizedBox.shrink()
                          : _Press(
                              scale: 0.85,
                              onTap: () {
                                _query.clear();
                                if (_filters.q.isNotEmpty) {
                                  _apply(_filters.copyWith(q: ''));
                                }
                              },
                              child: SizedBox(
                                width: 40,
                                height: 48,
                                child: Icon(Icons.cancel_rounded,
                                    size: 20, color: _light),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          _Press(
            scale: 0.9,
            onTap: _openFilters,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                _Glass(
                  tint: _controlGlass,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(Icons.tune_rounded,
                        size: 21, color: active > 0 ? _brand : _ink),
                  ),
                ),
                if (active > 0)
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      constraints: const BoxConstraints(minWidth: 18),
                      decoration: BoxDecoration(
                        color: _brandFill,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: _white, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: Text('$active',
                          style: _txt(10.5,
                              weight: FontWeight.w700,
                              color: _snow,
                              height: 1.2)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The applied filters, each removable with one tap.
  /// The filters that need a chip over the map: all but the ones the
  /// quick row in the sheet is already showing as switched on.
  List<(String, _Filters)> get _chips {
    final rent = _filters.type == 'rent';
    final quick = {
      'Up to ${_shortUgx(rent ? 500000 : 100000000)}',
      'Title checked',
      if (rent) 'Self-contained',
      if (rent) 'Move in ≤ 1M',
      if (_filters.type == 'buy') '3+ bd',
    };
    return _filters.chips.where((c) => !quick.contains(c.$1)).toList();
  }

  Widget _chipRow() => SizedBox(
        height: 46,
        child: ListView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(_padH, 0, _padH, 8),
          children: [
            for (final c in _chips) ...[
              _Chip(
                label: c.$1,
                selected: true,
                showClear: true,
                onTap: () => _apply(c.$2),
              ),
              const SizedBox(width: 8),
            ],
            _GhostPill(
              label: 'Clear all',
              color: _mid,
              onTap: () => _apply(_Filters(type: _filters.type)),
            ),
          ],
        ),
      );

  // --- Results -----------------------------------------------------------

  Widget _results(ScrollController controller, double safeBottom) {
    final bottom = safeBottom + (_pushed ? 28 : _tabBarHeight + 34);
    final cardW = MediaQuery.sizeOf(context).width - _padH * 2;

    final List<Widget> items;
    if (_loading) {
      items = [
        for (var i = 0; i < 3; i++)
          Container(
            decoration: BoxDecoration(
              color: _white,
              borderRadius: BorderRadius.circular(18),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Skeleton(cardW, cardW / 1.6, radius: 0),
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Skeleton(150, 20, radius: 6),
                      SizedBox(height: 10),
                      _Skeleton(210, 13, radius: 5),
                      SizedBox(height: 8),
                      _Skeleton(170, 13, radius: 5),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ];
    } else if (_error != null) {
      items = [
        _state(
          icon: Icons.cloud_off_rounded,
          iconBg: _clayPale,
          iconColor: _clay,
          title: "Couldn't load that",
          body: _error!,
          action: 'Try again',
          onAction: _load,
        ),
      ];
    } else if (_listings.isEmpty) {
      items = [
        _state(
          icon: Icons.search_off_rounded,
          iconBg: _brandPale,
          iconColor: _brand,
          title: 'No matches yet',
          body: 'Try a higher budget, a different room type, or a nearby area.',
          action: _filters.activeCount > 0 ? 'Clear filters' : null,
          onAction: _filters.activeCount > 0
              ? () => _apply(_Filters(type: _filters.type))
              : null,
        ),
      ];
    } else {
      items = const [];
    }

    final count =
        items.isEmpty ? _listings.length + (_hasMore ? 1 : 0) : items.length;

    // The sheet's own controller has to drive whatever scrolls inside
    // it, or dragging the list will not drag the sheet.
    return CustomScrollView(
      controller: controller,
      slivers: [
        _pinnedHead(),
        if (_error == null)
          SliverPadding(
            padding: const EdgeInsets.only(bottom: 14),
            sliver: SliverToBoxAdapter(child: _quickRow()),
          ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(_padH, 0, _padH, bottom),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (_, i) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: items.isNotEmpty
                    ? items[i]
                    : i < _listings.length
                        ? _card(_listings[i])
                        : _more(),
              ),
              childCount: count,
            ),
          ),
        ),
      ],
    );
  }

  Widget _more() => Center(
        child: _loadingMore
            ? Padding(
                padding: EdgeInsets.all(14),
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.4, color: _brand),
                ),
              )
            : _GhostPill(
                label: 'Show ${_total - _listings.length} more',
                onTap: _loadMore),
      );

  Widget _state({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String body,
    String? action,
    VoidCallback? onAction,
  }) =>
      Center(
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                child: Icon(icon, size: 30, color: iconColor),
              ),
              const SizedBox(height: 18),
              Text(title, style: _title(20), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(body,
                  textAlign: TextAlign.center,
                  style: _txt(15, color: _mid, height: 1.5)),
              if (action != null && onAction != null) ...[
                const SizedBox(height: 22),
                _PillButton(
                    label: action, onTap: onAction, expand: false, height: 46),
              ],
            ],
          ),
        ),
      );

  // --- One card ----------------------------------------------------------

  /*
    One result.

    The card is a real card now: white, bordered, with the photo
    clipped into its top corners and the words inside it. It used to be
    a bare photo with text loose underneath on the page background,
    which left nothing to say where one listing stopped and the next
    began except the gap between them - on a phone, scrolling fast,
    that reads as one long column rather than a stack of things you can
    pick from.

    Everything on it is a fact the server sent. Nothing here is
    computed from a guess.
  */
  Widget _card(_Listing l) {
    final badge = _badge(l);
    final ago = l.listedAgo;

    return _Press(
      scale: 0.99,
      onTap: () => _openListing(l.id),
      child: Container(
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: _cardLift,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1.95,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _PhotoStrip(photos: l.photos),

                  // Age first, because it is the fact that decides
                  // whether somebody bothers calling: a listing from
                  // five months ago is usually gone. The badge, when
                  // there is one, sits under it.
                  Positioned(
                    left: 12,
                    right: 60,
                    top: 12,
                    child: IgnorePointer(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (ago != null) _photoPill(ago),
                          if (badge != null) badge,
                        ],
                      ),
                    ),
                  ),

                  /*
                    44px of tappable area around a 27px heart.

                    The icon alone was the target before, which is
                    under half the 44px Apple and Android both ask for,
                    and it sits in the corner of a photo that is itself
                    a link - so a near miss opened the listing instead
                    of saving it.
                  */
                  Positioned(
                    right: 8,
                    top: 8,
                    child: ListenableBuilder(
                      listenable: _SavedStore(),
                      builder: (_, __) {
                        final saved = _SavedStore().isSaved(l.id);
                        return _Press(
                          scale: 0.82,
                          onTap: () => _SavedStore().toggle(l.id),
                          child: Container(
                            width: 44,
                            height: 44,
                            // Dark like the glass on the listing page, without the
                            // blur: one on every card is too much for a cheap phone.
                            decoration: const BoxDecoration(
                                color: Color(0x80101F18), shape: BoxShape.circle),
                            child: Icon(
                              saved
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 21,
                              color: saved ? _mint : _snow,
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(l.priceLabel,
                          style: _title(24, weight: FontWeight.w900)),
                      if (l.moveInTotal != null) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Move in UGX ${_shortUgx(l.moveInTotal!)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _txt(13,
                                weight: FontWeight.w600, color: _clay),
                          ),
                        ),
                      ] else
                        const Spacer(),
                      _Press(
                        scale: 0.85,
                        onTap: () => _openCardMenu(l),
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(Icons.more_horiz_rounded,
                              size: 22, color: _mid),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // A shop or an office has no rooms to count.
                        if (l.facts.isNotEmpty) ...[
                          _factsLine(l),
                          const SizedBox(height: 4),
                        ],
                        Text(l.address,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _txt(14.5, color: _mid)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The facts line with the part you compare on in bold: the room type
  /// on a rental, the numbers on a sale.
  Widget _factsLine(_Listing l) {
    final parts = l.facts.split('  |  ');
    final plain = _txt(14.5, color: _body);
    final bold = _txt(14.5, weight: FontWeight.w800, color: _ink);

    return Text.rich(
      TextSpan(children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0) TextSpan(text: '  |  ', style: _txt(14.5, color: _light)),
          if (i == 0 && l.isRent)
            TextSpan(text: parts[i], style: bold)
          else ...[
            TextSpan(
                text: RegExp(r'^[\d.]*').stringMatch(parts[i]) ?? '',
                style: bold),
            TextSpan(
                text: parts[i].replaceFirst(RegExp(r'^[\d.]*'), ''),
                style: plain),
          ],
        ],
      ]),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  /// The single badge a card may carry, in order of what a renter most
  /// needs to know. "Good price" is the server's verdict, not ours.
  Widget? _badge(_Listing l) {
    if (l.priceVerdict == 'low') return _photoPill('Good price', color: _brand);
    if (l.featured) return _photoPill('Featured', color: _clay);
    if (l.selfContained == true) return _photoPill('Self-contained');
    if (l.titleChecked) return _photoPill('Title checked');
    return null;
  }

  /// A white pill on the photo. Dark text on white reads at any photo
  /// brightness, which white-on-translucent does not.
  Widget _photoPill(String label, {Color? color}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(label,
            style: _txt(12, weight: FontWeight.w700, color: color ?? _ink)),
      );

  /*
    The "..." on a card.

    Every row in here does something. An entry that opens a sheet and
    then apologises is worse than no entry, so there is no "Hide this
    listing" and no "Report": nothing on the server records either,
    and a button that silently does nothing is the one thing people
    never forgive.

    The link is the website's own URL for the listing, not a deep link
    into the app, so whoever receives it can open it on any phone
    whether or not they have the app.
  */
  Future<void> _openCardMenu(_Listing l) async {
    final url = Uri.parse(_apiBase).resolve('/listing/${l.id}').toString();
    final saved = _SavedStore().isSaved(l.id);

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheet) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              decoration: BoxDecoration(
                color: _line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(l.titleText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _title(16)),
                  ),
                ],
              ),
            ),
            _menuRow(
              icon: saved
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              label: saved ? 'Remove from saved' : 'Save this listing',
              colour: saved ? _clay : _ink,
              onTap: () {
                _SavedStore().toggle(l.id);
                Navigator.of(sheet).pop();
              },
            ),
            _menuRow(
              icon: Icons.ios_share_rounded,
              label: 'Share',
              onTap: () {
                Navigator.of(sheet).pop();
                SharePlus.instance.share(
                  ShareParams(uri: Uri.parse(url), subject: l.titleText),
                );
              },
            ),
            _menuRow(
              icon: Icons.link_rounded,
              label: 'Copy link',
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: url));
                if (!sheet.mounted) return;
                Navigator.of(sheet).pop();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: _toast,
                    content: Text('Link copied.',
                        style: _txt(14, color: _snow)),
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _menuRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? colour,
  }) =>
      _Press(
        scale: 0.99,
        onTap: onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              Icon(icon, size: 21, color: colour ?? _ink),
              const SizedBox(width: 14),
              Text(label,
                  style: _txt(15.5,
                      weight: FontWeight.w600, color: colour ?? _ink)),
            ],
          ),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════
//  FILTER SHEET
//
//  The live count on the button is the whole point: changing a filter
//  and watching the number move tells you whether you have asked for
//  something impossible before you commit to the search.
// ═══════════════════════════════════════════════════════════════

class _FiltersSheet extends StatefulWidget {
  const _FiltersSheet({
    required this.start,
    required this.count,
    required this.prices,
  });

  final _Filters start;
  final Future<int?> Function(_Filters) count;

  /// The prices currently on screen, for the histogram above the
  /// slider.
  final List<int> prices;

  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  late _Filters _draft = widget.start;

  late final TextEditingController _min = TextEditingController(
      text: widget.start.minPrice == null ? '' : '${widget.start.minPrice}');
  late final TextEditingController _max = TextEditingController(
      text: widget.start.maxPrice == null ? '' : '${widget.start.maxPrice}');

  int? _count;
  bool _counting = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _recount();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  /// The top of the slider's range: whichever is higher, the dearest
  /// price band the server offers or the dearest place on screen, plus
  /// a tenth so the handle has somewhere to go.
  double get _ceiling {
    final steps = _Meta.current?.stepsFor(_draft.type) ?? const <int>[];
    final fromSteps = steps.isEmpty ? 0 : steps.last;
    final fromPrices = widget.prices.isEmpty
        ? 0
        : widget.prices.reduce((a, b) => a > b ? a : b);
    final top = (fromSteps > fromPrices ? fromSteps : fromPrices).toDouble();
    return top <= 0 ? 1000000 : top * 1.1;
  }

  /// Tapping through filters fires on every change. Without this the
  /// app makes a request per tap, and on a Ugandan mobile connection
  /// the answer for one arrives after the answer for the next.
  void _update(_Filters next) {
    setState(() => _draft = next);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _recount);
  }

  Future<void> _recount() async {
    setState(() => _counting = true);
    final total = await widget.count(_draft);
    if (!mounted) return;
    setState(() {
      _count = total;
      _counting = false;
    });
  }

  void _setRange(RangeValues v) {
    final top = _ceiling.round();
    final lo = v.start.round();
    final hi = v.end.round();
    _min.text = lo <= 0 ? '' : '$lo';
    _max.text = hi >= top ? '' : '$hi';
    _update(_draft.copyWith(
      minPrice: lo <= 0 ? null : lo,
      maxPrice: hi >= top ? null : hi,
      clearMinPrice: lo <= 0,
      clearMaxPrice: hi >= top,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    _ui = (mq.size.width / 390).clamp(0.86, 1.08);
    _dark = _isDark(mq);
    final meta = _Meta.current;
    final isRent = _draft.type == 'rent';
    final ceiling = _ceiling;

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, controller) => Container(
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  _CircleBtn(
                    icon: Icons.arrow_back_rounded,
                    size: 36,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Text('Filters',
                        textAlign: TextAlign.center, style: _title(18)),
                  ),
                  _GhostPill(
                    label: 'Reset',
                    onTap: () {
                      _min.clear();
                      _max.clear();
                      _update(_Filters(type: _draft.type));
                    },
                  ),
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: _line),

            Expanded(
              child: ListView(
                controller: controller,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  _block([
                    _SectionHead(isRent ? 'Monthly rent' : 'Price'),
                    const SizedBox(height: 14),
                    _PriceHistogram(
                      prices: widget.prices,
                      ceiling: ceiling,
                      from: (_draft.minPrice ?? 0).toDouble(),
                      to: (_draft.maxPrice ?? ceiling.round()).toDouble(),
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        activeTrackColor: _brandFill,
                        inactiveTrackColor: _line,
                        thumbColor: _snow,
                        overlayColor: _brand.withOpacity(0.12),
                        rangeThumbShape: const RoundRangeSliderThumbShape(
                            enabledThumbRadius: 11, elevation: 2),
                        showValueIndicator: ShowValueIndicator.never,
                      ),
                      child: RangeSlider(
                        min: 0,
                        max: ceiling,
                        values: RangeValues(
                          (_draft.minPrice ?? 0).toDouble().clamp(0, ceiling),
                          (_draft.maxPrice ?? ceiling.round())
                              .toDouble()
                              .clamp(0, ceiling),
                        ),
                        onChanged: _setRange,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: _MoneyField(
                            controller: _min,
                            hint: 'No min',
                            label: 'Min',
                            onDone: (v) => _update(v == null
                                ? _draft.copyWith(clearMinPrice: true)
                                : _draft.copyWith(minPrice: v)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MoneyField(
                            controller: _max,
                            hint: 'No max',
                            label: 'Max',
                            onDone: (v) => _update(v == null
                                ? _draft.copyWith(clearMaxPrice: true)
                                : _draft.copyWith(maxPrice: v)),
                          ),
                        ),
                      ],
                    ),
                  ]),

                  if (isRent) ...[
                    _bandGap(),
                    _block([
                      _SectionHead('Cash to move in'),
                      const SizedBox(height: 4),
                      // Monthly rent is not what stops people moving:
                      // the advance, deposit and broker's cut together
                      // are, and they routinely come to four or five
                      // months of rent in one payment.
                      Text('Advance, deposit and any broker fee together.',
                          style: _txt(14, color: _mid, height: 1.45)),
                      const SizedBox(height: 14),
                      _valueChips(
                        labels: [
                          for (final s in meta?.moveInSteps ?? const <int>[])
                            'Up to ${_shortUgx(s)}',
                        ],
                        values: meta?.moveInSteps ?? const <int>[],
                        selected: _draft.maxMoveIn,
                        onChanged: (v) => _update(v == null
                            ? _draft.copyWith(clearMaxMoveIn: true)
                            : _draft.copyWith(maxMoveIn: v)),
                      ),
                    ]),
                    _bandGap(),
                    _block([
                      _SectionHead('Room type'),
                      const SizedBox(height: 4),
                      Text(
                        'A single room and a one bedroom are priced very '
                        'differently.',
                        style: _txt(14, color: _mid, height: 1.45),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 10,
                        children: [
                          for (final u
                              in meta?.unitTypes ?? const <Map<String, dynamic>>[])
                            _Chip(
                              // The local word in brackets, because
                              // "muzigo" is what people say out loud.
                              label: u['localName'] == null
                                  ? '${u['label']}'
                                  : '${u['label']} (${u['localName']})',
                              selected: _draft.unit == u['value'],
                              onTap: () => _update(
                                _draft.unit == u['value']
                                    ? _draft.copyWith(clearUnit: true)
                                    : _draft.copyWith(
                                        unit: u['value'] as String),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _switchRow(
                        title: 'Self-contained only',
                        sub: 'Toilet and shower inside the unit',
                        value: _draft.selfContained,
                        onChanged: (v) =>
                            _update(_draft.copyWith(selfContained: v)),
                      ),
                    ]),
                  ] else ...[
                    _bandGap(),
                    _block([
                      if (_draft.type != 'land') ...[
                      _SectionHead('Bedrooms'),
                      const SizedBox(height: 14),
                      _valueChips(
                        labels: const ['1+', '2+', '3+', '4+', '5+'],
                        values: const [1, 2, 3, 4, 5],
                        selected: _draft.beds,
                        onChanged: (v) => _update(v == null
                            ? _draft.copyWith(clearBeds: true)
                            : _draft.copyWith(beds: v)),
                      ),
                      const SizedBox(height: 18),
                      ],
                      _switchRow(
                        title: 'Title checked only',
                        sub: 'We searched the title at the land registry',
                        value: _draft.titleChecked,
                        onChanged: (v) =>
                            _update(_draft.copyWith(titleChecked: v)),
                      ),
                    ]),
                  ],

                  _bandGap(),
                  _block([
                    _SectionHead('District'),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 10,
                      children: [
                        for (final d in meta?.districts ?? const <String>[])
                          _Chip(
                            label: d,
                            selected: _draft.district == d,
                            onTap: () => _update(_draft.copyWith(
                                district: _draft.district == d ? '' : d)),
                          ),
                      ],
                    ),
                  ]),
                ],
              ),
            ),

            Container(
              decoration: BoxDecoration(
                color: _white,
                border: Border(top: BorderSide(color: _line)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: _PillButton(
                    label: _counting
                        ? 'Counting…'
                        : _count == null
                            ? 'See results'
                            : 'See $_count ${_count == 1 ? 'result' : 'results'}',
                    // Live even on zero: disabling it would trap someone
                    // who has over-filtered with no way out but close.
                    onTap: () => Navigator.of(context).pop(_draft),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _block(List<Widget> children) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      );

  /// The thick grey rule between groups of filters — cheaper to read
  /// than a card edge round each one.
  Widget _bandGap() => Container(height: 8, color: _band);

  /// A wrapping row of values where tapping the selected one clears it.
  Widget _valueChips({
    required List<String> labels,
    required List<int> values,
    required int? selected,
    required void Function(int?) onChanged,
  }) =>
      Wrap(
        spacing: 8,
        runSpacing: 10,
        children: [
          for (var i = 0; i < labels.length && i < values.length; i++)
            _Chip(
              label: labels[i],
              selected: selected == values[i],
              onTap: () => onChanged(selected == values[i] ? null : values[i]),
            ),
        ],
      );

  Widget _switchRow({
    required String title,
    required String sub,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) =>
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: _txt(16, weight: FontWeight.w600, color: _ink)),
                const SizedBox(height: 2),
                Text(sub, style: _txt(13.5, color: _mid, height: 1.35)),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: _snow,
            activeTrackColor: _brandFill,
            inactiveThumbColor: _snow,
            inactiveTrackColor: _grab,
            trackOutlineColor:
                MaterialStateProperty.all(Colors.transparent),
          ),
        ],
      );
}

/// One price pin on the map.
///
/// It grows and darkens when chosen, which is the whole feedback for a
/// tap on a map — without it nothing on screen says which of forty
/// pins you actually hit.
///
/// `AnimatedScale`, built into Flutter. An animation package would be
/// weight on the download for an effect a stock widget already gives.
class _MapPin extends StatelessWidget {
  const _MapPin({
    required this.label,
    required this.selected,
    required this.saved,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool saved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: AnimatedScale(
            scale: selected ? 1.18 : 1,
            duration: const Duration(milliseconds: 220),
            curve: _ease,
            // The point is the place, so it grows from there.
            alignment: Alignment.bottomCenter,
            /*
              Brand green, matching .zb-pin on the website, and the same
              price tag as the map on the listing page.

              Chosen goes darker, not lighter: on this pale map a white
              pin is very nearly the map.
            */
            child: CustomPaint(
              painter: _PinPainter(selected ? _ink : _brandFill),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(11, 6, 11, 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (saved) ...[
                      Icon(Icons.favorite_rounded,
                          size: 11, color: selected ? _white : _snow),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      label,
                      style: _txt(13,
                          weight: FontWeight.w800,
                          color: selected ? _white : _snow,
                          height: 1.1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

/// A price box with its own label above it.
class _MoneyField extends StatelessWidget {
  const _MoneyField({
    required this.controller,
    required this.hint,
    required this.label,
    required this.onDone,
  });

  final TextEditingController controller;
  final String hint;
  final String label;
  final void Function(int?) onDone;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _txt(13.5, weight: FontWeight.w600, color: _mid)),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            cursorColor: _brand,
            style: _txt(16, color: _ink),
            onSubmitted: (v) => onDone(int.tryParse(v)),
            onEditingComplete: () => onDone(int.tryParse(controller.text)),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: _txt(16, color: _light),
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: _line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: _line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: _brand, width: 1.6),
              ),
            ),
          ),
        ],
      );
}

/// The bars above the price slider: how many of the places on screen
/// sit in each price band.
///
/// Drawn from the results already loaded rather than from a separate
/// request, so it costs nothing on a metered connection. It is a shape,
/// not a statistic — enough to show where the market actually is before
/// someone drags the handle somewhere empty.
class _PriceHistogram extends StatelessWidget {
  const _PriceHistogram({
    required this.prices,
    required this.ceiling,
    required this.from,
    required this.to,
  });

  final List<int> prices;
  final double ceiling;
  final double from;
  final double to;

  static const int _buckets = 28;

  @override
  Widget build(BuildContext context) {
    if (prices.isEmpty || ceiling <= 0) return const SizedBox(height: 56);

    final counts = List<int>.filled(_buckets, 0);
    for (final p in prices) {
      var i = (p / ceiling * _buckets).floor();
      if (i < 0) i = 0;
      if (i >= _buckets) i = _buckets - 1;
      counts[i]++;
    }
    final peak = counts.reduce((a, b) => a > b ? a : b);
    if (peak == 0) return const SizedBox(height: 56);

    return SizedBox(
      height: 56,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < _buckets; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: Container(
                  // A band with nothing in it still gets a sliver, so
                  // the row reads as a range rather than as gaps.
                  height: (counts[i] / peak * 52).clamp(3.0, 52.0),
                  decoration: BoxDecoration(
                    // Bars inside the chosen range are green, the rest
                    // grey, so the slider and the shape agree at a
                    // glance.
                    color: _inRange(i) ? _brand : _line,
                    borderRadius: BorderRadius.circular(1.5),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  bool _inRange(int i) {
    final lo = i / _buckets * ceiling;
    final hi = (i + 1) / _buckets * ceiling;
    return hi >= from && lo <= to;
  }
}

/// A fixed-height header that stays at the top of the results.
class _HeadDelegate extends SliverPersistentHeaderDelegate {
  const _HeadDelegate({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      SizedBox.expand(child: child);

  @override
  bool shouldRebuild(_HeadDelegate old) => true;
}
