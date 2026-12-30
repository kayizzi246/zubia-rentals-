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

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ═══════════════════════════════════════════════════════════════
//  WHERE THE WEB APP LIVES
//
//  The one line to change when you deploy. The same value has to be
//  in all six widgets - search, listing, saved, profile, agents and
//  my_listings, because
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

// ═══════════════════════════════════════════════════════════════
//  LIGHT AND DARK
//
//  Follows the phone unless somebody chose one in Profile. The choice
//  is kept on the phone, which is how six widgets that cannot share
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
//  TOKENS — identical in all six widgets.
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
Color get _clay =>
    _dark ? const Color(0xFFF0A080) : const Color(0xFFA8441F);

/// For marks on a dark photo, where the brand green is too close to
/// the dark behind it to read.
const Color _mint = Color(0xFF9BD79C);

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

const Cubic _ease = Cubic(0.23, 1, 0.32, 1);

/// The same as in ZubiaTabBar.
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
//  ZubiaSearch.loadGeist fetches it once and keeps it on the phone.
//  Until it is there, text is in the system font.
// ══════════════════════════════════════════════════════════════

double _trackingFor(double s) {
  if (s >= 24) return -0.025;
  if (s >= 20) return -0.020;
  if (s >= 17) return -0.013;
  if (s >= 15) return -0.007;
  if (s >= 13) return 0.0;
  return 0.008;
}

TextStyle _font(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color? color,
  double height = 1.3,
}) {
  final s = size * _ui;

  return TextStyle(
    fontFamily: 'Geist',
    fontSize: s,
    fontWeight: weight,
    color: color ?? _inkSoft,
    height: height,
    letterSpacing: s * _trackingFor(s),
  );
}

TextStyle _title(double size,
        {FontWeight weight = FontWeight.w700, Color? color}) =>
    _font(size, weight: weight, color: color ?? _ink, height: 1.15);

TextStyle _txt(double size,
        {FontWeight weight = FontWeight.w400,
        Color? color,
        double height = 1.3}) =>
    _font(size, weight: weight, color: color, height: height);

