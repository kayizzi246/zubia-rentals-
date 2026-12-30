// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, PointerScrollEvent, PointerSignalEvent;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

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
// ═══════════════════════════════════════════════════════════════
const String _apiBase = 'https://zubia-rentals.vercel.app';

// The listing to show travels in `ZubiaListing.openId` — a static on
// the widget class, declared further down.
//
// It has to be a static rather than a top-level variable: FlutterFlow
// generates `custom_code/widgets/index.dart` as a list of
// `export 'zubia_listing.dart' show ZubiaListing;` lines, so the widget
// class is the only thing that crosses from one custom widget file to
// another. A top-level variable is simply not visible, and the build
// fails with "The setter 'zubiaListingId' isn't defined".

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
//  TOKENS — identical in home, search, listing, saved and profile.
// ═══════════════════════════════════════════════════════════════
Color get _white =>
    _dark ? const Color(0xFF1A211D) : const Color(0xFFFFFFFF);
Color get _ink =>
    _dark ? const Color(0xFFF1F5F2) : const Color(0xFF10291F);
Color get _inkSoft =>
    _dark ? const Color(0xFFD0DAD4) : const Color(0xFF26443A);
Color get _mid =>
    _dark ? const Color(0xFFA5B2AA) : const Color(0xFF5C6B62);
Color get _light =>
    _dark ? const Color(0xFF7D8A83) : const Color(0xFF9BA8A0);
Color get _hairline =>
    _dark ? const Color(0xFF2C3530) : const Color(0xFFE9E6DF);
Color get _tile =>
    _dark ? const Color(0xFF0F1412) : const Color(0xFFF8F7F3);
Color get _brand =>
    _dark ? const Color(0xFF7CCB7E) : const Color(0xFF1C771D);
Color get _brandPale =>
    _dark ? const Color(0xFF1D3521) : const Color(0xFFEDF7ED);

/// Mint, for marks that sit on a dark photo overlay, where the brand
/// green is too close to the dark behind it to read.
const Color _mint = Color(0xFF9BD79C);
Color get _clay =>
    _dark ? const Color(0xFFF0A080) : const Color(0xFFA8441F);
Color get _clayPale =>
    _dark ? const Color(0xFF38241B) : const Color(0xFFFBF1EC);
Color get _ember =>
    _dark ? const Color(0xFFFF8A7A) : const Color(0xFFC0392B);

/// White whatever the setting: words on green, marks on a photo.
const Color _snow = Color(0xFFFFFFFF);

/// Green behind white words. In the dark it is not the green that
/// words are written in, which has to be much paler to read.
Color get _brandFill =>
    _dark ? const Color(0xFF23862A) : const Color(0xFF1C771D);

/// Grabbers and outlines.
Color get _grab =>
    _dark ? const Color(0xFF46514A) : const Color(0xFFD9D5CB);

/// A plain round button on a bar.
Color get _wash =>
    _dark ? const Color(0x1FFFFFFF) : const Color(0x12102A1F);

/// The message at the foot of the screen.
Color get _toast =>
    _dark ? const Color(0xFF2E3B34) : const Color(0xFF10291F);

/// Behind the map while it loads.
Color get _mapBg =>
    _dark ? const Color(0xFF242826) : const Color(0xFFF2F3F4);

const Cubic _ease = Cubic(0.23, 1, 0.32, 1);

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
  if (s >= 24) return -0.025;
  if (s >= 20) return -0.020;
  if (s >= 17) return -0.013;
  if (s >= 15) return -0.007;
  if (s >= 13) return 0.0;
  return 0.008;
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
    color: color ?? _inkSoft,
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
    all four widgets at once.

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
    _font(size, weight: weight, color: color ?? _ink, height: 1.15);

TextStyle _txt(double size,
        {FontWeight weight = FontWeight.w400,
        Color? color,
        double height = 1.3}) =>
    _font(size, weight: weight, color: color, height: height);

/// The soft lift under every panel and card, as on the website.
const List<BoxShadow> _lift = [
  BoxShadow(color: Color(0x14102A1F), blurRadius: 2, offset: Offset(0, 1)),
  BoxShadow(
      color: Color(0x1F102A1F),
      blurRadius: 20,
      spreadRadius: -8,
      offset: Offset(0, 8)),
];

class _Pressable extends StatefulWidget {
  const _Pressable({required this.child, this.onTap, this.scale = 0.96});

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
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
          duration: Duration(milliseconds: _down ? 100 : 160),
          curve: _ease,
          child: widget.child,
        ),
      );
}

