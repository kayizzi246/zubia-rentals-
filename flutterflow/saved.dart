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
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

// ═══════════════════════════════════════════════════════════════
//  TOKENS — identical in all five widgets.
// ═══════════════════════════════════════════════════════════════
const Color _white = Color(0xFFFFFFFF);
const Color _ink = Color(0xFF10291F);
const Color _inkSoft = Color(0xFF26443A);
const Color _mid = Color(0xFF5C6B62);
const Color _light = Color(0xFF9BA8A0);
const Color _hairline = Color(0xFFE9E6DF);
const Color _tile = Color(0xFFF8F7F3);
const Color _brand = Color(0xFF1C771D);
const Color _brandPale = Color(0xFFEDF7ED);

/// Mint, for marks that sit on a dark photo overlay, where the brand
/// green is too close to the dark behind it to read.
const Color _clay = Color(0xFFA8441F);

/// For marks on a dark photo, where the brand green is too close to
/// the dark behind it to read.
const Color _mint = Color(0xFF9BD79C);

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
  Color color = _inkSoft,
  double height = 1.3,
}) {
  final s = size * _ui;

  final base = TextStyle(
    fontSize: s,
    fontWeight: weight,
    color: color,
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
        {FontWeight weight = FontWeight.w700, Color color = _ink}) =>
    _font(size, weight: weight, color: color, height: 1.15);

TextStyle _txt(double size,
        {FontWeight weight = FontWeight.w400,
        Color color = _inkSoft,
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
                color: i == at ? _white : const Color(0xA6FFFFFF),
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
    const blank = ColoredBox(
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
              placeholder: (_, __) => const ColoredBox(color: _tile),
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
const Color _glassLight = Color(0xB3FFFFFF);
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
        foregroundPainter: _RimPainter(radius, dark),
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
  const _RimPainter(this.radius, this.dark);

  final BorderRadius radius;
  final bool dark;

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
          colors: dark
              ? const [Color(0x99FFFFFF), Color(0x1AFFFFFF), Color(0x59FFFFFF)]
              : const [Color(0xFFFFFFFF), Color(0x40FFFFFF), Color(0xCCFFFFFF)],
          stops: const [0, 0.5, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.dark != dark || old.radius != radius;
}

/// The strip behind the clock. Nothing at the top of the page, then
/// glass with the page's name in it once the list moves under it.
class _TopGlass extends StatelessWidget {
  const _TopGlass({required this.scroll, required this.title});

  final ScrollController scroll;
  final String title;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return AnimatedBuilder(
      animation: scroll,
      builder: (_, __) => IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(
              end: scroll.hasClients && scroll.offset > 40 ? 1 : 0),
          duration: const Duration(milliseconds: 200),
          // The glass thickens rather than fades. A blur inside an
          // opacity does not blur.
          builder: (_, t, __) => t == 0
              ? const SizedBox.shrink()
              : SizedBox(
                  height: top + 52,
                  child: _Glass(
                    radius: const BorderRadius.vertical(
                        bottom: Radius.circular(24)),
                    tint: _white.withOpacity(0.78 * t),
                    blur: 22 * t,
                    lift: t > 0.6,
                    padding: EdgeInsets.only(top: top),
                    child: Center(
                      child: Opacity(
                        opacity: t,
                        child: Text(title,
                            style: _title(18, weight: FontWeight.w800)),
                      ),
                    ),
                  ),
                ),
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

// ═══════════════════════════════════════════════════════════════
//  THE WIDGET
// ═══════════════════════════════════════════════════════════════

/// The listings someone has hearted.
///
/// Ids are stored, not whole listings: a price that changed or a
/// listing that was taken down must not be remembered wrongly on the
/// phone. The cost is a fetch per saved listing, which is why results
/// are held for the life of the page.
/// Takes no parameters: it opens listings and switches tabs in code.
class ZubiaSaved extends StatefulWidget {
  const ZubiaSaved({super.key, this.width, this.height});

  /// FlutterFlow fills these in from the canvas when "Width and Height"
  /// is switched on. They are not something to wire up, but the
  /// constructor has to accept them or saving fails with:
  /// Parameter "width" not found.
  final double? width;
  final double? height;

  @override
  State<ZubiaSaved> createState() => _ZubiaSavedState();
}

class _ZubiaSavedState extends State<ZubiaSaved> {
  final ScrollController _scroll = ScrollController();

  final Map<String, _Listing> _cache = {};

  /// Ids the server says are no longer listed. Only a real "not found"
  /// lands here: a dropped connection used to as well, and offline the
  /// page quietly emptied as though every place had been let.
  final Set<String> _gone = {};

  bool _loading = false;

  /// Set when some places could not be fetched this time.
  String? _error;

  /// The id list this page was last built for.
  String _loadedFor = '';

  /// A few live places for somebody who has saved nothing yet.
  List<_Listing> _ideas = const [];

  @override
  void initState() {
    super.initState();
    _SavedStore().addListener(_onSavedChanged);
    _SavedStore().load().then((_) => _refresh());
  }

  @override
  void dispose() {
    _SavedStore().removeListener(_onSavedChanged);
    _scroll.dispose();
    super.dispose();
  }

  void _onSavedChanged() {
    // Saving a listing from another page should show up here, but only
    // when the set of ids actually changed.
    if (_SavedStore().ids.join('|') != _loadedFor) _refresh();
  }

  void _openListing(String id) {
    ZubiaListing.openId = id;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ZubiaListing()),
    );
  }

  Future<void> _refresh() async {
    final ids = _SavedStore().ids;
    _loadedFor = ids.join('|');
    if (ids.isEmpty && _ideas.isEmpty) _loadIdeas();

    final missing = ids
        .where((id) => !_cache.containsKey(id) && !_gone.contains(id))
        .toList(growable: false);
    if (missing.isEmpty) {
      if (mounted) setState(() {});
      return;
    }

    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    // Together, not one after another: ten saved places were ten round
    // trips end to end.
    String? failed;
    await Future.wait(missing.map((id) async {
      try {
        final data = await _apiGet('/api/v1/listings/$id');
        // moveIn sits beside 'listing' in the response, not inside it.
        // Reading 'listing' alone lost the move-in cost on every card.
        final listing = (data['listing'] as Map<String, dynamic>?) ?? const {};
        _cache[id] = _Listing(<String, dynamic>{...data, ...listing});
      } on _ApiError catch (e) {
        if (e.notFound) {
          _gone.add(id);
        } else {
          failed = e.message;
        }
      }
    }));
    if (mounted) {
      setState(() {
        _loading = false;
        _error = failed;
      });
    }
  }

  Future<void> _loadIdeas() async {
    try {
      final data = await _apiGet('/api/v1/listings?type=rent&limit=4');
      if (!mounted) return;
      setState(() => _ideas = ((data['listings'] as List?) ?? const [])
          .map((j) => _Listing(j as Map<String, dynamic>))
          .toList(growable: false));
    } on _ApiError {
      // The empty state stands on its own without them.
    }
  }

  /// Saved listings, newest first, without any that have been taken
  /// down.
  List<_Listing> get _listings => _SavedStore()
      .ids
      .map((id) => _cache[id])
      .whereType<_Listing>()
      .toList(growable: false);

  double get _padH =>
      (MediaQuery.sizeOf(context).width * 0.045).clamp(16.0, 24.0);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    _ui = (mq.size.width / 390).clamp(0.86, 1.08);

    return MediaQuery(
      data: mq.copyWith(
        textScaler:
            mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark
            .copyWith(statusBarColor: Colors.transparent),
        child: Container(
          width: widget.width ?? mq.size.width,
          height: widget.height ?? mq.size.height,
          color: _tile,
          child: Scaffold(
            backgroundColor: _tile,
            body: Stack(
              children: [
                ListenableBuilder(
                  listenable: _SavedStore(),
                  builder: (context, _) => RefreshIndicator(
                    color: _brand,
                    onRefresh: () {
                      _cache.clear();
                      _gone.clear();
                      return _refresh();
                    },
                    child: ListView(
                      controller: _scroll,
                      physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics()),
                      padding: EdgeInsets.fromLTRB(_padH, mq.padding.top + 18,
                          _padH, mq.padding.bottom + _tabBarHeight + 34),
                      children: _SavedStore().ids.isEmpty
                          ? _emptyPage()
                          : _savedPage(),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: _TopGlass(scroll: _scroll, title: 'Saved'),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _tabBar(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _heading(String sub) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Saved', style: _title(32, weight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(sub, style: _txt(15, color: _mid)),
          ],
        ),
      );

  List<Widget> _savedPage() {
    final listings = _listings;
    final gone = _SavedStore().ids.where(_gone.contains).toList();
    final cardW = MediaQuery.sizeOf(context).width - _padH * 2;

    return [
      _heading(listings.isEmpty && _loading
          ? 'Fetching your places…'
          : listings.length == 1
              ? '1 place, kept on this phone'
              : '${listings.length} places, kept on this phone'),

      if (_error != null)
        _notice(Icons.cloud_off_rounded, _error!, 'Try again', _refresh),

      // Said, not hidden: a place you saved disappearing without a word
      // looks like the app lost it.
      if (gone.isNotEmpty)
        _notice(
          Icons.event_busy_rounded,
          gone.length == 1
              ? 'A place you saved is no longer listed.'
              : '${gone.length} places you saved are no longer listed.',
          'Remove',
          () async {
            for (final id in gone) {
              await _SavedStore().toggle(id);
            }
          },
        ),

      if (_loading && listings.isEmpty)
        for (var i = 0; i < _SavedStore().ids.length.clamp(1, 3); i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _Skeleton(cardW, cardW * 0.92, radius: 18),
          ),

      for (final l in listings)
        Padding(
          key: ValueKey(l.id),
          padding: const EdgeInsets.only(bottom: 16),
          child: _card(l),
        ),
    ];
  }

  Widget _notice(
          IconData icon, String text, String action, VoidCallback onTap) =>
      Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: _lift,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: _clay),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text,
                  style: _txt(14, color: _inkSoft, height: 1.4)),
            ),
            _Pressable(
              onTap: onTap,
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                child: Text(action,
                    style:
                        _txt(14, weight: FontWeight.w700, color: _brand)),
              ),
            ),
          ],
        ),
      );

  /// Nothing saved: what this page is for, then places to start from. A
  /// heart in the middle of a blank screen gave nobody a next step.
  List<Widget> _emptyPage() => [
        _heading('Your shortlist'),
        Container(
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
                decoration: const BoxDecoration(
                    color: _brandPale, shape: BoxShape.circle),
                child: const Icon(Icons.favorite_rounded,
                    size: 28, color: _brand),
              ),
              const SizedBox(height: 18),
              Text('Keep the ones you like',
                  textAlign: TextAlign.center,
                  style: _title(23, weight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text(
                'Tap the heart on any place and compare them here. No '
                'account needed.',
                textAlign: TextAlign.center,
                style: _txt(15, color: _mid, height: 1.5),
              ),
              const SizedBox(height: 22),
              _Pressable(
                scale: 0.98,
                onTap: () => ZubiaSearch.openTab(context, 0),
                child: Container(
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _brand,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Text('Find a place',
                      style: _txt(16,
                          weight: FontWeight.w700, color: _white)),
                ),
              ),
            ],
          ),
        ),
        if (_ideas.isNotEmpty) ...[
          const SizedBox(height: 30),
          Text('Places to start with',
              style: _title(23, weight: FontWeight.w900)),
          const SizedBox(height: 14),
          for (final l in _ideas)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _card(l),
            ),
        ],
      ];

  // --- One card ----------------------------------------------------------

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
                            color: saved ? _mint : _white,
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
                      style: _txt(14.5, color: _mid)),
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
    final plain = _txt(14.5, color: _inkSoft);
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

  // --- Tab bar -----------------------------------------------------------

  /// The same bar, line for line, on every tab page. There were two
  /// designs once, so the bar changed under your thumb as you moved
  /// between them. Only _activeTab differs.
  Widget _tabBar() => ListenableBuilder(
        listenable: _SavedStore(),
        builder: (context, __) => Padding(
          padding: EdgeInsets.fromLTRB(
              12, 0, 12, math.max(MediaQuery.of(context).padding.bottom, 12)),
          child: _Glass(
            radius: const BorderRadius.all(Radius.circular(_tabBarHeight / 2)),
            // Thicker than the other glass: photos of every brightness
            // slide under these words.
            tint: const Color(0xDEFFFFFF),
            blur: 26,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                _tab(Icons.search_rounded, Icons.search_rounded, 'Search', 0,
                    0),
                _tab(Icons.real_estate_agent_outlined, Icons.real_estate_agent,
                    'Agents', 3, 0),
                _tab(Icons.favorite_border_rounded, Icons.favorite_rounded,
                    'Saved', 1, _SavedStore().ids.length),
                _tab(Icons.person_outline_rounded, Icons.person_rounded,
                    'Profile', 2, 0),
              ],
            ),
          ),
        ),
      );

  Widget _tab(
    IconData icon,
    IconData activeIcon,
    String label,
    int index,
    int badge,
  ) {
    final active = index == _activeTab;
    final color = active ? _brand : _inkSoft;

    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        child: _Pressable(
          scale: 0.92,
          onTap: active
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  ZubiaSearch.openTab(context, index);
                },
          child: SizedBox(
            height: _tabBarHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 52,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: active ? _brandPale : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(active ? activeIcon : icon,
                          size: 22, color: color),
                    ),
                    if (badge > 0)
                      Positioned(
                        right: 4,
                        top: -3,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4.5, vertical: 1),
                          constraints: const BoxConstraints(minWidth: 17),
                          decoration: BoxDecoration(
                            color: _clay,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: _white, width: 1.5),
                          ),
                          alignment: Alignment.center,
                          child: Text(badge > 99 ? '99+' : '$badge',
                              style: _txt(9.5,
                                  weight: FontWeight.w700,
                                  color: _white,
                                  height: 1.2)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(label,
                    maxLines: 1,
                    style: _txt(11,
                        weight: active ? FontWeight.w700 : FontWeight.w500,
                        color: color,
                        height: 1.1)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  int get _activeTab => 1;
}