/// A card's lift, the same pair the website uses.
const List<BoxShadow> _lift = [
  BoxShadow(color: Color(0x14102A1F), blurRadius: 2, offset: Offset(0, 1)),
  BoxShadow(
      color: Color(0x24102A1F),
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
//  THE WEB APP'S API
// ═══════════════════════════════════════════════════════════════

class _ApiError implements Exception {
  _ApiError(this.message, {this.notFound = false});
  final String message;

  /// The server answered, and the answer is that it is gone.
  final bool notFound;
  @override
  String toString() => message;
}

Future<Map<String, dynamic>> _apiGet(String path) async {
  http.Response res;
  try {
    res = await http.get(
      Uri.parse(_apiBase).resolve(path),
      headers: const {'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 20));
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
    throw _ApiError(error['message'] as String? ?? 'Something went wrong.',
        notFound: res.statusCode == 404);
  }
  final data = body['data'];
  if (data is Map<String, dynamic>) return data;
  throw _ApiError('The server sent no data.');
}

/// Sends a review as whoever is signed in. Returns the server's thanks.
Future<String> _sendReview(String agent, int rating, String body) async {
  final token = await ZubiaProfile.token();
  http.Response res;
  try {
    res = await http
        .post(
          Uri.parse(_apiBase).resolve('/api/v1/agents/reviews'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
          body: jsonEncode({'agent': agent, 'rating': rating, 'body': body}),
        )
        .timeout(const Duration(seconds: 20));
  } catch (_) {
    throw _ApiError("Can't reach Zubia. Check your connection.");
  }
  try {
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final error = json['error'] as Map<String, dynamic>?;
    if (error == null) return (json['data'] as Map)['message'] as String;
    throw _ApiError(error['message'] as String? ?? 'Something went wrong.');
  } on _ApiError {
    rethrow;
  } catch (_) {
    throw _ApiError('The server sent something unexpected. Try again.');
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
  String? get unitType => json['unitType'] as String?;

  List<String> get photos => ((json['photos'] as List?) ?? const [])
      .map((p) => Uri.parse(_apiBase).resolve(p as String).toString())
      .toList(growable: false);

  int? get moveInTotal =>
      ((json['moveIn'] as Map<String, dynamic>?)?['totalUGX'] as num?)?.toInt();

  /// The unit in words, from the server. Spelling it out from the raw
  /// code here is what put "bq" on the card.
  String? get unitLabel => json['unitLabel'] as String?;

  String get priceLabel => 'UGX ${_shortUgx(priceUGX)}${isRent ? '/mo' : ''}';

  /// The facts line, separated the way Search separates it.
  String get facts {
    if (isRent) {
      final parts = <String>[
        if (unitLabel != null) unitLabel!,
        if (selfContained == true) 'Self-contained',
      ];
      if (parts.isEmpty && bedrooms != null) parts.add('$bedrooms bd');
      return parts.join('  |  ');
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

/// One agent, as /api/v1/agents sends them.
class _Agent {
  _Agent(this.json);

  final Map<String, dynamic> json;

  String get name => json['name'] as String? ?? '';
  String get type => json['type'] as String? ?? '';
  String get typeLabel => json['typeLabel'] as String? ?? '';
  String get phone => (json['phone'] as String? ?? '').trim();
  bool get verified => json['verified'] as bool? ?? false;
  int get count => (json['listingCount'] as num?)?.toInt() ?? 0;
  int get low => (json['minPriceUGX'] as num?)?.toInt() ?? 0;
  int get high => (json['maxPriceUGX'] as num?)?.toInt() ?? 0;

  /// Out of 5, or null until somebody has reviewed them.
  double? get rating => (json['rating'] as num?)?.toDouble();
  int get reviewCount => (json['reviewCount'] as num?)?.toInt() ?? 0;

  List<String> get districts =>
      ((json['districts'] as List?) ?? const []).cast<String>().toList();

  List<String> get photos => ((json['photos'] as List?) ?? const [])
      .map((p) => Uri.parse(_apiBase).resolve(p as String).toString())
      .toList(growable: false);

  String? get logo {
    final raw = json['logoUrl'] as String?;
    if (raw == null || raw.isEmpty) return null;
    return Uri.parse(_apiBase).resolve(raw).toString();
  }

  String get listings => '$count live ${count == 1 ? 'listing' : 'listings'}';

  String get prices => low == high
      ? 'UGX ${_shortUgx(low)}'
      : 'UGX ${_shortUgx(low)} to ${_shortUgx(high)}';

  String get initials => name
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .take(2)
      .map((w) => w[0].toUpperCase())
      .join();
}

/// Their logo, or their initials. Never a stock face: somebody else's
/// photo is worse than none.
Widget _avatar(_Agent a, double size) {
  final letters = Text(a.initials,
      style: _title(size * 0.36, weight: FontWeight.w900, color: _brand));
  final logo = a.logo;

  return Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: _brandPale,
      shape: BoxShape.circle,
      border: Border.all(color: _white, width: 3),
    ),
    child: logo == null
        ? letters
        : CachedNetworkImage(
            imageUrl: logo,
            width: size,
            height: size,
            fit: BoxFit.cover,
            memCacheWidth: 240,
            placeholder: (_, __) => letters,
            errorWidget: (_, __, ___) => letters,
          ),
  );
}

/// Up to three of their own listings, so it shows what they have
/// rather than a decoration.
Widget _collage(_Agent a) {
  final blank = ColoredBox(color: _hairline);
  Widget shot(String url) => SizedBox.expand(
        child: CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          memCacheWidth: 800,
          placeholder: (_, __) => blank,
          errorWidget: (_, __, ___) => blank,
        ),
      );

  final p = a.photos;
  if (p.isEmpty) return blank;
  if (p.length == 1) return shot(p[0]);
  return Row(
    children: [
      Expanded(flex: p.length == 2 ? 1 : 2, child: shot(p[0])),
      const SizedBox(width: 3),
      Expanded(
        child: p.length == 2
            ? shot(p[1])
            : Column(
                children: [
                  Expanded(child: shot(p[1])),
                  const SizedBox(height: 3),
                  Expanded(child: shot(p[2])),
                ],
              ),
      ),
    ],
  );
}

/// "4.6 (12 reviews)", or that there are none. Never a made-up score.
Widget _ratingLine(_Agent a, {double size = 13}) {
  final rating = a.rating;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(rating == null ? Icons.star_border_rounded : Icons.star_rounded,
          size: size + 5, color: rating == null ? _mid : _brand),
      const SizedBox(width: 4),
      if (rating == null)
        Text('No reviews yet', style: _txt(size, color: _mid))
      else ...[
        Text(rating.toStringAsFixed(1),
            style: _txt(size, weight: FontWeight.w800, color: _ink)),
        const SizedBox(width: 4),
        Text(
            '(${a.reviewCount} ${a.reviewCount == 1 ? 'review' : 'reviews'})',
            style: _txt(size, color: _mid)),
      ],
    ],
  );
}

Widget _stars(int rating, {double size = 16}) => Semantics(
      label: '$rating out of 5 stars',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(i <= rating ? Icons.star_rounded : Icons.star_border_rounded,
                size: size, color: i <= rating ? _brand : _light),
        ],
      ),
    );

Widget _verifiedMark() => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.verified_rounded, size: 16, color: _brand),
        const SizedBox(width: 4),
        Text('Verified',
            style: _txt(13.5, weight: FontWeight.w700, color: _brand)),
      ],
    );

Widget _button(String label, IconData icon, bool filled, VoidCallback onTap) =>
    _Pressable(
      scale: 0.98,
      onTap: onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: filled ? _brandFill : _brandPale,
          borderRadius: BorderRadius.circular(26),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 19, color: filled ? _snow : _brand),
              const SizedBox(width: 8),
              Text(label,
                  style: _txt(15.5,
                      weight: FontWeight.w700,
                      color: filled ? _snow : _brand)),
            ],
          ),
        ),
      ),
    );