class _Skeleton extends StatefulWidget {
  const _Skeleton(this.width, this.height, {this.radius = 12});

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
            color: Color.lerp(_tile, _hairline, _c.value),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════
//  GLASS
//
//  Blur, a tint, and a rim that is bright where light would catch it.
//  The rim is what makes it read as glass and not as a grey box.
//
//  Used only on what floats: the bars, the round buttons, the map
//  controls, the enquiry sheet. Panels you read from stay solid white.
//  Glass behind a paragraph is harder to read, and every blur is work
//  for a cheap phone.
//
//  With "Increase contrast" switched on in the phone's settings, the
//  blur goes and the tint turns solid.
// ═══════════════════════════════════════════════════════════════
Color get _glassLight =>
    _dark ? const Color(0xA61C2420) : const Color(0xB3FFFFFF);
const Color _glassDark = Color(0x94101F18);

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

/// A round control. Dark glass over a photo, which reads on a bright
/// sky and a dark room alike; light glass over a map; a plain disc on
/// a bar that is already glass.
enum _Disc { dark, light, plain }

class _RoundButton extends StatelessWidget {
  const _RoundButton(
    this.icon, {
    required this.label,
    required this.onTap,
    this.disc = _Disc.light,
    this.colour,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final _Disc disc;
  final Color? colour;

  @override
  Widget build(BuildContext context) {
    final face = SizedBox(
      width: 44,
      height: 44,
      child: Icon(icon,
          size: 21, color: colour ?? (disc == _Disc.dark ? _snow : _ink)),
    );
    return Semantics(
      button: true,
      label: label,
      child: _Pressable(
        scale: 0.88,
        onTap: onTap,
        child: disc == _Disc.plain
            ? DecoratedBox(
                decoration: BoxDecoration(
                    color: _wash, shape: BoxShape.circle),
                child: face,
              )
            : _Glass(
                dark: disc == _Disc.dark,
                blur: 16,
                radius: const BorderRadius.all(Radius.circular(22)),
                child: face,
              ),
      ),
    );
  }
}

/// An icon and a word on glass.
class _GlassPill extends StatelessWidget {
  const _GlassPill(this.icon, this.label,
      {required this.onTap, this.dark = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final ink = dark ? _snow : _ink;
    return Semantics(
      button: true,
      child: _Pressable(
        onTap: onTap,
        child: _Glass(
          dark: dark,
          blur: 16,
          radius: const BorderRadius.all(Radius.circular(20)),
          padding: const EdgeInsets.symmetric(horizontal: 13),
          child: SizedBox(
            height: 40,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 17, color: ink),
                const SizedBox(width: 6),
                Text(label,
                    style: _txt(13.5, weight: FontWeight.w700, color: ink)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A text field styled to match the tiles, with no Material underline
/// or outline fighting the flat look.
class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    this.validator,
    this.keyboardType,
    this.maxLines = 1,
    this.capitalisation = TextCapitalization.none,
  });

  final TextEditingController controller;
  final String hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final int maxLines;
  final TextCapitalization capitalisation;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        maxLines: maxLines,
        textCapitalization: capitalisation,
        cursorColor: _brand,
        style: _txt(15, color: _ink),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: _txt(15, color: _light),
          filled: true,
          fillColor: _tile,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _hairline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _hairline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: _brand, width: 1.5),
          ),
          errorStyle: _txt(12, color: _ember),
        ),
      );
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

Map<String, dynamic> _unwrap(http.Response res) {
  Map<String, dynamic> body;
  try {
    body = jsonDecode(res.body) as Map<String, dynamic>;
  } catch (_) {
    throw _ApiError('The server sent something unexpected. Try again.');
  }

  // The server wraps every response as { data } or { error }, so a
  // failure arrives with the wording it wrote — including the
  // rate-limit message, which explains itself better than "429" would.
  final error = body['error'];
  if (error is Map<String, dynamic>) {
    throw _ApiError(error['message'] as String? ?? 'Something went wrong.');
  }
  final data = body['data'];
  if (data is Map<String, dynamic>) return data;
  throw _ApiError('The server sent no data.');
}

Future<Map<String, dynamic>> _apiGet(String path) async {
  try {
    final res = await http.get(
      Uri.parse(_apiBase).resolve(path),
      headers: const {'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 20));
    return _unwrap(res);
  } on _ApiError {
    rethrow;
  } catch (_) {
    throw _ApiError("Can't reach Zubia. Check your connection.");
  }
}

Future<Map<String, dynamic>> _apiPost(String path, Object body) async {
  try {
    final res = await http
        .post(
          Uri.parse(_apiBase).resolve(path),
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 20));
    return _unwrap(res);
  } on _ApiError {
    rethrow;
  } catch (_) {
    throw _ApiError("Can't reach Zubia. Check your connection.");
  }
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
  bool get titleChecked => json['titleChecked'] as bool? ?? false;
  bool? get selfContained => json['selfContained'] as bool?;
  String get description => json['description'] as String? ?? '';
  String get tenure => json['tenure'] as String? ?? '';
  String get sellerType => json['sellerType'] as String? ?? 'owner';
  String? get sellerName => json['sellerName'] as String?;
  String? get sellerPhone => json['sellerPhone'] as String?;

  /// The unit in words, from the server. Never the raw code: writing
  /// it out here is what produced "bq" on the page where the website
  /// says "Boys' quarters".
  String? get unitLabel => json['unitLabel'] as String?;
  String? get bathroomLabel => json['bathroomLabel'] as String?;

  /// What the words mean, for somebody renting or buying for the first
  /// time. The server's wording, so it matches the website.
  String? get unitNote => json['unitNote'] as String?;
  String? get bathroomNote => json['bathroomNote'] as String?;
  String? get tenureNote => json['tenureNote'] as String?;

  bool? get ownKitchen => json['ownKitchen'] as bool?;
  /// Water and power in the server's words, not ours. Writing the
  /// mapping out here would have printed "piped inside" and "own yaka"
  /// where the website says "Tap inside" and "Own Yaka meter" - the
  /// codes are not what you would guess from the labels.
  String? get waterLabel => json['waterLabel'] as String?;
  String? get powerLabel => json['powerLabel'] as String?;
  bool? get fenced => json['fenced'] as bool?;

  /// What to check before handing over money, written by the server so
  /// the website and the app give identical advice. It is different
  /// for a rental and for a sale, which is why it is not a constant
  /// in here.
  List<String> get safety =>
      ((json['safety'] as List?) ?? const []).cast<String>().toList();

  /// "Listed 33 days ago". toLocal() first: the server sends UTC, and
  /// subtracting it from a local now() in Kampala reads three hours
  /// into the future and says "Just listed" all day.
  String? get listedAgo {
    final raw = json['createdAt'] as String?;
    final at = raw == null ? null : DateTime.tryParse(raw)?.toLocal();
    if (at == null) return null;
    final days = DateTime.now().difference(at).inDays;
    if (days <= 0) return 'Just listed';
    if (days == 1) return 'Listed 1 day ago';
    if (days < 60) return 'Listed $days days ago';
    return 'Listed ${(days / 30.44).round()} months ago';
  }

  List<String> get photos => ((json['photos'] as List?) ?? const [])
      .map((p) => Uri.parse(_apiBase).resolve(p as String).toString())
      .toList(growable: false);

  Map<String, dynamic>? get moveIn => json['moveIn'] as Map<String, dynamic>?;
  int? get moveInTotal => (moveIn?['totalUGX'] as num?)?.toInt();

  /*
    Whether the move-in figure is this listing's own terms, or the
    usual Kampala terms standing in for terms it never gave.

    The server sends this flag and says plainly why: a client that
    ignores it "will print an invented figure as a quote". This one
    did. Every sample listing happens to state its terms, so the app
    looked right in testing and would have started quoting made-up
    cash the first time a real agent left the fields empty - on the
    single number a Ugandan renter decides on, for a place they are
    about to travel across the city to see.

    Defaults to true: if the flag is missing, treat the number as a
    guess. Wrongly hedging a real figure costs a line of text. Wrongly
    presenting a guess as a quote costs somebody their fare, or their
    deposit.
  */
  bool get moveInAssumed => moveIn?['assumed'] as bool? ?? true;

  List<String> get moveInWarnings =>
      ((moveIn?['warnings'] as List?) ?? const []).cast<String>().toList();

  /// The lines behind the total, as the server writes them: a label, an
  /// amount, and sometimes a note in plain words ("Refundable when you
  /// leave, if nothing is damaged. Get it in writing.").
  ///
  /// Taken from the server rather than rebuilt here, for the same
  /// reason the total is: the website, the app and anything built later
  /// must never word this differently.
  ///
  /// A zero line is kept when it carries a note, because "the landlord
  /// pays the broker on this one" is worth more than a hidden row.
  List<Map<String, dynamic>> get moveInLines =>
      (((moveIn?['breakdown'] as List?) ?? const [])
              .cast<Map<String, dynamic>>())
          .where((r) =>
              ((r['amountUGX'] as num?)?.toInt() ?? 0) > 0 ||
              (r['note'] as String?)?.isNotEmpty == true)
          .toList(growable: false);

  String get priceLabel => 'UGX ${_shortUgx(priceUGX)}${isRent ? '/mo' : ''}';

  /// "12 decimals", or acres once there are a hundred of them.
  String get sizeLabel {
    if (sizeDecimals < 100) return '$sizeDecimals decimals';
    final acres = (sizeDecimals / 100)
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'\.?0+$'), '');
    return '$acres ${sizeDecimals == 100 ? 'acre' : 'acres'}';
  }

  /// The facts line, a piece at a time. Only what this listing has:
  /// land has no bedrooms, and "0 beds" is a lie, not a fact.
  ///
  /// A rental leads with the room type, because "Boys' quarters" says
  /// what "1 bd" does not.
  List<String> get factParts => <String>[
        if (isRent && unitLabel != null)
          unitLabel!
        else if (bedrooms != null)
          '$bedrooms ${bedrooms == 1 ? 'bd' : 'bds'}',
        if (!isRent && bathrooms != null) '$bathrooms ba',
        if (isRent && selfContained == true) 'Self-contained',
        if (!isRent && sizeDecimals > 0) sizeLabel,
        isRent
            ? 'For rent'
            : type == 'land'
                ? 'Land for sale'
                : 'For sale',
      ];

  String get tenureLabel => switch (tenure) {
        'mailo' => 'Mailo',
        'freehold' => 'Freehold',
        'leasehold' => 'Leasehold',
        'kibanja' => 'Kibanja',
        'condominium' => 'Condominium',
        _ => tenure,
      };

  /// Where it is. Many titles already end in the area, and adding it
  /// again printed "Munyonyo, Munyonyo, Kampala".
  String get address => <String>[
        titleText,
        if (!titleText.toLowerCase().contains(area.toLowerCase())) area,
        district,
      ].where((p) => p.isNotEmpty).join(', ');

  String get sellerRole => switch (sellerType) {
        'broker' => 'Broker',
        'agency' => 'Agency',
        'developer' => 'Developer',
        _ => isRent ? 'Landlord' : 'Owner',
      };

  Map<String, dynamic>? get _typical =>
      isRent ? json['typicalRent'] as Map<String, dynamic>? : null;
  int? get rentLow => (_typical?['lowUGX'] as num?)?.toInt();
  int? get rentHigh => (_typical?['highUGX'] as num?)?.toInt();
  String? get rentVerdict => _typical?['verdict'] as String?;

  double get lat => (json['lat'] as num?)?.toDouble() ?? 0;
  double get lng => (json['lng'] as num?)?.toDouble() ?? 0;

  /// 0,0 is the sea off Ghana. It means nobody filled it in.
  bool get hasSpot => lat != 0 || lng != 0;

  /// "Ntinda, Kampala", or just the one of them there is.
  String get place => <String>[area, if (district != area) district]
      .where((p) => p.isNotEmpty)
      .join(', ');

  // Both hand over to Google Maps, which knows Kampala's traffic.
  String get directionsUrl =>
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng';
  String get streetViewUrl =>
      'https://www.google.com/maps/@?api=1&map_action=pano&viewpoint=$lat,$lng';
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

/// "7 bds | 5 ba | 12 decimals | House for rent": numbers heavy, words
/// light, so the line can be read without being read.
Widget _factsLine(_Listing l, {double size = 15, int? maxLines}) {
  final number = RegExp(r'^([\d.,]+)(.*)$');
  final spans = <InlineSpan>[];
  final parts = l.factParts;
  for (var i = 0; i < parts.length; i++) {
    if (i > 0) {
      spans.add(TextSpan(text: '  |  ', style: _txt(size, color: _light)));
    }
    final m = number.firstMatch(parts[i]);
    if (m == null) {
      // A room type leads the line, so it is heavy too.
      spans.add(TextSpan(
          text: parts[i],
          style: i == 0 && parts.length > 1
              ? _txt(size, weight: FontWeight.w800, color: _ink)
              : null));
    } else {
      spans.add(TextSpan(
          text: m.group(1),
          style: _txt(size, weight: FontWeight.w800, color: _ink)));
      spans.add(TextSpan(text: m.group(2)));
    }
  }
  return Text.rich(
    TextSpan(children: spans),
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
    style: _txt(size, color: _inkSoft, height: 1.4),
  );
}

/// A photo that fails quietly to a flat tile.
Widget _photoOf(String url, {int? cacheWidth}) => CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      memCacheWidth: cacheWidth,
      placeholder: (_, __) => ColoredBox(color: _hairline),
      errorWidget: (_, __, ___) => ColoredBox(color: _hairline),
    );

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

/// One place in a list: photo you can swipe, price, facts, address.
class _ListingCard extends StatefulWidget {
  const _ListingCard({required this.listing, required this.onTap});

  final _Listing listing;
  final VoidCallback onTap;

  @override
  State<_ListingCard> createState() => _ListingCardState();
}

class _ListingCardState extends State<_ListingCard> {
  int _at = 0;

  @override
  Widget build(BuildContext context) {
    final l = widget.listing;
    final photos = l.photos;
    return _Pressable(
      scale: 0.985,
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: _lift,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1.95,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (photos.isEmpty)
                    ColoredBox(
                      color: _hairline,
                      child: Icon(Icons.image_not_supported_outlined,
                          color: _light, size: 28),
                    )
                  else
                    ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context).copyWith(
                          dragDevices: PointerDeviceKind.values.toSet()),
                      child: PageView.builder(
                        itemCount: photos.length,
                        onPageChanged: (i) => setState(() => _at = i),
                        itemBuilder: (_, i) =>
                            _photoOf(photos[i], cacheWidth: 900),
                      ),
                    ),
                  if (l.listedAgo != null)
                    Positioned(
                      left: 12,
                      top: 12,
                      child: _agePill(l.listedAgo!),
                    ),
                  if (photos.length > 1)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 12,
                      child: IgnorePointer(
                        child: Center(
                          child: _Dots(count: photos.length, at: _at),
                        ),
                      ),
                    ),
                  Positioned(right: 8, top: 8, child: _heart(l.id)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 13, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.priceLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _title(24, weight: FontWeight.w900)),
                  const SizedBox(height: 5),
                  _factsLine(l, size: 14.5, maxLines: 1),
                  const SizedBox(height: 2),
                  Text(l.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _txt(14.5, color: _inkSoft, height: 1.4)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heart(String id) => ListenableBuilder(
        listenable: _SavedStore(),
        builder: (_, __) {
          final saved = _SavedStore().isSaved(id);
          return _RoundButton(
            saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            label: saved ? 'Remove from saved' : 'Save',
            disc: _Disc.dark,
            colour: saved ? _mint : null,
            onTap: () => _SavedStore().toggle(id),
          );
        },
      );
}

Widget _agePill(String listedAgo) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(listedAgo.replaceFirst('Listed ', ''),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _txt(13, weight: FontWeight.w700, color: _ink)),
    );

// ═══════════════════════════════════════════════════════════════
//  THE MAP
//
//  Drawn here from ordinary map tiles, with cached_network_image doing
//  the downloading. No map package, so nothing new to declare in
//  FlutterFlow and no version of one to fall out with.
// ═══════════════════════════════════════════════════════════════

/// Mapbox token, starting "pk.". Optional.
///
/// Empty: OpenStreetMap's own tiles. Free and fine for building and a
/// small launch, but they are run by volunteers, come with no promise
/// of staying up, and may be cut off for an app that uses them heavily.
///
/// Set: sharper Mapbox streets, and a satellite button appears. Get
/// one before a real launch. Mapbox bills by the tile past its free
/// allowance, and asks for its logo as well as the credit line below.
const String _mapboxToken = '';

bool get _hasMapbox => _mapboxToken.isNotEmpty;

/// Softens OpenStreetMap's colours so the prices stand out. The same
/// numbers as Search and the website: see _mapFilter in search.dart.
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