/// WhatsApp and Call. Empty when the agent left no number: a button
/// that opens an empty dialler teaches somebody the app does not work.
Widget _contact(BuildContext context, _Agent a) => Row(
      children: [
        Expanded(
          child: _button(
              'WhatsApp', Icons.chat_rounded, true, () => _whatsApp(context, a)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _button(
              'Call', Icons.call_rounded, false, () => _call(context, a)),
        ),
      ],
    );

/// 256772000046, whichever way it was written. Without the country code
/// a call fails for anybody roaming, and wa.me does not work at all.
String _international(String raw) {
  final d = raw.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('0')) return '256${d.substring(1)}';
  return d.length == 9 ? '256$d' : d;
}

Future<void> _call(BuildContext context, _Agent a) {
  final n = _international(a.phone);
  return _reach(context, 'tel:+$n', n);
}

Future<void> _whatsApp(BuildContext context, _Agent a) {
  final n = _international(a.phone);
  final text = Uri.encodeComponent(
      'Hello ${a.name}, I found you on Zubia. I am looking for a place.');
  return _reach(context, 'https://wa.me/$n?text=$text', n);
}

/// Goes through [ZubiaListing.openWeb], which opens any address, so
/// this widget needs no url_launcher of its own. A tablet or an
/// emulator may have nothing to open it with: hand the number over
/// rather than fail in silence.
Future<void> _reach(BuildContext context, String url, String number) async {
  final messenger = ScaffoldMessenger.of(context);
  if (await ZubiaListing.openWeb(url)) return;
  await Clipboard.setData(ClipboardData(text: '+$number'));
  messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: _toast,
      content: Text("Couldn't open that here. Number copied: +$number",
          style: _txt(14, color: _snow)),
    ),
  );
}

/// A message with one way forward: no connection, or nothing found.
Widget _message(IconData icon, String title, String body, String action,
        VoidCallback onTap) =>
    Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: _lift,
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration:
                BoxDecoration(color: _brandPale, shape: BoxShape.circle),
            child: Icon(icon, size: 28, color: _brand),
          ),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: _title(20, weight: FontWeight.w800)),
          const SizedBox(height: 7),
          Text(body,
              textAlign: TextAlign.center,
              style: _txt(14.5, color: _mid, height: 1.5)),
          const SizedBox(height: 20),
          _button(action, Icons.refresh_rounded, true, onTap),
        ],
      ),
    );

// ═══════════════════════════════════════════════════════════════
//  THE WIDGET
// ═══════════════════════════════════════════════════════════════

/// Find an agent: the agencies, brokers and developers with property on
/// Zubia, the same directory as the website's /agents page.
///
/// A tab, next to Search. It shows what their listings prove - how much
/// is live, where and at what price - and the stars given by people who
/// dealt with them, once Zubia has approved each review.
///
/// Takes no parameters: it opens agents and switches tabs in code.
class ZubiaAgents extends StatefulWidget {
  const ZubiaAgents({super.key, this.width, this.height});

  /// Opens one agent's page, with everything they have live.
  ///
  /// By name, because a name is what a listing carries. A static on
  /// this class so the Listing page can call it.
  static Future<void> openAgent(BuildContext context, String name) =>
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => _AgentPage(name: name)),
      );

  /// FlutterFlow fills these in from the canvas when "Width and Height"
  /// is switched on. They are not something to wire up, but the
  /// constructor has to accept them or saving fails with:
  /// Parameter "width" not found.
  final double? width;
  final double? height;

  @override
  State<ZubiaAgents> createState() => _ZubiaAgentsState();
}

class _ZubiaAgentsState extends State<ZubiaAgents> {
  final TextEditingController _query = TextEditingController();
  final ScrollController _scroll = ScrollController();

  List<_Agent> _all = const [];
  bool _loading = true;
  String? _error;

  String? _type;
  String? _district;
  bool _verified = false;

  static const double _chipsHeight = 62;