  const lr = 0.213, lg = 0.715, lb = 0.072;
  const s = 0.45, k = 1.06 * 0.93, o = 1.06 * 127.5 * (1 - 0.93);
  const r = lr * (1 - s), g = lg * (1 - s), b = lb * (1 - s);
  return const ColorFilter.matrix(<double>[
    k * (r + s), k * g, k * b, 0, o,
    k * r, k * (g + s), k * b, 0, o,
    k * r, k * g, k * (b + s), 0, o,
    0, 0, 0, 1, 0,
  ]);
}

/// OpenStreetMap blocks apps that do not say who they are.
const Map<String, String> _tileHeaders = {
  'User-Agent': 'ZubiaRentals/1.0 (+https://zubia-rentals.vercel.app)',
};

/// How far from the dot a place may really be, in metres. Drawn as the
/// shaded circle.
const double _spotRadius = 350;

const double _minZoom = 8;
const double _maxZoom = 18;

double _mercX(double lng) => (lng + 180) / 360;
double _mercY(double lat) {
  final r = lat * math.pi / 180;
  return (1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) / 2;
}

/// The whole world's width in logical pixels at this zoom.
double _worldPx(double zoom) => 256 * math.pow(2, zoom).toDouble();

/// Straight-line kilometres.
double _kmBetween(_Listing a, _Listing b) {
  const rad = math.pi / 180;
  final dLat = (b.lat - a.lat) * rad;
  final dLng = (b.lng - a.lng) * rad;
  final h = math.pow(math.sin(dLat / 2), 2) +
      math.cos(a.lat * rad) *
          math.cos(b.lat * rad) *
          math.pow(math.sin(dLng / 2), 2);
  return 12742 * math.asin(math.min(1.0, math.sqrt(h)));
}

/// Tiles, the shaded area round [home], and a price on every place.
class _TileMap extends StatefulWidget {
  const _TileMap({
    super.key,
    required this.home,
    required this.places,
    required this.selectedId,
    this.zoom = 14,
    this.satellite = false,
    this.interactive = true,
    this.focusDy = 0,
    this.onPlace,
  });

  final _Listing home;

  /// Every place to mark, [home] included.
  final List<_Listing> places;
  final String selectedId;
  final double zoom;
  final bool satellite;
  final bool interactive;

  /// Raises whatever the map is centred on by this many pixels, clear
  /// of the cards along the bottom.
  final double focusDy;
  final ValueChanged<_Listing>? onPlace;

  @override
  State<_TileMap> createState() => _TileMapState();
}

class _TileMapState extends State<_TileMap>
    with SingleTickerProviderStateMixin {
  late double _zoom = widget.zoom;
  late double _x = _mercX(widget.home.lng);
  late double _y =
      _mercY(widget.home.lat) + widget.focusDy / _worldPx(widget.zoom);

  // Made in initState and not lazily: a map that never moved would
  // otherwise create it for the first time inside dispose, and throw.
  late final AnimationController _move;
  double _x0 = 0, _y0 = 0, _z0 = 0, _x1 = 0, _y1 = 0, _z1 = 0;

  // A pinch: the zoom it began at and the point on earth under it.
  double _startZoom = 0, _anchorX = 0, _anchorY = 0;
  Offset _doubleTapAt = Offset.zero;
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    _move = AnimationController(vsync: this)..addListener(_step);
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  void _step() {
    final t = _ease.transform(_move.value);
    setState(() {
      _x = _x0 + (_x1 - _x0) * t;
      _y = _y0 + (_y1 - _y0) * t;
      _zoom = _z0 + (_z1 - _z0) * t;
    });
  }

  void _glide(double x, double y, double zoom, {int ms = 420}) {
    _x0 = _x;
    _y0 = _y;
    _z0 = _zoom;
    _x1 = x.clamp(0.0, 1.0).toDouble();
    _y1 = y.clamp(0.0, 1.0).toDouble();
    _z1 = zoom.clamp(_minZoom, _maxZoom).toDouble();
    _move.duration = Duration(milliseconds: ms);
    _move.forward(from: 0);
  }

  void flyTo(_Listing l, {double? zoom}) {
    final z = zoom ?? math.max(_zoom, 13.0);
    _glide(_mercX(l.lng), _mercY(l.lat) + widget.focusDy / _worldPx(z), z);
  }

  /// Zooms about a point on screen, or about the raised centre.
  void zoomBy(double by, {Offset? about}) {
    final z = (_zoom + by).clamp(_minZoom, _maxZoom).toDouble();
    final c = _size.center(Offset.zero);
    final d = (about ?? c.translate(0, -widget.focusDy)) - c;
    final k = 1 / _worldPx(_zoom) - 1 / _worldPx(z);
    _glide(_x + d.dx * k, _y + d.dy * k, z, ms: 260);
  }

  void _onStart(ScaleStartDetails e) {
    _move.stop();
    final d = e.localFocalPoint - _size.center(Offset.zero);
    _startZoom = _zoom;
    _anchorX = _x + d.dx / _worldPx(_zoom);
    _anchorY = _y + d.dy / _worldPx(_zoom);
  }

  void _onUpdate(ScaleUpdateDetails e) {
    if (e.scale <= 0) return;
    final z = (_startZoom + math.log(e.scale) / math.ln2)
        .clamp(_minZoom, _maxZoom)
        .toDouble();
    final d = e.localFocalPoint - _size.center(Offset.zero);
    setState(() {
      _zoom = z;
      _x = (_anchorX - d.dx / _worldPx(z)).clamp(0.0, 1.0).toDouble();
      _y = (_anchorY - d.dy / _worldPx(z)).clamp(0.0, 1.0).toDouble();
    });
  }

  /// Let go while moving, and it carries on a little.
  void _onEnd(ScaleEndDetails e) {
    final v = e.velocity.pixelsPerSecond;
    if (v.distance < 180) return;
    final w = _worldPx(_zoom);
    _glide(_x - v.dx * 0.22 / w, _y - v.dy * 0.22 / w, _zoom, ms: 900);
  }

  void _onWheel(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    final z = (_zoom - e.scrollDelta.dy / 300)
        .clamp(_minZoom, _maxZoom)
        .toDouble();
    final d = e.localPosition - _size.center(Offset.zero);
    final k = 1 / _worldPx(_zoom) - 1 / _worldPx(z);
    _move.stop();
    setState(() {
      _x = (_x + d.dx * k).clamp(0.0, 1.0).toDouble();
      _y = (_y + d.dy * k).clamp(0.0, 1.0).toDouble();
      _zoom = z;
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) {
          _size = c.biggest;
          // A coarse layer underneath, so a slow connection shows a
          // blurred map while the sharp one arrives, not a blank.
          final streets = Stack(
            clipBehavior: Clip.hardEdge,
            children: [..._tiles(-3), ..._tiles(0)],
          );
          final tiles = Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: _hasMapbox
                    ? streets
                    : ColorFiltered(colorFilter: _mapFilter, child: streets),
              ),
              _area(),
            ],
          );
          return ColoredBox(
            color: _mapBg,
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned.fill(
                  child: !widget.interactive
                      ? tiles
                      : Listener(
                          onPointerSignal: _onWheel,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onScaleStart: _onStart,
                            onScaleUpdate: _onUpdate,
                            onScaleEnd: _onEnd,
                            onDoubleTapDown: (e) =>
                                _doubleTapAt = e.localPosition,
                            onDoubleTap: () =>
                                zoomBy(1, about: _doubleTapAt),
                            child: tiles,
                          ),
                        ),
                ),
                ..._pins(),
              ],
            ),
          );
        },
      );

  List<Widget> _tiles(int coarser) {
    // Mapbox tiles are 512 across, OpenStreetMap's are 256.
    final tilePx = _hasMapbox ? 512.0 : 256.0;
    final offset = _hasMapbox ? 1 : 0;
    final z = math.max(0, (_zoom - offset).round() + coarser);
    final n = 1 << z;
    final px = tilePx * math.pow(2, _zoom - offset - z).toDouble();
    final left = _x * n * px - _size.width / 2;
    final top = _y * n * px - _size.height / 2;

    final x0 = math.max(0, (left / px).floor());
    final x1 = math.min(n - 1, ((left + _size.width) / px).floor());
    final y0 = math.max(0, (top / px).floor());
    final y1 = math.min(n - 1, ((top + _size.height) / px).floor());

    return [
      for (var x = x0; x <= x1; x++)
        for (var y = y0; y <= y1; y++)
          Positioned(
            key: ValueKey('${widget.satellite}/$z/$x/$y'),
            left: x * px - left,
            top: y * px - top,
            // A hair over, or the seams show as thin lines.
            width: px + 0.6,
            height: px + 0.6,
            child: Image(
              image: CachedNetworkImageProvider(_tileUrl(z, x, y),
                  headers: _tileHeaders),
              fit: BoxFit.fill,
              gaplessPlayback: true,
              excludeFromSemantics: true,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
    ];
  }

  String _tileUrl(int z, int x, int y) {
    if (!_hasMapbox) return 'https://tile.openstreetmap.org/$z/$x/$y.png';
    final style = widget.satellite ? 'satellite-streets-v12' : 'streets-v12';
    return 'https://api.mapbox.com/styles/v1/mapbox/$style/tiles/512/'
        '$z/$x/$y@2x?access_token=$_mapboxToken';
  }

  Offset _at(_Listing l) {
    final w = _worldPx(_zoom);
    return Offset((_mercX(l.lng) - _x) * w + _size.width / 2,
        (_mercY(l.lat) - _y) * w + _size.height / 2);
  }

  /// The area the place is somewhere inside of.
  Widget _area() {
    final p = _at(widget.home);
    final metresPerPx = 40075016.7 *
        math.cos(widget.home.lat * math.pi / 180) /
        _worldPx(_zoom);
    final r = _spotRadius / metresPerPx;
    return Positioned(
      left: p.dx - r,
      top: p.dy - r,
      width: r * 2,
      height: r * 2,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _brand.withOpacity(0.14),
          shape: BoxShape.circle,
          border: Border.all(color: _brand.withOpacity(0.55), width: 1.5),
        ),
      ),
    );
  }

  /// A price where there is room for one and a dot where there is not.
  /// Overlapping prices are unreadable, and Kampala listings cluster.
  List<Widget> _pins() {
    int rank(_Listing l) => l.id == widget.selectedId
        ? 0
        : l.id == widget.home.id
            ? 1
            : 2;
    final order = [...widget.places]
      ..sort((a, b) => rank(a).compareTo(rank(b)));

    final taken = <Rect>[];
    final out = <Widget>[];
    for (final l in order) {
      final p = _at(l);
      if (p.dx < -60 ||
          p.dy < -10 ||
          p.dx > _size.width + 60 ||
          p.dy > _size.height + 50) {
        continue;
      }
      final label = _shortUgx(l.priceUGX);
      final w = 24 + label.length * 9.0 * _ui;
      final box = Rect.fromLTWH(p.dx - w / 2, p.dy - 38, w, 38);
      final room = !taken.any((r) => r.overlaps(box));
      if (room) taken.add(box);

      final selected = l.id == widget.selectedId;
      final fill = selected
          ? _ink
          : l.id == widget.home.id
              ? _brandFill
              : _white;
      final ink = selected
          ? _white
          : fill == _white
              ? _ink
              : _snow;

      out.add(
        Positioned(
          key: ValueKey('pin-${l.id}'),
          left: room ? box.left : p.dx - 14,
          top: room ? box.top : p.dy - 14,
          width: room ? w : 28,
          height: room ? 38 : 28,
          child: Semantics(
            button: widget.onPlace != null,
            label: '${l.priceLabel}, ${l.area}',
            excludeSemantics: true,
            onTap: widget.onPlace == null ? null : () => widget.onPlace!(l),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onPlace == null
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      widget.onPlace!(l);
                    },
              child: room
                  ? CustomPaint(
                      painter: _PinPainter(fill),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Center(
                          child: Text(label,
                              maxLines: 1,
                              softWrap: false,
                              textScaler: TextScaler.noScaling,
                              style: _txt(13.5,
                                  weight: FontWeight.w800, color: ink)),
                        ),
                      ),
                    )
                  : Center(
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: _brandFill,
                          shape: BoxShape.circle,
                          border: Border.all(color: _white, width: 2.5),
                          boxShadow: _lift,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      );
    }
    // The selected one was placed first and has to be painted last.
    return out.reversed.toList();
  }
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

/// Who the map belongs to. A condition of using it, so it stays.
class _MapCredit extends StatelessWidget {
  const _MapCredit();

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _launch(Uri.parse(_hasMapbox
            ? 'https://www.mapbox.com/about/maps/'
            : 'https://www.openstreetmap.org/copyright')),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: _white.withOpacity(0.85),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            _hasMapbox
                ? '© Mapbox © OpenStreetMap'
                : '© OpenStreetMap contributors',
            style: _txt(10.5, color: _inkSoft),
          ),
        ),
      );
}

/// The whole screen as a map: this place, what else is near it, and a
/// card for each. Swiping the cards moves the map, tapping a price
/// moves the cards.
class _MapScreen extends StatefulWidget {
  const _MapScreen({required this.home, required this.nearby});

  final _Listing home;
  final List<_Listing> nearby;

  @override
  State<_MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<_MapScreen> {
  final GlobalKey<_TileMapState> _map = GlobalKey<_TileMapState>();
  final PageController _cards = PageController(viewportFraction: 0.9);

  /// This place first, then outwards.
  late final List<_Listing> _places = [
    widget.home,
    ...([...widget.nearby]..sort((a, b) => _kmBetween(widget.home, a)
        .compareTo(_kmBetween(widget.home, b)))),
  ];

  int _i = 0;
  bool _satellite = false;

  @override
  void dispose() {
    _cards.dispose();
    super.dispose();
  }

  void _onCard(int i) {
    setState(() => _i = i);
    _map.currentState?.flyTo(_places[i]);
  }

  void _onPin(_Listing l) {
    final i = _places.indexWhere((p) => p.id == l.id);
    if (i < 0 || i == _i) return;
    // Jump when it is far along the row. Sliding there would pass
    // through every card between and drag the map to each.
    if ((i - _i).abs() == 1) {
      _cards.animateToPage(i,
          duration: const Duration(milliseconds: 320), curve: _ease);
    } else {
      _cards.jumpToPage(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final foot = math.max(mq.padding.bottom, 14.0);
    final others = _places.length - 1;
    final here = _places[_i];

    return MediaQuery(
      data: mq.copyWith(
        textScaler:
            mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: (_satellite
                ? SystemUiOverlayStyle.light
                : _bars)
            .copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: _tile,
          body: Stack(
            children: [
              Positioned.fill(
                child: _TileMap(
                  key: _map,
                  home: widget.home,
                  places: _places,
                  selectedId: here.id,
                  satellite: _satellite,
                  focusDy: 70,
                  onPlace: _onPin,
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                top: mq.padding.top + 8,
                child: Row(
                  children: [
                    _RoundButton(Icons.arrow_back_rounded,
                        label: 'Close map',
                        onTap: () => Navigator.of(context).pop()),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Glass(
                        radius: const BorderRadius.all(Radius.circular(22)),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: SizedBox(
                          height: 44,
                          child: Center(
                            child: Text(
                              others == 0
                                  ? widget.home.place
                                  : '${widget.home.area} and $others more',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _title(15.5),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (_hasMapbox)
                      _RoundButton(
                        _satellite
                            ? Icons.map_outlined
                            : Icons.satellite_alt_outlined,
                        label: _satellite ? 'Street map' : 'Satellite',
                        onTap: () => setState(() => _satellite = !_satellite),
                      )
                    else
                      const SizedBox(width: 44),
                  ],
                ),
              ),
              Positioned(
                right: 14,
                top: mq.padding.top + 66,
                child: _controls(),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: foot,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _GlassPill(Icons.directions_outlined, 'Directions',
                              onTap: () =>
                                  _launch(Uri.parse(here.directionsUrl))),
                          _GlassPill(Icons.streetview_rounded, 'Street View',
                              onTap: () =>
                                  _launch(Uri.parse(here.streetViewUrl))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 118,
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(context).copyWith(
                            dragDevices: PointerDeviceKind.values.toSet()),
                        child: PageView.builder(
                          controller: _cards,
                          itemCount: _places.length,
                          onPageChanged: _onCard,
                          itemBuilder: (_, i) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: _card(_places[i], i == 0),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 18),
                      child: _MapCredit(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Zoom and recentre, one capsule of glass.
  Widget _controls() {
    Widget button(IconData icon, String label, VoidCallback onTap) =>
        Semantics(
          button: true,
          label: label,
          child: _Pressable(
            scale: 0.88,
            onTap: onTap,
            child: SizedBox(
              width: 44,
              height: 46,
              child: Icon(icon, size: 21, color: _ink),
            ),
          ),
        );
    final line = SizedBox(
      width: 24,
      height: 1,
      child: ColoredBox(color: _grab),
    );
    return _Glass(
      radius: const BorderRadius.all(Radius.circular(22)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(Icons.add_rounded, 'Zoom in',
              () => _map.currentState?.zoomBy(1)),
          line,
          button(Icons.remove_rounded, 'Zoom out',
              () => _map.currentState?.zoomBy(-1)),
          line,
          button(Icons.my_location_rounded, 'Back to the selected place',
              () => _map.currentState?.flyTo(_places[_i], zoom: 14)),
        ],
      ),
    );
  }

  Widget _card(_Listing l, bool isHome) => _Pressable(
        scale: 0.98,
        onTap: () {
          if (isHome) {
            Navigator.of(context).pop();
            return;
          }
          ZubiaListing.openId = l.id;
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ZubiaListing()),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: _lift,
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 112,
                child: l.photos.isEmpty
                    ? ColoredBox(color: _hairline)
                    : _photoOf(l.photos.first, cacheWidth: 400),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.priceLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _title(19, weight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      _factsLine(l, size: 13, maxLines: 1),
                      const SizedBox(height: 1),
                      Text(l.place,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _txt(13, color: _inkSoft)),
                      const SizedBox(height: 4),
                      Text(isHome ? 'The place you are viewing' : _away(l),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _txt(12.5,
                              weight: FontWeight.w700, color: _brand)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  /// "About", because both ends of it are approximate.
  String _away(_Listing l) {
    final km = _kmBetween(widget.home, l);
    if (km < 1) return 'Less than 1 km away';
    return 'About ${km < 10 ? km.toStringAsFixed(1) : km.round()} km away';
  }
}

// ═══════════════════════════════════════════════════════════════
//  THE WIDGET
// ═══════════════════════════════════════════════════════════════

/// One listing in full, with the enquiry form.
///
/// The enquiry button floats in a glass bar at the bottom rather than
/// sitting at the end of the scroll. A call to action you have to
/// reach is one most people never reach, and on this page getting
/// someone in touch with the landlord is the whole point.
///
/// Takes no parameters. It shows [ZubiaListing.openId], which whichever
/// page was tapped sets just before navigating here.
class ZubiaListing extends StatefulWidget {
  const ZubiaListing({super.key, this.width, this.height});

  /// Which listing to show, e.g. "zb-046".
  ///
  /// Set it, then navigate:
  ///
  ///     ZubiaListing.openId = listing.id;
  ///     Navigator.of(context).push(
  ///       MaterialPageRoute(builder: (_) => const ZubiaListing()),
  ///     );
  static String openId = '';

  /// Opens a page of the website, e.g. '/pricing', or any full address,
  /// e.g. 'tel:+256...', which is how Agents calls people.
  ///
  /// Here, not in the widget that calls it, because this is the file
  /// with url_launcher in its Dependencies box. Profile can then link
  /// out without another package to declare.
  static Future<bool> openWeb(String path) =>
      _launch(Uri.parse(_apiBase).resolve(path));

  /// FlutterFlow fills these in from the canvas when "Width and Height"
  /// is switched on. They are not something to wire up, but the
  /// constructor has to accept them or saving fails with:
  /// Parameter "width" not found.
  final double? width;
  final double? height;

  @override
  State<ZubiaListing> createState() => _ZubiaListingState();
}

class _ZubiaListingState extends State<ZubiaListing> {
  /// Read once, when the page opens. The static moves on as soon as a
  /// similar place is opened from here, and "Try again" on this page
  /// has to mean this place.
  final String _id = ZubiaListing.openId.trim();

  _Listing? _listing;
  List<_Listing> _similar = const [];

  /// Everything else of the same type with a spot on the map.
  List<_Listing> _nearby = const [];
  String? _error;
  bool _loading = true;

  /// True when this page was opened without a listing id. A different
  /// thing from an error, and it needs different words.
  bool _noListing = false;

  int _photo = 0;

  final ScrollController _scroll = ScrollController();

  /// Whether the photos have scrolled away beneath the top controls.
  ///
  /// The back, save and share buttons were white glass at every scroll
  /// position, which over the white page below the photos made them
  /// invisible. A notifier, so crossing the line repaints the bar and
  /// not the page.
  final ValueNotifier<bool> _past = ValueNotifier<bool>(false);
  double _photoHeight = 0;

  /// Where each tab goes, in the order they come down the page. A tab
  /// is only shown when its section is.
  final Map<String, GlobalKey> _sections = {
    for (final s in const [
      'Overview',
      'Costs',
      'Facts',
      'Title',
      'Map',
      'Contact',
    ])
      s: GlobalKey(),
  };
  final ValueNotifier<String> _section = ValueNotifier<String>('Overview');

  /// Whether the map panel is close enough to be worth loading.
  final ValueNotifier<bool> _mapNear = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _loadLook().then((changed) {
      if (changed && mounted) setState(() {});
    });
    _scroll.addListener(_onScroll);
    _SavedStore().load();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _past.dispose();
    _section.dispose();
    _mapNear.dispose();
    super.dispose();
  }

  /// How far down the screen a section starts, or null if it is absent.
  double? _topOf(String section) {
    final box = _sections[section]?.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero).dy;
  }

  /// The bottom edge of the glass bar when its tabs are showing.
  double get _barFoot => MediaQuery.of(context).padding.top + 102;

  void _onScroll() {
    if (!mounted || !_scroll.hasClients) return;
    _past.value = _scroll.offset > _photoHeight - 120;

    var now = 'Overview';
    for (final s in _sections.keys) {
      final top = _topOf(s);
      if (top != null && top < _barFoot + 60) now = s;
    }
    _section.value = now;
    _checkMap();
  }

  void _checkMap() {
    if (!mounted || _mapNear.value) return;
    final top = _topOf('Map');
    if (top != null && top < MediaQuery.of(context).size.height * 1.4) {
      _mapNear.value = true;
    }
  }

  void _goTo(String section) {
    final top = _topOf(section);
    if (top == null) return;
    HapticFeedback.selectionClick();
    final to = section == 'Overview'
        ? 0.0
        : _scroll.offset + top - _barFoot - 14;
    _scroll.animateTo(
      to.clamp(0.0, _scroll.position.maxScrollExtent).toDouble(),
      duration: const Duration(milliseconds: 460),
      curve: _ease,
    );
  }

  Future<void> _load() async {
    /*
      No id, no request.

      Opened on its own - previewing it in FlutterFlow's Test Mode - the
      id is empty and the URL became "/api/v1/listings/". Next answers
      that with a 308 redirect that carries no CORS headers, so in a
      browser it died as "Can't reach Zubia. Check your connection."
      with nothing wrong with the connection.
    */
    if (_id.isEmpty) {
      setState(() {
        _noListing = true;
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _apiGet('/api/v1/listings/$_id');

      // moveIn, typicalRent and safety are siblings of 'listing' in the
      // response, not inside it. Reading only data['listing'] dropped
      // all three without a word.
      final listing = (data['listing'] as Map<String, dynamic>?) ?? const {};
      if (!mounted) return;
      setState(() {
        _listing = _Listing(<String, dynamic>{...data, ...listing});
        _loading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkMap());
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
      return;
    }

    // Nothing waits on this. The row appears when it arrives, and a
    // failure simply means no row.
    final l = _listing!;
    try {
      final data = await _apiGet('/api/v1/listings?type=${l.type}&limit=60');
      final all = ((data['listings'] as List?) ?? const [])
          .map((j) => _Listing(j as Map<String, dynamic>))
          .where((x) => x.id != l.id)
          .toList();
      // Same district first, then the nearest in price.
      int far(_Listing x) => x.district == l.district ? 0 : 1;
      all.sort((a, b) {
        final d = far(a).compareTo(far(b));
        return d != 0
            ? d
            : (a.priceUGX - l.priceUGX)
                .abs()
                .compareTo((b.priceUGX - l.priceUGX).abs());
      });
      if (!mounted) return;
      setState(() {
        _similar = all.take(5).toList();
        _nearby = all.where((x) => x.hasSpot).toList();
      });
    } on _ApiError {
      // Fine.
    }
  }

  double get _padH =>
      (MediaQuery.sizeOf(context).width * 0.045).clamp(16.0, 24.0);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    _ui = (mq.size.width / 390).clamp(0.86, 1.08);
    _dark = _isDark(mq);
    _photoHeight = mq.size.height * 0.46;

    final ready = !_loading && !_noListing && _error == null;

    return MediaQuery(
      data: mq.copyWith(
        textScaler:
            mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2),
      ),
      child: ValueListenableBuilder<bool>(
        valueListenable: _past,
        // The clock and battery are light over the photos and dark over
        // everything else, the loading and error pages included.
        builder: (_, past, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: (ready && !past
                  ? SystemUiOverlayStyle.light
                  : _bars)
              .copyWith(statusBarColor: Colors.transparent),
          child: child!,
        ),
        child: Container(
          width: widget.width ?? mq.size.width,
          height: widget.height ?? mq.size.height,
          color: _tile,
          child: Scaffold(
            // The page is a tint and the panels on it are white. On a
            // white page a white panel is only its own hairline, which
            // disappears on a cheap screen in daylight.
            backgroundColor: _tile,
            body: _loading
                ? _loadingState(mq)
                : _noListing
                    ? _noListingState(mq)
                    : _error != null
                        ? _errorState(mq)
                        : _content(mq),
          ),
        ),
      ),
    );
  }

  Widget _loadingState(MediaQueryData mq) {
    final w = mq.size.width;
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        _Skeleton(w, _photoHeight, radius: 0),
        Padding(
          padding: EdgeInsets.fromLTRB(_padH, 20, _padH, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Skeleton(200, 30, radius: 8),
              SizedBox(height: 12),
              _Skeleton(150, 14, radius: 6),
              SizedBox(height: 24),
              _Skeleton(320, 96, radius: 20),
            ],
          ),
        ),
      ],
    );
  }

  /*
    Opened with no listing chosen.

    Not an error state: nothing has failed and there is nothing to
    retry, so there is no "Try again" button to press forever. It names
    the situation and offers the one thing that resolves it.
  */
  Widget _noListingState(MediaQueryData mq) => SafeArea(
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                          color: _brandPale, shape: BoxShape.circle),
                      child: Icon(Icons.home_outlined,
                          size: 32, color: _brand),
                    ),
                    const SizedBox(height: 16),
                    Text('No listing chosen', style: _title(19)),
                    const SizedBox(height: 8),
                    Text(
                      'This page shows one place. Open one from Search and '
                      'it will load here.',
                      textAlign: TextAlign.center,
                      style: _txt(13.5, color: _mid, height: 1.5),
                    ),
                    const SizedBox(height: 20),
                    _Pressable(
                      scale: 0.98,
                      onTap: () => ZubiaSearch.openTab(context, 0),
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _brandFill,
                          borderRadius: BorderRadius.circular(23),
                        ),
                        child: Text('Go to Search',
                            style: _txt(15,
                                weight: FontWeight.w700, color: _snow)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: _padH,
              top: 8,
              child: _RoundButton(Icons.arrow_back_rounded,
                  label: 'Back',
                  disc: _Disc.plain,
                  onTap: () => Navigator.of(context).maybePop()),
            ),
          ],
        ),
      );

  Widget _errorState(MediaQueryData mq) => SafeArea(
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                          color: _clayPale, shape: BoxShape.circle),
                      child: Icon(Icons.cloud_off_rounded,
                          size: 32, color: _clay),
                    ),
                    const SizedBox(height: 16),
                    Text("Couldn't load this place", style: _title(19)),
                    const SizedBox(height: 8),
                    Text(_error!,
                        textAlign: TextAlign.center,
                        style: _txt(13.5, color: _mid, height: 1.5)),
                    const SizedBox(height: 20),
                    _Pressable(
                      scale: 0.98,
                      onTap: _load,
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _brandFill,
                          borderRadius: BorderRadius.circular(23),
                        ),
                        child: Text('Try again',
                            style: _txt(15,
                                weight: FontWeight.w700, color: _snow)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: _padH,
              top: 8,
              child: _RoundButton(Icons.arrow_back_rounded,
                  label: 'Back',
                  disc: _Disc.plain,
                  onTap: () => Navigator.of(context).maybePop()),
            ),
          ],
        ),
      );

  /*
    Photos to the top edge, a white sheet lifted over them, then one
    white panel per subject. Two pieces of glass float over all of it:
    the bar with the section tabs, and the bar with the buttons.
  */
  Widget _content(MediaQueryData mq) {
    final l = _listing!;
    const gap = SizedBox(height: 14);
    final costs = l.isRent &&
        (l.moveInTotal != null || (l.rentLow != null && l.rentHigh != null));

    return Stack(
      children: [
        CustomScrollView(
          controller: _scroll,
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            // One sliver for the photos and the sheet over them. As two,
            // the photos painted last and covered the sheet's rounded
            // top and its grabber.
            SliverToBoxAdapter(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Pull down and the photo grows to fill the space;
                  // scroll up and it falls behind the sheet.
                  AnimatedBuilder(
                    animation: _scroll,
                    builder: (_, child) {
                      final o = _scroll.hasClients ? _scroll.offset : 0.0;
                      return Positioned(
                        left: 0,
                        right: 0,
                        top: o < 0 ? o : math.min(o * 0.3, 120.0),
                        height: _photoHeight + (o < 0 ? -o : 0.0),
                        child: child!,
                      );
                    },
                    child: _gallery(),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: _photoHeight - 26),
                    child: _headline(l),
                  ),
                ],
              ),
            ),
            // A plain column, not a lazy list: the tabs have to be able
            // to find a section that is still off the screen.
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(_padH, 14, _padH, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (costs)
                      Column(
                        key: _sections['Costs'],
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (l.moveInTotal != null) ...[_moveInPanel(l), gap],
                          if (l.rentLow != null && l.rentHigh != null) ...[
                            _fairRent(l),
                            gap,
                          ],
                        ],
                      ),
                    if (_factsFor(l).isNotEmpty) ...[
                      KeyedSubtree(
                          key: _sections['Facts'], child: _keyFacts(l)),
                      gap,
                    ],
                    if (!l.isRent) ...[
                      KeyedSubtree(
                          key: _sections['Title'], child: _titlePanel(l)),
                      gap,
                    ],
                    if (l.description.trim().isNotEmpty) ...[
                      _panel(
                        title: "What's special",
                        child: Text(l.description,
                            style: _txt(15, color: _inkSoft, height: 1.6)),
                      ),
                      gap,
                    ],
                    if (l.hasSpot) ...[
                      KeyedSubtree(key: _sections['Map'], child: _location(l)),
                      gap,
                    ],
                    KeyedSubtree(key: _sections['Contact'], child: _seller(l)),
                    if (l.safety.isNotEmpty) ...[gap, _safety(l)],
                  ],
                ),
              ),
            ),
            if (_similar.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(_padH, 32, _padH, 14),
                  child: Text('Similar places',
                      style: _title(23, weight: FontWeight.w900)),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: _padH),
                sliver: SliverList.builder(
                  itemCount: _similar.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: _ListingCard(
                      listing: _similar[i],
                      onTap: () {
                        ZubiaListing.openId = _similar[i].id;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const ZubiaListing()),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
            SliverToBoxAdapter(
                child: SizedBox(height: mq.padding.bottom + 112)),
          ],
        ),
        Positioned(left: 0, right: 0, top: 0, child: _topBar(l, mq)),
        Positioned(
          left: 12,
          right: 12,
          bottom: math.max(mq.padding.bottom, 12.0),
          child: _actionBar(l),
        ),
      ],
    );
  }