  @override
  void initState() {
    super.initState();
    ZubiaSearch.loadGeist();
    _loadLook().then((changed) {
      if (changed && mounted) setState(() {});
    });
    _SavedStore().load();
    _load();
  }

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _apiGet('/api/v1/agents');
      if (!mounted) return;
      setState(() {
        _all = ((data['agents'] as List?) ?? const [])
            .map((j) => _Agent(j as Map<String, dynamic>))
            .toList();
        _loading = false;
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  /// The whole directory is already on the phone, so filtering is
  /// instant and costs no data.
  List<_Agent> get _agents {
    final q = _query.text.trim().toLowerCase();
    return _all
        .where((a) =>
            (q.isEmpty || a.name.toLowerCase().contains(q)) &&
            (_type == null || a.type == _type) &&
            (_district == null || a.districts.contains(_district)) &&
            (!_verified || a.verified))
        .toList();
  }

  /// Changes a filter and goes back to the top of the list, so the
  /// first match is not left somewhere above the screen.
  void _filter(VoidCallback change) {
    setState(change);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// How far the list scrolls before the header is down to the field.
  double _fold = 0;

  /// Typing from deep in the list brings the matches up under the
  /// field, without unfolding the header beneath somebody's thumb.
  void _typed() {
    setState(() {});
    if (_scroll.hasClients && _scroll.offset > _fold) _scroll.jumpTo(_fold);
  }

  void _clear() => _filter(() {
        _query.clear();
        _type = null;
        _district = null;
        _verified = false;
      });

  double get _padH =>
      (MediaQuery.sizeOf(context).width * 0.045).clamp(16.0, 24.0);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    _ui = (mq.size.width / 390).clamp(0.86, 1.08);
    _dark = _isDark(mq);
    final scaler =
        mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2);

    // The header has to say how tall it is before it is laid out: two
    // lines of text, which grow with the phone's text size, then the
    // field and the space around them.
    final hero = mq.padding.top + 100 + scaler.scale(64 * _ui);
    _fold = hero - _HeadDelegate.folded(mq.padding.top);
    final agents = _agents;

    return MediaQuery(
      data: mq.copyWith(textScaler: scaler),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: _bars
            .copyWith(statusBarColor: Colors.transparent),
        child: Container(
          width: widget.width ?? mq.size.width,
          height: widget.height ?? mq.size.height,
          color: _tile,
          child: Scaffold(
            backgroundColor: _tile,
            // The tab bar belongs under the keyboard, not on top of it.
            resizeToAvoidBottomInset: false,
            body: Stack(
              children: [
                RefreshIndicator(
                  color: _brand,
                  edgeOffset: hero,
                  onRefresh: _load,
                  child: CustomScrollView(
                    controller: _scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    physics: const AlwaysScrollableScrollPhysics(
                        parent: ClampingScrollPhysics()),
                    slivers: [
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _HeadDelegate(
                          max: hero,
                          top: mq.padding.top,
                          side: _padH,
                          title: _heading(),
                          search: _search(),
                        ),
                      ),
                      // In the list, not in the header: they leave with
                      // it and only come back at the very top.
                      SliverToBoxAdapter(
                        child: SizedBox(height: _chipsHeight, child: _chips()),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                            _padH,
                            10,
                            _padH,
                            mq.padding.bottom +
                                mq.viewInsets.bottom +
                                _tabBarHeight +
                                34),
                        sliver: _loading && _all.isEmpty
                            ? _skeletons()
                            : SliverList.list(children: _list(agents)),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: ListenableBuilder(
                    listenable: _SavedStore(),
                    builder: (_, __) => ZubiaTabBar.at(1,
                        dark: _dark, saved: _SavedStore().ids.length),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _heading() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Find an agent',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _title(32, weight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text('People with property on Zubia right now.',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _txt(15, color: _mid)),
        ],
      );

  Widget _search() => Container(
        height: 52,
        padding: const EdgeInsets.only(left: 16, right: 4),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: _lift,
        ),
        child: Row(
          children: [
            Icon(Icons.search_rounded, size: 22, color: _brand),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _query,
                onChanged: (_) => _typed(),
                textInputAction: TextInputAction.search,
                cursorColor: _brand,
                style: _txt(16, color: _ink),
                decoration: InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  hintText: 'Agent or agency name',
                  hintStyle: _txt(16, color: _mid),
                ),
              ),
            ),
            if (_query.text.isNotEmpty)
              Semantics(
                button: true,
                label: 'Clear search',
                child: _Pressable(
                  scale: 0.85,
                  onTap: () => setState(_query.clear),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(Icons.close_rounded, size: 20, color: _mid),
                  ),
                ),
              ),
          ],
        ),
      );

  /// Only filters that would find somebody: a district nobody works in
  /// is a dead end, and so is Verified before anyone is.
  Widget _chips() {
    const types = [
      ('agency', 'Agencies'),
      ('broker', 'Brokers'),
      ('developer', 'Developers'),
    ];
    final districts = <String>{for (final a in _all) ...a.districts}.toList()
      ..sort();
    final none = _type == null && _district == null && !_verified;

    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context)
          .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(_padH, 11, _padH - 8, 11),
        children: [
          _chip(
              'All',
              none,
              () => _filter(() {
                    _type = null;
                    _district = null;
                    _verified = false;
                  })),
          for (final (value, label) in types)
            if (_all.any((a) => a.type == value))
              _chip(label, _type == value,
                  () => _filter(() => _type = _type == value ? null : value)),
          if (_all.any((a) => a.verified))
            _chip('Verified', _verified,
                () => _filter(() => _verified = !_verified)),
          for (final d in districts)
            _chip(d, _district == d,
                () => _filter(() => _district = _district == d ? null : d)),
        ],
      ),
    );
  }