  Widget _headline(_Listing l) => Container(
        key: _sections['Overview'],
        width: double.infinity,
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: EdgeInsets.fromLTRB(_padH, 10, _padH, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: _grab,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // The rent, and beside it the figure that decides whether
            // the rent matters.
            Wrap(
              spacing: 9,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l.priceLabel, style: _title(34, weight: FontWeight.w900)),
                if (l.isRent && l.moveInTotal != null)
                  Text(
                    '${l.moveInAssumed ? 'Usually ' : ''}'
                    '${_shortUgx(l.moveInTotal!)} to move in',
                    style: _txt(14, weight: FontWeight.w700, color: _ink),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _factsLine(l, size: 16.5),
            const SizedBox(height: 4),
            Text(l.address, style: _txt(16, color: _inkSoft, height: 1.4)),
          ],
        ),
      );

  /// Nothing but three buttons over the photos. Below them it turns to
  /// glass, with the price in it and a tab for each section.
  Widget _topBar(_Listing l, MediaQueryData mq) => ValueListenableBuilder<bool>(
        valueListenable: _past,
        builder: (_, past, __) {
          final disc = past ? _Disc.plain : _Disc.dark;
          final bar = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding:
                    EdgeInsets.fromLTRB(_padH, mq.padding.top + 8, _padH, 8),
                child: Row(
                  children: [
                    _RoundButton(Icons.arrow_back_rounded,
                        label: 'Back',
                        disc: disc,
                        onTap: () => Navigator.of(context).maybePop()),
                    Expanded(
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: past ? 1 : 0,
                        child: Text(l.priceLabel,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _title(18.5, weight: FontWeight.w900)),
                      ),
                    ),
                    ListenableBuilder(
                      listenable: _SavedStore(),
                      builder: (_, __) {
                        final saved = _SavedStore().isSaved(l.id);
                        return _RoundButton(
                          saved
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          label: saved ? 'Remove from saved' : 'Save',
                          disc: disc,
                          colour: saved ? (past ? _clay : _mint) : null,
                          onTap: () => _SavedStore().toggle(l.id),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    _RoundButton(
                      Icons.ios_share_rounded,
                      label: 'Share',
                      disc: disc,
                      onTap: () => SharePlus.instance.share(
                        ShareParams(
                          uri: Uri.parse(_apiBase).resolve('/listing/${l.id}'),
                          subject: l.titleText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: _ease,
                alignment: Alignment.topCenter,
                child: past ? _tabs() : const SizedBox(width: double.infinity),
              ),
            ],
          );
          return TweenAnimationBuilder<double>(
            tween: Tween<double>(end: past ? 1 : 0),
            duration: const Duration(milliseconds: 200),
            // The glass thickens rather than fades. A blur inside an
            // opacity does not blur.
            builder: (_, t, child) => Stack(
              children: [
                if (t > 0)
                  Positioned.fill(
                    child: _Glass(
                      radius: const BorderRadius.vertical(
                          bottom: Radius.circular(24)),
                      tint: _white.withOpacity(0.78 * t),
                      blur: 22 * t,
                      lift: t > 0.6,
                      child: const SizedBox.expand(),
                    ),
                  ),
                child!,
              ],
            ),
            child: bar,
          );
        },
      );

  Widget _tabs() => ValueListenableBuilder<String>(
        valueListenable: _section,
        builder: (_, now, __) => SizedBox(
          height: 42,
          width: double.infinity,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: _padH - 10),
            child: Row(
              children: [
                for (final entry in _sections.entries)
                  if (entry.value.currentContext != null)
                    Semantics(
                      button: true,
                      selected: entry.key == now,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _goTo(entry.key),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 11),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(entry.key,
                                  style: _txt(14.5,
                                      weight: FontWeight.w700,
                                      color: entry.key == now
                                          ? _brand
                                          : _mid)),
                              const SizedBox(height: 8),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                curve: _ease,
                                width: entry.key == now ? 26 : 0,
                                height: 3,
                                decoration: BoxDecoration(
                                  color: _brandFill,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
      );

  /// Is this rent fair? The usual range is the server's; this draws
  /// where the asking price falls against it.
  Widget _fairRent(_Listing l) {
    final low = l.rentLow!, high = l.rentHigh!;
    final (String head, String? line, Color tint) = switch (l.rentVerdict) {
      'low' => ('Below the usual rent', 'Ask why before you pay.', _brand),
      'high' => ('Above the usual rent', 'There is room to negotiate.', _clay),
      _ => ('A fair rent', null, _brand),
    };

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(head, style: _title(20, weight: FontWeight.w800)),
          if (line != null) ...[
            const SizedBox(height: 4),
            Text(line, style: _txt(14.5, color: _mid)),
          ],
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (_, c) {
              // The middle 60% of the track is the usual range, so a
              // price outside it has somewhere to be drawn.
              final w = c.maxWidth;
              final span = (high - low) <= 0 ? 1 : (high - low);
              final at =
                  (0.2 + 0.6 * (l.priceUGX - low) / span).clamp(0.03, 0.97);
              return SizedBox(
                height: 22,
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 7,
                      height: 8,
                      child: _track(_hairline),
                    ),
                    Positioned(
                      left: w * 0.2,
                      width: w * 0.6,
                      top: 7,
                      height: 8,
                      child: _track(_mint),
                    ),
                    Positioned(
                      left: w * at - 11,
                      top: 0,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: tint,
                          shape: BoxShape.circle,
                          border: Border.all(color: _white, width: 3),
                          boxShadow: _lift,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              'Usually UGX ${_shortUgx(low)} to ${_shortUgx(high)} a month',
              textAlign: TextAlign.center,
              style: _txt(13.5, weight: FontWeight.w600, color: _inkSoft),
            ),
          ),
        ],
      ),
      more: l.unitLabel == null
          ? null
          : 'What “${l.unitLabel!.toLowerCase()}” means',
      notes: [
        if (l.unitNote != null) (null, l.unitNote!),
        if (l.bathroomNote != null) (null, l.bathroomNote!),
      ],
    );
  }

  Widget _track(Color c) => DecoratedBox(
        decoration:
            BoxDecoration(color: c, borderRadius: BorderRadius.circular(4)),
      );

  /// Whether the title has been searched, and what the tenure means.
  Widget _titlePanel(_Listing l) {
    final ok = l.titleChecked;
    return _card(
      Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: ok ? _brandFill : _clayPale,
              shape: BoxShape.circle,
            ),
            child: Icon(
                ok ? Icons.verified_outlined : Icons.warning_amber_rounded,
                size: 24,
                color: ok ? _snow : _clay),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (l.tenure.isNotEmpty) ...[
                  Text('${l.tenureLabel} tenure',
                      style: _txt(13.5, weight: FontWeight.w600, color: _mid)),
                  const SizedBox(height: 2),
                ],
                Text(ok ? 'Title checked' : 'Title not checked yet',
                    style: _title(19, weight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                    ok
                        ? 'Do your own search too before you pay.'
                        : 'Search it at the registry before you pay.',
                    style: _txt(14, color: _mid, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
      more: 'What “${l.tenureLabel.toLowerCase()}” means',
      notes: [
        if (l.tenureNote != null) ...[
          (null, l.tenureNote!),
          (
            null,
            ok
                ? 'Zubia searched this title at the land registry. Use a '
                    'lawyer before you pay.'
                : 'Ask the seller for the title number. You need it to search.',
          ),
        ],
      ],
    );
  }

  /// A live map, held still inside the page so that scrolling past it
  /// scrolls the page. Tap it and it opens to the full screen.
  Widget _location(_Listing l) => Container(
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: _lift,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 236,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Semantics(
                      button: true,
                      label: 'Open the map of ${l.place}',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _openMap,
                        child: IgnorePointer(
                          // Not fetched until it is nearly on screen.
                          // Somebody paying for data by the megabyte
                          // should not buy a map they never scroll to.
                          child: ValueListenableBuilder<bool>(
                            valueListenable: _mapNear,
                            builder: (_, near, __) => near
                                ? _TileMap(
                                    home: l,
                                    places: [l, ..._nearby],
                                    selectedId: l.id,
                                    zoom: 13.6,
                                    interactive: false,
                                  )
                                : ColoredBox(color: _hairline),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: _GlassPill(Icons.open_in_full_rounded, 'Open map',
                        onTap: _openMap),
                  ),
                  Positioned(left: 8, bottom: 8, child: _MapCredit()),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.place, style: _title(20, weight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('Approximate: somewhere in the circle.',
                      style: _txt(13.5, color: _mid, height: 1.4)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _mapLink(Icons.directions_outlined, 'Directions',
                            l.directionsUrl),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _mapLink(Icons.streetview_rounded, 'Street View',
                            l.streetViewUrl),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _mapLink(IconData icon, String label, String url) => _Pressable(
        scale: 0.97,
        onTap: () => _launch(Uri.parse(url)),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: _grab, width: 1.2),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                Icon(icon, size: 18, color: _ink),
                const SizedBox(width: 7),
                Text(label,
                    style: _txt(14.5, weight: FontWeight.w700, color: _ink)),
              ],
            ),
          ),
        ),
      );

  void _openMap() => Navigator.of(context).push(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => _MapScreen(home: _listing!, nearby: _nearby),
        ),
      );

  Widget _seller(_Listing l) {
    final name = l.sellerName ?? l.sellerRole;
    // An owner selling their own house is not in the directory.
    final agent = l.sellerType != 'owner' &&
        (l.sellerName ?? '').trim().isNotEmpty;

    final panel = _box(
      Row(
        children: [
          Container(
            width: 50,
            height: 50,
            alignment: Alignment.center,
            decoration:
                BoxDecoration(color: _brandFill, shape: BoxShape.circle),
            child: Text(name.isEmpty ? 'Z' : name[0].toUpperCase(),
                style: _title(20, color: _snow)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    l.sellerName == null
                        ? 'Listed by'
                        : 'Listed by ${l.sellerRole.toLowerCase()}',
                    style: _txt(13, color: _mid)),
                const SizedBox(height: 2),
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _title(17)),
                if (agent) ...[
                  const SizedBox(height: 3),
                  Text('See all their listings',
                      style: _txt(13.5,
                          weight: FontWeight.w600, color: _brand)),
                ],
              ],
            ),
          ),
          if (agent) Icon(Icons.chevron_right_rounded, color: _light),
        ],
      ),
    );

    if (!agent) return panel;
    return _Pressable(
      scale: 0.99,
      onTap: () => ZubiaAgents.openAgent(context, l.sellerName!.trim()),
      child: panel,
    );
  }

  Widget _safety(_Listing l) => _panel(
        title: 'Before you pay anything',
        child: Column(
          children: [
            for (var i = 0; i < l.safety.length; i++)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(Icons.check_circle_rounded,
                          size: 19, color: _brand),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(l.safety[i],
                          style: _txt(14.5, color: _inkSoft, height: 1.5)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );

  /// A white panel. One subject each.
  Widget _box(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: _lift,
        ),
        child: child,
      );

  Widget _panel({required String title, required Widget child}) => _box(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: _title(20, weight: FontWeight.w800)),
            const SizedBox(height: 12),
            child,
          ],
        ),
      );

  // --- Gallery -----------------------------------------------------------

  Widget _gallery() {
    final l = _listing!;
    final photos = l.photos;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (photos.isEmpty)
          ColoredBox(
            color: _hairline,
            child: Icon(Icons.image_not_supported_outlined,
                color: _light, size: 34),
          )
        else
          ScrollConfiguration(
            behavior: ScrollConfiguration.of(context)
                .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
            child: PageView.builder(
              itemCount: photos.length,
              onPageChanged: (i) => setState(() => _photo = i),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => _openPhotos(i),
                child: _photoOf(photos[i]),
              ),
            ),
          ),

        // Keeps the clock and battery legible on a pale sky.
        IgnorePointer(
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              height: 110,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x66101F18), Color(0x00101F18)],
                ),
              ),
            ),
          ),
        ),

        // How long it has been up, then the map and the photos.
        Positioned(
          left: _padH,
          right: _padH,
          bottom: 40,
          child: Row(
            children: [
              Expanded(
                child: l.listedAgo == null
                    ? const SizedBox.shrink()
                    : Align(
                        alignment: Alignment.centerLeft,
                        child: _agePill(l.listedAgo!),
                      ),
              ),
              if (l.hasSpot)
                _GlassPill(Icons.map_outlined, 'Map',
                    dark: true, onTap: _openMap),
              if (photos.isNotEmpty) ...[
                const SizedBox(width: 8),
                _GlassPill(Icons.photo_library_outlined,
                    '${_photo + 1} / ${photos.length}',
                    dark: true, onTap: () => _openPhotos(_photo)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  void _openPhotos(int at) => Navigator.of(context).push(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) =>
              _PhotoViewer(photos: _listing!.photos, start: at),
          transitionsBuilder: (_, a, __, child) =>
              FadeTransition(opacity: a, child: child),
          transitionDuration: const Duration(milliseconds: 200),
        ),
      );

  // --- Move-in -----------------------------------------------------------

  /// The lump sum, and where it goes. The number that decides whether a
  /// viewing is worth the trip across town.
  Widget _moveInPanel(_Listing l) {
    final shades = [_brand, _mint, _clay];
    int amount(Map<String, dynamic> r) =>
        (r['amountUGX'] as num?)?.toInt() ?? 0;
    final lines = l.moveInLines;
    final paid = [
      for (var i = 0; i < lines.length; i++)
        if (amount(lines[i]) > 0) (amount(lines[i]), shades[i % 3]),
    ];

    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.moveInAssumed ? 'Usual cash to move in' : 'Cash to move in',
              style: _txt(14, weight: FontWeight.w600, color: _mid)),
          const SizedBox(height: 4),
          Text(_fullUgx(l.moveInTotal!),
              style: _title(30, weight: FontWeight.w900, color: _brand)),
          if (paid.isNotEmpty) ...[
            const SizedBox(height: 16),
            // To scale.
            SizedBox(
              height: 10,
              child: Row(
                children: [
                  for (var i = 0; i < paid.length; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      // Thousands: flex is a small whole number.
                      flex: (paid[i].$1 / 1000).ceil(),
                      child: SizedBox.expand(child: _track(paid[i].$2)),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          for (var i = 0; i < lines.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 11),
              child: _moveInLine(
                  lines[i], amount(lines[i]) > 0 ? shades[i % 3] : _hairline),
            ),

          // On the panel, not in the fold: somebody will cross Kampala
          // on this figure.
          if (l.moveInAssumed)
            _warning("These are the usual terms, not this landlord's. Ask "
                'before you travel.'),
          for (final w in l.moveInWarnings) _warning(w),
        ],
      ),
      more: 'About these costs',
      notes: [
        for (final r in lines)
          if ((r['note'] as String?)?.isNotEmpty == true)
            ('${r['label']}', r['note'] as String),
      ],
    );
  }

  Widget _warning(String text) => Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _clayPale,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(top: 1),
              child:
                  Icon(Icons.warning_amber_rounded, size: 17, color: _clay),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(text, style: _txt(13.5, color: _ink, height: 1.4)),
            ),
          ],
        ),
      );

  Widget _moveInLine(Map<String, dynamic> line, Color dot) {
    final months = (line['months'] as num?)?.toInt() ?? 0;
    final amount = (line['amountUGX'] as num?)?.toInt() ?? 0;

    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text.rich(
            TextSpan(children: [
              TextSpan(
                  text: '${line['label'] ?? ''}',
                  style: _txt(15, color: _ink)),
              if (months > 1)
                TextSpan(
                    text: ', $months months', style: _txt(15, color: _mid)),
            ]),
          ),
        ),
        const SizedBox(width: 10),
        Text(amount > 0 ? _fullUgx(amount) : 'Nothing',
            style: _txt(15, weight: FontWeight.w700, color: _ink)),
      ],
    );
  }

  /*
    What the headline has not already said: the room type, the beds and
    the size are up there, the tenure is with the title, and each fact
    is worth saying once.

    Only facts the server actually sent. A missing field is left out
    rather than printed as "No" - "no kitchen" and "nobody said" are
    different things.
  */
  List<(IconData, String, String)> _factsFor(_Listing l) => [
        if (l.isRent) ...[
          if (l.bathroomLabel != null && l.selfContained != true)
            (Icons.shower_outlined, l.bathroomLabel!, 'Bathroom'),
          if (l.ownKitchen != null)
            (
              Icons.countertops_outlined,
              l.ownKitchen! ? 'Own kitchen' : 'None',
              'Kitchen',
            ),
          if (l.waterLabel != null)
            (Icons.water_drop_outlined, l.waterLabel!, 'Water'),
          if (l.powerLabel != null)
            (Icons.bolt_outlined, l.powerLabel!, 'Electricity'),
        ] else ...[
          // How land is compared. Not on a house, where most of the
          // price is the building.
          if (l.type == 'land' && l.sizeDecimals > 0)
            (
              Icons.calculate_outlined,
              'UGX ${_shortUgx((l.priceUGX / l.sizeDecimals).round())}',
              'Per decimal',
            ),
        ],
        if (l.fenced != null)
          (Icons.fence_outlined, l.fenced! ? 'Fenced' : 'Open', 'Compound'),
      ];

  Widget _keyFacts(_Listing l) => _panel(
        title: 'Facts & features',
        child: LayoutBuilder(
          builder: (_, c) {
            // The gutter comes out before the split, or the right column
            // overflows by exactly the gutter on a narrow phone.
            const gutter = 10.0;
            final w = (c.maxWidth - gutter) / 2;
            return Wrap(
              spacing: gutter,
              runSpacing: 18,
              children: [
                for (final (icon, value, label) in _factsFor(l))
                  SizedBox(
                    width: w,
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                              color: _brandPale, shape: BoxShape.circle),
                          child: Icon(icon, size: 20, color: _brand),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(value,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      _title(15, weight: FontWeight.w800)),
                              const SizedBox(height: 2),
                              Text(label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _txt(13, color: _mid)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      );

  /// A panel with its longer explanation folded away at the foot. No
  /// notes, no fold.
  Widget _card(Widget child,
          {String? more, List<(String?, String)> notes = const []}) =>
      Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: _lift,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(padding: const EdgeInsets.all(18), child: child),
            if (more != null && notes.isNotEmpty)
              _More(label: more, notes: notes),
          ],
        ),
      );

  /*
    What to do about a place, always on screen: a capsule of glass
    floating clear of the edges.

    WhatsApp and Call only appear when the listing carries a number: a
    button that opens an empty dialler teaches somebody the app does
    not work.
  */
  Widget _actionBar(_Listing l) {
    final phone = l.sellerPhone?.trim() ?? '';

    return _Glass(
      radius: const BorderRadius.all(Radius.circular(35)),
      blur: 26,
      padding: const EdgeInsets.all(9),
      child: Row(
        children: [
          if (phone.isNotEmpty) ...[
            Semantics(
              button: true,
              label: 'Call',
              child: _Pressable(
                scale: 0.94,
                onTap: () => _call(phone),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                      color: _white, shape: BoxShape.circle),
                  child:
                      Icon(Icons.call_rounded, size: 22, color: _brand),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: _barButton(
                label: 'WhatsApp',
                filled: false,
                onTap: () => _whatsApp(
                    phone, 'Hello, is "${l.titleText}" still available?'),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            flex: 3,
            child: _barButton(
              label: l.isRent ? 'Request a viewing' : 'Ask about it',
              filled: true,
              onTap: () => _openEnquiry(l),
            ),
          ),
        ],
      ),
    );
  }

  Widget _barButton({
    required String label,
    required bool filled,
    required VoidCallback onTap,
  }) =>
      Semantics(
        button: true,
        child: _Pressable(
          scale: 0.97,
          onTap: onTap,
          child: Container(
            height: 52,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: filled ? _brandFill : _white,
              borderRadius: BorderRadius.circular(26),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  maxLines: 1,
                  style: _txt(15.5,
                      weight: FontWeight.w700,
                      color: filled ? _snow : _brand)),
            ),
          ),
        ),
      );

  /// tel: fills in the dialler; the person places the call.
  Future<void> _call(String raw) async {
    final n = _international(raw);
    if (await _launch(Uri.parse('tel:+$n'))) return;
    // A tablet, or an emulator. Hand the number over rather than fail
    // in silence.
    await _copyNumber(n);
  }

  Future<void> _whatsApp(String raw, String text) async {
    final n = _international(raw);
    if (await _launch(Uri.https('wa.me', '/$n', {'text': text}))) return;
    await _copyNumber(n);
  }

  Future<void> _copyNumber(String n) async {
    await Clipboard.setData(ClipboardData(text: '+$n'));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _toast,
        content: Text("Couldn't open that here. Number copied: +$n",
            style: _txt(14, color: _snow)),
      ),
    );
  }

  Future<void> _openEnquiry(_Listing l) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _EnquirySheet(
          listing: l,
          onWhatsApp: (text) => _whatsApp(l.sellerPhone!.trim(), text),
        ),
      );
}

/// "What mailo means", closed until somebody asks. First-time renters
/// and buyers need these words; everybody else had to read past them.
class _More extends StatefulWidget {
  const _More({required this.label, required this.notes});

  final String label;

  /// An optional heading, and the text.
  final List<(String?, String)> notes;

  @override
  State<_More> createState() => _MoreState();
}

class _MoreState extends State<_More> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(height: 1, thickness: 1, color: _hairline),
          Semantics(
            button: true,
            expanded: _open,
            child: _Pressable(
              scale: 0.99,
              onTap: () => setState(() => _open = !_open),
              child: Container(
                constraints: const BoxConstraints(minHeight: 50),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(widget.label,
                          style: _txt(14.5,
                              weight: FontWeight.w700, color: _brand)),
                    ),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(Icons.keyboard_arrow_down_rounded,
                          size: 22, color: _brand),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: _ease,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < widget.notes.length; i++)
                          Padding(
                            padding: EdgeInsets.only(top: i == 0 ? 0 : 9),
                            child: Text.rich(
                              TextSpan(children: [
                                if (widget.notes[i].$1 != null)
                                  TextSpan(
                                      text: '${widget.notes[i].$1}. ',
                                      style: _txt(14,
                                          weight: FontWeight.w700,
                                          color: _ink,
                                          height: 1.5)),
                                TextSpan(
                                    text: widget.notes[i].$2,
                                    style: _txt(14, height: 1.5)),
                              ]),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      );
}

/// 256772000046, whichever way it was written. Without the country code
/// a call fails for anybody roaming, and wa.me does not work at all.
String _international(String raw) {
  final d = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('0')) return '256${d.substring(1)}';
  return d.length == 9 ? '256$d' : d;
}