  Widget _chip(String label, bool on, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Semantics(
          button: true,
          selected: on,
          child: _Pressable(
            onTap: onTap,
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: on ? _brandFill : _white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: on ? _brandFill : _hairline, width: 1.4),
              ),
              child: Text(label,
                  style: _txt(14.5,
                      weight: FontWeight.w600, color: on ? _snow : _ink)),
            ),
          ),
        ),
      );

  Widget _skeletons() {
    final w = MediaQuery.sizeOf(context).width - _padH * 2;
    return SliverList.list(children: [
      for (var i = 0; i < 3; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _Skeleton(w, 290, radius: 22),
        ),
    ]);
  }

  List<Widget> _list(List<_Agent> agents) {
    if (_error != null && _all.isEmpty) {
      return [
        _message(Icons.cloud_off_rounded, "Couldn't load agents", _error!,
            'Try again', _load),
      ];
    }
    if (_all.isEmpty) {
      return [
        _message(
            Icons.real_estate_agent_outlined,
            'No agents yet',
            'They appear here as soon as they have a place listed.',
            'Check again',
            _load),
      ];
    }

    return [
      Padding(
        padding: const EdgeInsets.only(left: 2, bottom: 12),
        child: Text('${agents.length} ${agents.length == 1 ? 'agent' : 'agents'}',
            style: _title(19, weight: FontWeight.w800)),
      ),
      if (agents.isEmpty)
        _message(Icons.person_search_rounded, 'Nobody matches that',
            'Try another name or district.', 'Clear filters', _clear),
      for (final a in agents)
        Padding(
          key: ValueKey(a.name),
          padding: const EdgeInsets.only(bottom: 16),
          child: _agentCard(a),
        ),
      if (agents.isNotEmpty) _join(),
    ];
  }

  Widget _agentCard(_Agent a) => _Pressable(
        scale: 0.99,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => _AgentPage(name: a.name, agent: a)),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: _lift,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                      height: 132, width: double.infinity, child: _collage(a)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Clear of the avatar, which hangs over the
                        // photos into this line.
                        Padding(
                          padding: const EdgeInsets.only(left: 78),
                          child: SizedBox(
                            height: 26,
                            child: Row(
                              children: [
                                Text(a.typeLabel,
                                    style: _txt(14,
                                        weight: FontWeight.w600, color: _mid)),
                                if (a.verified) ...[
                                  const SizedBox(width: 10),
                                  _verifiedMark(),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(a.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: _title(23, weight: FontWeight.w900)),
                        const SizedBox(height: 6),
                        _ratingLine(a),
                        const SizedBox(height: 7),
                        Text.rich(
                          TextSpan(children: [
                            TextSpan(
                                text: a.listings,
                                style: _txt(12.5,
                                    weight: FontWeight.w800, color: _ink)),
                            TextSpan(
                                text: '  |  ',
                                style: _txt(12.5, color: _light)),
                            TextSpan(text: a.prices, style: _txt(12.5)),
                          ]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(Icons.location_on_outlined,
                                size: 16, color: _mid),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(a.districts.join(', '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _txt(12.5, color: _mid)),
                            ),
                          ],
                        ),
                        if (a.phone.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _contact(context, a),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              Positioned(left: 18, top: 98, child: _avatar(a, 68)),
            ],
          ),
        ),
      );

  /// For the agents reading their own directory.
  Widget _join() => Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: _lift,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you an agent?',
                style: _title(20, weight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('List a place and you appear here. Your first one is free.',
                style: _txt(14.5, color: _mid, height: 1.45)),
            const SizedBox(height: 16),
            _Pressable(
              scale: 0.98,
              onTap: () => ZubiaMyListings.open(context),
              child: Container(
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _brandPale,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Text('List a property',
                    style:
                        _txt(15.5, weight: FontWeight.w700, color: _brand)),
              ),
            ),
          ],
        ),
      );
}

/// The top of the page. The title scrolls away and the search field stays,
/// so the list has the screen and a name can still be typed from
/// anywhere in it. It turns to glass once the list moves under it.
class _HeadDelegate extends SliverPersistentHeaderDelegate {
  _HeadDelegate({
    required this.max,
    required this.top,
    required this.side,
    required this.title,
    required this.search,
  });

  final double max;

  /// The strip behind the clock.
  final double top;
  final double side;
  final Widget title;
  final Widget search;

  static const double _field = 52;

  static double folded(double top) => top + 10 + _field + 12;

  @override
  double get maxExtent => max;
  @override
  double get minExtent => folded(top);

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final travel = maxExtent - minExtent;
    final up = shrinkOffset.clamp(0.0, travel);
    // 0 open, 1 folded down to the search field.
    final t = travel <= 0 ? 1.0 : up / travel;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: shrinkOffset > travel + 1 ? 1 : 0),
      duration: const Duration(milliseconds: 200),
      // The glass thickens rather than fades. A blur inside an opacity
      // does not blur.
      builder: (_, g, child) => Stack(
        children: [
          if (g > 0)
            Positioned.fill(
              child: _Glass(
                radius:
                    const BorderRadius.vertical(bottom: Radius.circular(24)),
                tint: _white.withOpacity(0.78 * g),
                blur: 22 * g,
                lift: g > 0.6,
                child: const SizedBox.expand(),
              ),
            ),
          child!,
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: side,
            right: side,
            top: top + 18 - up,
            // Gone before it reaches the clock.
            child: Opacity(
                opacity: (1 - t * 1.8).clamp(0.0, 1.0), child: title),
          ),
          Positioned(
            left: side,
            right: side,
            bottom: 6 + 6 * t,
            height: _field,
            child: search,
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_HeadDelegate old) => true;
}