Future<bool> _launch(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// Every photo, full screen: swipe between them, pinch to look closer.
class _PhotoViewer extends StatefulWidget {
  const _PhotoViewer({required this.photos, required this.start});

  final List<String> photos;
  final int start;

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final PageController _pages = PageController(initialPage: widget.start);
  final TransformationController _zoom = TransformationController();
  late int _at = widget.start;
  bool _zoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    _zoom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final photos = widget.photos;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B120E),
        body: Stack(
          children: [
            ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
              child: PageView.builder(
                controller: _pages,
                // Zoomed in, a drag moves around the photo instead of
                // throwing you onto the next one.
                physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                itemCount: photos.length,
                onPageChanged: (i) => setState(() {
                  _at = i;
                  _zoom.value = Matrix4.identity();
                  _zoomed = false;
                }),
                itemBuilder: (_, i) => InteractiveViewer(
                  transformationController: i == _at ? _zoom : null,
                  minScale: 1,
                  maxScale: 4,
                  panEnabled: _zoomed,
                  onInteractionEnd: (_) {
                    final z = _zoom.value.getMaxScaleOnAxis() > 1.02;
                    if (z != _zoomed) setState(() => _zoomed = z);
                  },
                  child: CachedNetworkImage(
                    imageUrl: photos[i],
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                    errorWidget: (_, __, ___) => Icon(
                        Icons.image_not_supported_outlined,
                        color: _light,
                        size: 34),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              top: mq.padding.top + 10,
              child: Row(
                children: [
                  _RoundButton(Icons.close_rounded,
                      label: 'Close photos',
                      disc: _Disc.dark,
                      onTap: () => Navigator.of(context).pop()),
                  Expanded(
                    child: Text('${_at + 1} of ${photos.length}',
                        textAlign: TextAlign.center,
                        style: _txt(15,
                            weight: FontWeight.w700, color: _snow)),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            if (photos.length > 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: mq.padding.bottom + 18,
                child: SizedBox(
                  height: 58,
                  child: Center(
                    child: ListView.separated(
                      shrinkWrap: true,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: photos.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => GestureDetector(
                        onTap: () => _pages.animateToPage(i,
                            duration: const Duration(milliseconds: 260),
                            curve: _ease),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 74,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: i == _at ? _snow : _snow.withOpacity(0),
                                width: 2),
                          ),
                          padding: const EdgeInsets.all(2),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Opacity(
                              opacity: i == _at ? 1 : 0.55,
                              child: CachedNetworkImage(
                                imageUrl: photos[i],
                                fit: BoxFit.cover,
                                height: double.infinity,
                                memCacheWidth: 240,
                              ),
                            ),
                          ),
                        ),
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
}

/// The enquiry form.
///
/// Lands in the admin dashboard's inbox: the same inbox the website's
/// contact form writes to.
class _EnquirySheet extends StatefulWidget {
  const _EnquirySheet({required this.listing, required this.onWhatsApp});

  final _Listing listing;

  /// Sends the same words on WhatsApp. Only called when the listing has
  /// a number.
  final void Function(String text) onWhatsApp;

  @override
  State<_EnquirySheet> createState() => _EnquirySheetState();
}

class _EnquirySheetState extends State<_EnquirySheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  late final _message = TextEditingController(text: _wording(null));

  static const _whens = ['Today', 'Tomorrow', 'This weekend'];
  String? _when;

  String _wording(String? when) => when == null
      ? 'Hello, is "${widget.listing.titleText}" still available?'
      : 'Hello, I would like to see "${widget.listing.titleText}" '
          '${when.toLowerCase()}. Is it still available?';

  /// Rewrites the message, unless the person has written their own.
  void _pick(String when) {
    final untouched = _message.text == _wording(_when);
    setState(() => _when = _when == when ? null : when);
    if (untouched) _message.text = _wording(_when);
  }

  bool _sending = false;
  String? _sendError;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _message.dispose();
    super.dispose();
  }

  String? _validateName(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Enter your name.' : null;

  /// Ugandan numbers are 10 digits as people write them (0772 123 456),
  /// 9 without the leading zero, 12 with the country code. Nine is the
  /// shortest thing that could be real.
  String? _validatePhone(String? v) =>
      (v == null || v.replaceAll(RegExp(r'[^0-9]'), '').length < 9)
          ? 'They need a number to call you back on.'
          : null;

  String? _validateMessage(String? v) =>
      (v == null || v.trim().length < 5) ? 'Tell them a little more.' : null;

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _sending = true;
      _sendError = null;
    });

    // Captured before the await: this sheet is popped on success, so by
    // the time the snack bar is shown its own context is gone.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      await _apiPost('/api/v1/messages', {
        'name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'message': _message.text.trim(),
        'listingId': widget.listing.id,
      });
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _toast,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Text('Sent. Keep your phone near for a call or WhatsApp.',
              style: _txt(13.5, color: _snow)),
        ),
      );
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _sendError = e.message;
        _sending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    _ui = (mq.size.width / 390).clamp(0.86, 1.08);
    _dark = _isDark(mq);

    return Padding(
      // Lifts the sheet above the keyboard, or the send button sits
      // under it and cannot be reached.
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: _Glass(
        radius: const BorderRadius.vertical(top: Radius.circular(30)),
        // Nearly solid. There is a form on it.
        tint: _white.withOpacity(0.92),
        blur: 28,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                decoration: BoxDecoration(
                  color: _grab,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          widget.listing.isRent
                              ? 'Request a viewing'
                              : 'Ask about this place',
                          style: _title(24, weight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      Text(
                        '${widget.listing.priceLabel} · '
                        '${widget.listing.area}, ${widget.listing.district}',
                        style: _txt(14.5,
                            weight: FontWeight.w600, color: _brand),
                      ),
                      const SizedBox(height: 18),
                      Text('When suits you?',
                          style: _txt(14,
                              weight: FontWeight.w700, color: _ink)),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          for (final w in _whens) ...[
                            if (w != _whens.first) const SizedBox(width: 8),
                            Expanded(
                              child: _Pressable(
                                onTap: () => _pick(w),
                                child: Container(
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _when == w ? _brandPale : _white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: _when == w ? _brand : _hairline,
                                      width: _when == w ? 1.6 : 1.2,
                                    ),
                                  ),
                                  child: FittedBox(
                                    child: Text(w,
                                        style: _txt(14,
                                            weight: FontWeight.w600,
                                            color: _when == w
                                                ? _brand
                                                : _inkSoft)),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 16),
                      _Field(
                        controller: _name,
                        hint: 'Your name',
                        capitalisation: TextCapitalization.words,
                        validator: _validateName,
                      ),
                      const SizedBox(height: 10),
                      _Field(
                        controller: _phone,
                        hint: 'Phone, e.g. 0772 123 456',
                        keyboardType: TextInputType.phone,
                        validator: _validatePhone,
                      ),
                      const SizedBox(height: 10),
                      _Field(
                        controller: _message,
                        hint: 'Your message',
                        maxLines: 3,
                        validator: _validateMessage,
                      ),
                      if (_sendError != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.error_outline_rounded,
                                size: 16, color: _ember),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(_sendError!,
                                  style: _txt(13.5,
                                      color: _ember, height: 1.4)),
                            ),
                          ],
                        ),
                        // The enquiry is worth more than the form it was
                        // typed into.
                        if ((widget.listing.sellerPhone ?? '')
                            .trim()
                            .isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _Pressable(
                            scale: 0.98,
                            onTap: () => widget.onWhatsApp(
                                '${_message.text.trim()}\n${_name.text.trim()}'),
                            child: Container(
                              height: 50,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _brandPale,
                                borderRadius: BorderRadius.circular(26),
                              ),
                              child: Text('Send it on WhatsApp instead',
                                  style: _txt(15,
                                      weight: FontWeight.w700,
                                      color: _brand)),
                            ),
                          ),
                        ],
                      ],
                      const SizedBox(height: 20),
                      _Pressable(
                        scale: 0.98,
                        onTap: _sending ? null : _send,
                        child: Container(
                          height: 52,
                          width: double.infinity,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _brandFill,
                            borderRadius: BorderRadius.circular(26),
                          ),
                          child: _sending
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: _snow),
                                )
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.send_rounded,
                                        size: 18, color: _snow),
                                    const SizedBox(width: 8),
                                    Text('Send request',
                                        style: _txt(15,
                                            weight: FontWeight.w700,
                                            color: _snow)),
                                  ],
                                ),
                        ),
                      ),
                      SizedBox(height: mq.padding.bottom + 4),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