// ═══════════════════════════════════════════════════════════════
//  ONE AGENT
// ═══════════════════════════════════════════════════════════════

/// An agent and everything they have live, with WhatsApp and Call
/// always on screen.
class _AgentPage extends StatefulWidget {
  const _AgentPage({required this.name, this.agent});

  final String name;

  /// Already known when opened from the directory. Opened from a
  /// listing there is only the name, and the rest is fetched.
  final _Agent? agent;

  @override
  State<_AgentPage> createState() => _AgentPageState();
}

class _AgentPageState extends State<_AgentPage> {
  final ScrollController _scroll = ScrollController();

  /// Whether the photos have scrolled away beneath the back button.
  final ValueNotifier<bool> _past = ValueNotifier<bool>(false);
  double _photoHeight = 0;

  late _Agent? _agent = widget.agent;
  List<_Listing> _listings = const [];

  /// Null until they arrive. The page does not wait for them.
  List<Map<String, dynamic>>? _reviews;

  /// Whether the server can take a new one.
  bool _open = false;
  bool _allReviews = false;

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    ZubiaSearch.loadGeist();
    _loadLook().then((changed) {
      if (changed && mounted) setState(() {});
    });
    _scroll.addListener(
        () => _past.value = _scroll.offset > _photoHeight - 120);
    _SavedStore().load();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _past.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    _loadReviews();
    try {
      final results = await Future.wait([
        _fetchListings(),
        if (_agent == null) _apiGet('/api/v1/agents'),
      ]);
      if (!mounted) return;
      setState(() {
        _listings = results[0] as List<_Listing>;
        if (results.length > 1) {
          final all = ((results[1] as Map<String, dynamic>)['agents']
                  as List?) ??
              const [];
          for (final j in all) {
            final a = _Agent(j as Map<String, dynamic>);
            if (a.name.toLowerCase() == widget.name.trim().toLowerCase()) {
              _agent = a;
            }
          }
        }
        _loading = false;
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  /// Extra, so a failure leaves the section out instead of the page.
  Future<void> _loadReviews() async {
    try {
      final data = await _apiGet('/api/v1/agents/reviews?agent='
          '${Uri.encodeQueryComponent(widget.name)}');
      if (!mounted) return;
      setState(() {
        _reviews = ((data['reviews'] as List?) ?? const [])
            .cast<Map<String, dynamic>>();
        _open = data['open'] == true;
      });
    } on _ApiError {
      // Nothing to show.
    }
  }

  Future<void> _write() async {
    final signedIn = await ZubiaProfile.token() != null;
    if (!mounted) return;
    if (!signedIn) {
      final messenger = ScaffoldMessenger.of(context);
      final nav = Navigator.of(context);
      messenger.showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _toast,
        content: Text('Sign in to leave a review.',
            style: _txt(14, color: _snow)),
        action: SnackBarAction(
          label: 'Sign in',
          textColor: _mint,
          onPressed: () {
            nav.popUntil((r) => r.isFirst);
            ZubiaSearch.openTab(nav.context, 2);
          },
        ),
      ));
      return;
    }
    final thanks = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ReviewSheet(agent: _agent?.name ?? widget.name),
    );
    if (thanks == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: _toast,
      content: Text(thanks, style: _txt(14, color: _snow)),
    ));
  }

  Widget _reviewsBlock() {
    final all = _reviews ?? const <Map<String, dynamic>>[];
    final shown = _allReviews ? all : all.take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child:
                  Text('Reviews', style: _title(21, weight: FontWeight.w800)),
            ),
            if (_open)
              _Pressable(
                scale: 0.95,
                onTap: _write,
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: _brandPale,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Text('Write a review',
                      style: _txt(14,
                          weight: FontWeight.w700, color: _brand)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (all.isEmpty)
          Text('No reviews yet.', style: _txt(14.5, color: _mid)),
        for (final r in shown) _reviewCard(r),
        if (all.length > shown.length)
          _button('See all ${all.length} reviews', Icons.expand_more_rounded,
              false, () => setState(() => _allReviews = true)),
        const SizedBox(height: 28),
      ],
    );
  }

  Widget _reviewCard(Map<String, dynamic> r) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: _lift,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _stars((r['rating'] as num?)?.toInt() ?? 0),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('${r['name'] ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _txt(13.5,
                          weight: FontWeight.w700, color: _ink)),
                ),
                Text(_date('${r['createdAt'] ?? ''}'),
                    style: _txt(12, color: _mid)),
              ],
            ),
            const SizedBox(height: 8),
            Text('${r['body'] ?? ''}', style: _txt(14, height: 1.45)),
          ],
        ),
      );

  static String _date(String iso) {
    final at = DateTime.tryParse(iso)?.toLocal();
    if (at == null) return '';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${at.day} ${months[at.month - 1]} ${at.year}';
  }

  /// Every page of them. The server sends at most 100 at a time.
  Future<List<_Listing>> _fetchListings() async {
    final seller = Uri.encodeQueryComponent(widget.name);
    final all = <_Listing>[];
    while (true) {
      final data = await _apiGet(
          '/api/v1/listings?seller=$seller&limit=100&offset=${all.length}');
      final page = ((data['listings'] as List?) ?? const [])
          .map((j) => _Listing(j as Map<String, dynamic>))
          .toList();
      all.addAll(page);
      if (page.isEmpty || data['hasMore'] != true) return all;
    }
  }

  void _openListing(String id) {
    ZubiaListing.openId = id;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ZubiaListing()),
    );
  }

  double get _padH =>
      (MediaQuery.sizeOf(context).width * 0.045).clamp(16.0, 24.0);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    _ui = (mq.size.width / 390).clamp(0.86, 1.08);
    _dark = _isDark(mq);
    final a = _agent;
    final reachable = a != null && a.phone.isNotEmpty;
    final cardW = mq.size.width - _padH * 2;
    _photoHeight = mq.size.height * 0.34;

    return MediaQuery(
      data: mq.copyWith(
        textScaler:
            mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2),
      ),
      child: ValueListenableBuilder<bool>(
        valueListenable: _past,
        // The clock is light over the photos and dark over the page.
        builder: (_, past, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: (past ? _bars : SystemUiOverlayStyle.light)
              .copyWith(statusBarColor: Colors.transparent),
          child: child!,
        ),
        child: Scaffold(
          backgroundColor: _tile,
          body: Stack(
            children: [
              ListenableBuilder(
                listenable: _SavedStore(),
                builder: (context, _) => ListView(
                  controller: _scroll,
                  physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics()),
                  padding: EdgeInsets.only(
                      bottom: mq.padding.bottom + (reachable ? 112 : 28)),
                  children: [
                    _top(a),
                    Padding(
                      padding: EdgeInsets.fromLTRB(_padH, 24, _padH, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_reviews != null) _reviewsBlock(),
                          if (_error != null)
                            _message(
                                Icons.cloud_off_rounded,
                                "Couldn't load their places",
                                _error!,
                                'Try again',
                                _load)
                          else if (_loading)
                            for (var i = 0; i < 2; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: _Skeleton(cardW, cardW * 0.92,
                                    radius: 18),
                              )
                          else if (_listings.isEmpty)
                            _message(
                                Icons.home_outlined,
                                'Nothing listed now',
                                '${widget.name} has no live places at the '
                                    'moment.',
                                'Check again',
                                _load)
                          else ...[
                            Text(
                                _listings.length == 1
                                    ? 'Their listing'
                                    : 'Their ${_listings.length} listings',
                                style:
                                    _title(21, weight: FontWeight.w800)),
                            const SizedBox(height: 14),
                            for (final l in _listings)
                              Padding(
                                key: ValueKey(l.id),
                                padding: const EdgeInsets.only(bottom: 16),
                                child: _card(l),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(left: 0, right: 0, top: 0, child: _bar(mq.padding.top)),
              if (reachable)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: math.max(mq.padding.bottom, 12),
                  child: _reachBar(a),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Only the back button over the photos. Below them it turns to
  /// glass, with the name in it.
  Widget _bar(double top) => ValueListenableBuilder<bool>(
        valueListenable: _past,
        builder: (_, past, __) => TweenAnimationBuilder<double>(
          tween: Tween<double>(end: past ? 1 : 0),
          duration: const Duration(milliseconds: 200),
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
          child: Padding(
            padding: EdgeInsets.fromLTRB(_padH, top + 8, _padH, 8),
            child: Row(
              children: [
                _RoundButton(Icons.arrow_back_rounded,
                    label: 'Back',
                    disc: past ? _Disc.plain : _Disc.dark,
                    onTap: () => Navigator.of(context).maybePop()),
                const SizedBox(width: 10),
                Expanded(
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: past ? 1 : 0,
                    child: Text(_agent?.name ?? widget.name,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _title(18, weight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 54),
              ],
            ),
          ),
        ),
      );

  /// Their own photos to the top edge, and a white sheet lifted over
  /// them, as on a listing.
  Widget _top(_Agent? a) => Stack(
        clipBehavior: Clip.none,
        children: [
          // Pull down and the photos grow to fill the space.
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
            child: Stack(
              fit: StackFit.expand,
              children: [
                a == null ? ColoredBox(color: _hairline) : _collage(a),
                // Keeps the clock legible on a pale sky.
                const Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    height: 110,
                    width: double.infinity,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x66101F18), Color(0x00101F18)],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.only(top: _photoHeight - 26),
            child: _head(a),
          ),
        ],
      );

  Widget _head(_Agent? a) => Container(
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
            Row(
              children: [
                if (a != null) ...[
                  _avatar(a, 68),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a?.name ?? widget.name,
                          style: _title(26, weight: FontWeight.w900)),
                      if (a != null) ...[
                        const SizedBox(height: 5),
                        Text('${a.typeLabel} in ${a.districts.join(', ')}',
                            style: _txt(15, color: _mid, height: 1.35)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (a != null) ...[
              const SizedBox(height: 14),
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: a.listings,
                      style: _txt(16.5, weight: FontWeight.w800, color: _ink)),
                  TextSpan(text: '  |  ', style: _txt(16.5, color: _light)),
                  TextSpan(text: a.prices, style: _txt(16.5)),
                ]),
              ),
              // With none, the reviews section below says so.
              if (a.rating != null) ...[
                const SizedBox(height: 10),
                _ratingLine(a, size: 15),
              ],
              if (a.verified) ...[
                const SizedBox(height: 10),
                _verifiedMark(),
              ],
            ],
          ],
        ),
      );

  /// Call and WhatsApp in a capsule of glass, the same bar as the one
  /// on a listing.
  Widget _reachBar(_Agent a) => _Glass(
        radius: const BorderRadius.all(Radius.circular(35)),
        blur: 26,
        padding: const EdgeInsets.all(9),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: 'Call',
              child: _Pressable(
                scale: 0.94,
                onTap: () => _call(context, a),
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
              child: _button('WhatsApp', Icons.chat_rounded, true,
                  () => _whatsApp(context, a)),
            ),
          ],
        ),
      );

  // --- One listing -------------------------------------------------------

  /// Drawn exactly as the search results draw it: the same place must
  /// look like the same place on both screens.
  Widget _card(_Listing l) {
    final ago = l.listedAgo;
    final badge = l.featured
        ? _tag('Featured', _clay)
        : l.selfContained == true
            ? _tag('Self-contained', _ink)
            : l.titleChecked
                ? _tag('Title checked', _brand)
                : null;
    final saved = _SavedStore().isSaved(l.id);

    return _Pressable(
      scale: 0.99,
      onTap: () => _openListing(l.id),
      child: Container(
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: _lift,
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
                  Positioned(
                    left: 12,
                    right: 60,
                    top: 12,
                    child: IgnorePointer(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (ago != null) _tag(ago, _ink),
                          if (badge != null) badge,
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Semantics(
                      button: true,
                      label: saved ? 'Remove from saved' : 'Save',
                      child: _Pressable(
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
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(l.priceLabel,
                          style: _title(20, weight: FontWeight.w900)),
                      if (l.moveInTotal != null) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Move in UGX ${_shortUgx(l.moveInTotal!)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _txt(12,
                                weight: FontWeight.w600, color: _clay),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  // A shop or an office has no rooms to count.
                  if (l.facts.isNotEmpty) ...[
                    _factsLine(l),
                    const SizedBox(height: 4),
                  ],
                  Text(l.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _txt(12.5, color: _mid)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tag(String label, Color ink) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(label,
            style: _txt(12, weight: FontWeight.w700, color: ink)),
      );

  /// The facts line with the part you compare on in bold: the room type
  /// on a rental, the numbers on a sale.
  Widget _factsLine(_Listing l) {
    final parts = l.facts.split('  |  ');
    final plain = _txt(12.5, color: _inkSoft);
    final bold = _txt(12.5, weight: FontWeight.w800, color: _ink);

    return Text.rich(
      TextSpan(children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0) TextSpan(text: '  |  ', style: _txt(12.5, color: _light)),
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
}

/// Five stars to tap, a few words, and send.
class _ReviewSheet extends StatefulWidget {
  const _ReviewSheet({required this.agent});

  final String agent;

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  final TextEditingController _words = TextEditingController();
  int _rating = 0;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    if (_rating == 0) {
      setState(() => _error = 'Choose 1 to 5 stars.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final thanks =
          await _sendReview(widget.agent, _rating, _words.text.trim());
      if (mounted) Navigator.of(context).pop(thanks);
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              20, 22, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Review ${widget.agent}',
                  style: _title(20, weight: FontWeight.w800)),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    Semantics(
                      button: true,
                      selected: _rating == i,
                      label: '$i ${i == 1 ? 'star' : 'stars'}',
                      child: _Pressable(
                        scale: 0.85,
                        onTap: () => setState(() => _rating = i),
                        child: SizedBox(
                          width: 50,
                          height: 50,
                          child: Icon(
                              i <= _rating
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              size: 38,
                              color: i <= _rating ? _brand : _light),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _words,
                minLines: 3,
                maxLines: 6,
                maxLength: 1000,
                textCapitalization: TextCapitalization.sentences,
                cursorColor: _brand,
                style: _txt(15, color: _ink, height: 1.4),
                decoration: InputDecoration(
                  hintText: 'How did it go?',
                  hintStyle: _txt(15, color: _mid),
                  counterText: '',
                  filled: true,
                  fillColor: _tile,
                  contentPadding: const EdgeInsets.all(14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!,
                    style:
                        _txt(14, weight: FontWeight.w600, color: _clay)),
              ],
              const SizedBox(height: 16),
              _button(_busy ? 'Sending…' : 'Send review', Icons.send_rounded,
                  true, _send),
            ],
          ),
        ),
      );
}
