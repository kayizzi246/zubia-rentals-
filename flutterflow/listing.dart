// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'dart:convert';

import 'package:google_fonts/google_fonts.dart';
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
//  in all four widgets - search, listing, saved and profile - because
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
//  TOKENS — identical in home, search, listing, saved and profile.
// ═══════════════════════════════════════════════════════════════
const Color _white = Color(0xFFFFFFFF);
const Color _ink = Color(0xFF10291F);
const Color _inkSoft = Color(0xFF26443A);
const Color _mid = Color(0xFF5C6B62);
const Color _light = Color(0xFF9BA8A0);
const Color _hairline = Color(0xFFE4EEE4);
const Color _tile = Color(0xFFF6FAF6);
const Color _brand = Color(0xFF1C771D);
const Color _brandDark = Color(0xFF124E13);
const Color _brandPale = Color(0xFFEDF7ED);

/// The action colour, and the point of this palette.
///
/// Green carries the brand: links, trust marks, the selected filter.
/// Amber carries one thing only - the button you are meant to press.
/// If it is amber it is an action; if it is not an action it is not
/// amber. That rule is worth more than the hue.
///
/// It takes ink text, never white: white on this amber measures
/// 3.19:1 and fails. Ink on it is 4.85:1.
const Color _action = Color(0xFFD97706);
/// Mint, for marks that sit on a dark photo overlay, where the brand
/// green is too close to the dark behind it to read.
const Color _mint = Color(0xFF9BD79C);
const Color _clay = Color(0xFFA8441F);
const Color _clayPale = Color(0xFFFBF1EC);
const Color _ember = Color(0xFFC0392B);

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
        {FontWeight weight = FontWeight.w700, Color color = _ink}) =>
    _font(size, weight: weight, color: color, height: 1.15);

TextStyle _txt(double size,
        {FontWeight weight = FontWeight.w400,
        Color color = _inkSoft,
        double height = 1.3}) =>
    _font(size, weight: weight, color: color, height: height);

BoxDecoration _liquid({
  Color? tint,
  bool onDark = false,
  double radius = 999,
  bool circle = false,
}) {
  final List<Color> fill;
  final Color rim;
  if (tint != null) {
    fill = [Color.lerp(tint, _white, 0.20)!, tint];
    rim = _white.withOpacity(0.40);
  } else if (onDark) {
    fill = [_white.withOpacity(0.30), _white.withOpacity(0.12)];
    rim = _white.withOpacity(0.42);
  } else {
    fill = const [_white, Color(0xFFF2F7F2)];
    rim = _ink.withOpacity(0.10);
  }
  return BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: fill,
    ),
    shape: circle ? BoxShape.circle : BoxShape.rectangle,
    borderRadius: circle ? null : BorderRadius.circular(radius),
    border: Border.all(color: rim, width: 1),
  );
}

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
            borderSide: const BorderSide(color: _hairline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _hairline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _brand, width: 1.5),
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
  String? get unitType => json['unitType'] as String?;
  String get description => json['description'] as String? ?? '';
  String get tenure => json['tenure'] as String? ?? '';
  String get sellerType => json['sellerType'] as String? ?? 'owner';
  String? get sellerName => json['sellerName'] as String?;
  String? get sellerPhone => json['sellerPhone'] as String?;

  /// The unit in words, from the server. Never the raw code: writing
  /// it out here is what produced "bq" on the page where the website
  /// says "Boys' quarters".
  String? get unitLabel => json['unitLabel'] as String?;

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

  String get priceLabel => 'UGX ${_shortUgx(priceUGX)}${isRent ? '/month' : ''}';

  String get facts {
    if (isRent) {
      final parts = <String>[
        if (unitLabel != null) unitLabel!,
        if (selfContained == true) 'Self-contained',
      ];
      if (parts.isEmpty && bedrooms != null) parts.add('$bedrooms bd');
      return parts.join(' · ');
    }
    return <String>[
      if (bedrooms != null) '$bedrooms bds',
      if (bathrooms != null) '$bathrooms ba',
      '$sizeDecimals decimals',
      type == 'land' ? 'Land for sale' : 'For sale',
    ].join(' · ');
  }

  String get tenureLabel => switch (tenure) {
        'mailo' => 'Mailo',
        'freehold' => 'Freehold',
        'leasehold' => 'Leasehold',
        'kibanja' => 'Kibanja',
        'condominium' => 'Condominium',
        _ => tenure,
      };

  String get sellerLabel {
    final who = switch (sellerType) {
      'broker' => 'Broker',
      'agency' => 'Agency',
      'developer' => 'Developer',
      _ => isRent ? 'Landlord' : 'Owner',
    };
    return sellerName == null ? who : '$who — $sellerName';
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
  const ZubiaListing({
    super.key,
    this.width,
    this.height,
    this.listingId,
  });

  /*
    A listing id set from the FlutterFlow canvas.

    Add it in the custom widget's Parameters panel as listingId, type
    String, not required. Then a page can show one particular listing
    without any code - which is the only way to preview this screen in
    Test Mode, where nothing has navigated here and so nothing has set
    openId.

    It takes priority over openId when both are present: a parameter is
    an explicit instruction on this instance, where the static is
    whatever the last navigation happened to leave behind.
  */
  final String? listingId;

  /// Which listing to show, e.g. "zb-046".
  ///
  /// Set it, then navigate:
  ///
  ///     ZubiaListing.openId = listing.id;
  ///     Navigator.of(context).push(
  ///       MaterialPageRoute(builder: (_) => const ZubiaListing()),
  ///     );
  static String openId = '';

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
  _Listing? _listing;
  String? _error;
  bool _loading = true;

  /// True when this page was opened without a listing id. A different
  /// thing from an error, and it needs different words.
  bool _noListing = false;

  int _photo = 0;

  /// The warning the server writes, shown on every rental in every
  /// client, so nobody pays a "viewing fee" without having been told
  /// what that usually means.
  String _viewingFeeWarning = '';

  @override
  void initState() {
    super.initState();
    _SavedStore().load();
    _load();
  }

  Future<void> _load() async {
    /*
      No id, no request.

      ZubiaListing.openId is set by whoever navigates here. When this
      page is opened on its own - previewing it in FlutterFlow's Test
      Mode, or a navigation that forgot to set it - the id is empty and
      the URL became "/api/v1/listings/" with a trailing slash. Next
      answers that with a 308 redirect to the collection, and a
      redirect response has to pass the CORS check itself; that one
      carries no headers, so in a browser the whole request died and
      the screen said "Can't reach Zubia. Check your connection."

      Which was a lie, and an expensive one: it sends you to look at
      the network, the deployment and the API - none of which were
      wrong - when the real answer is that no listing was chosen.

      So this returns early, and the page says that instead.
    */
    final id = (widget.listingId?.trim().isNotEmpty == true
            ? widget.listingId!
            : ZubiaListing.openId)
        .trim();
    if (id.isEmpty) {
      setState(() {
        _noListing = true;
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _noListing = false;
    });

    try {
      final data = await _apiGet('/api/v1/listings/$id');

      /*
        The response is not one object. The listing's own fields are
        under 'listing', and moveIn, typicalRent and safety are its
        siblings at the top level.

        Reading only data['listing'] threw all three away, silently.
        The effect was that the move-in panel never rendered on any
        listing - the cash-to-move-in figure, which is the number
        Ugandan renters actually decide on, and the only reason the
        server computes a breakdown with notes and warnings at all.
        The search card showed it and the page it opened did not.

        Merged with the listing's own fields last, so if a name ever
        appears in both places the listing's value is the one used.
      */
      final listing = (data['listing'] as Map<String, dynamic>?) ?? const {};
      final json = <String, dynamic>{...data, ...listing};
      if (!mounted) return;
      setState(() {
        _listing = _Listing(json);
        _loading = false;
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
      return;
    }

    // Nothing waits on this: the warning simply appears a moment later.
    try {
      final meta = await _apiGet('/api/v1/meta');
      if (!mounted) return;
      setState(() =>
          _viewingFeeWarning = meta['viewingFeeWarning'] as String? ?? '');
    } on _ApiError {
      // Fine.
    }
  }

  /// Whether "Facts & features" is showing all of them.
  bool _allFacts = false;

  double get _padH =>
      (MediaQuery.sizeOf(context).width * 0.04).clamp(14.0, 22.0);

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
        // The gallery runs under the status bar, so the clock and
        // battery need to be light over it.
        value: SystemUiOverlayStyle.light
            .copyWith(statusBarColor: Colors.transparent),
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
        _Skeleton(w, mq.size.height * 0.42, radius: 0),
        Padding(
          padding: EdgeInsets.fromLTRB(_padH, 20, _padH, 0),
          child: const Column(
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
                      decoration: const BoxDecoration(
                          color: _brandPale, shape: BoxShape.circle),
                      child: const Icon(Icons.home_outlined,
                          size: 32, color: _brand),
                    ),
                    const SizedBox(height: 16),
                    Text('No listing chosen', style: _title(19)),
                    const SizedBox(height: 8),
                    Text(
                      'This page shows one place. Open it from Search, or '
                      'set the listingId parameter on this widget in '
                      'FlutterFlow to preview one.',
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
                        decoration: _liquid(tint: _action, radius: 23),
                        child: Text('Go to Search',
                            style: _txt(15,
                                weight: FontWeight.w700, color: _ink)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: _padH,
              top: 8,
              child: _circle(Icons.arrow_back_rounded,
                  onDark: false, onTap: () => Navigator.of(context).maybePop()),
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
                      decoration: const BoxDecoration(
                          color: _clayPale, shape: BoxShape.circle),
                      child: const Icon(Icons.cloud_off_rounded,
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
                        decoration: _liquid(tint: _action, radius: 23),
                        child: Text('Try again',
                            style: _txt(15,
                                weight: FontWeight.w700, color: _ink)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: _padH,
              top: 8,
              child: _circle(Icons.arrow_back_rounded,
                  onDark: false, onTap: () => Navigator.of(context).maybePop()),
            ),
          ],
        ),
      );

  /*
    The page, in the shape every property app has settled on.

    Photos run edge to edge under the status bar, and the white sheet
    of words is pulled up over the bottom of them with a grabber on
    it. That overlap is the whole reason the page reads as "a place,
    and here are its details" rather than "a picture, then a form": it
    says the sheet can be dragged before anyone has touched it.

    Below the header the page is a stack of white panels on a tint,
    one subject each - what it costs, what it has, what the owner says
    - because a single unbroken column of facts is the thing people
    scroll past without reading.

    The two buttons at the bottom never scroll away. Deciding to call
    happens anywhere on the page, not at the end of it.
  */
  Widget _content(MediaQueryData mq) {
    final l = _listing!;

    return Stack(
      children: [
        CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _gallery(mq)),

            SliverToBoxAdapter(
              child: Transform.translate(
                offset: const Offset(0, -18),
                child: Container(
                  decoration: const BoxDecoration(
                    color: _white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  padding: EdgeInsets.fromLTRB(_padH, 10, _padH, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: _hairline,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      /*
                        The listing's own name, above the price.

                        It is the only place it appears. It used to be
                        glued onto the front of the address line, which
                        on a rental printed "Boys' quarters, Munyonyo,
                        Munyonyo, Kampala" - the title already carries
                        the area, so the line said the area twice and
                        the unit type that the row below it was already
                        showing.

                        Above the price rather than below it because
                        for a house for sale it is the only descriptive
                        thing on the page until "What's special", and
                        it reads as the heading it is.
                      */
                      Text(
                        l.titleText,
                        style:
                            _txt(14.5, weight: FontWeight.w600, color: _mid),
                      ),
                      const SizedBox(height: 4),
                      Text(l.priceLabel,
                          style: _title(30, weight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      _statRow(l),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Icon(Icons.place_outlined,
                                size: 16, color: _mid),
                          ),
                          const SizedBox(width: 6),
                          /*
                            Where it is, and how old it is, on one
                            wrapping line.

                            The age sat beside the price before and was
                            cut off mid-word - "Listed 36 day..." - on
                            any phone, because a 30px price and a
                            sentence cannot share one row. Here it has
                            the width to finish, and wraps rather than
                            truncating if it runs out.
                          */
                          Expanded(
                            child: Text(
                              l.listedAgo == null
                                  ? '${l.area}, ${l.district}'
                                  : '${l.area}, ${l.district}  ·  ${l.listedAgo}',
                              style: _txt(14.5, color: _mid, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                  _padH, 0, _padH, mq.padding.bottom + 108),
              sliver: SliverList.list(
                children: [
                  if (l.moveInTotal != null) ...[
                    _moveInPanel(l),
                    const SizedBox(height: 12),
                  ],

                  _panel(
                    title: 'Facts & features',
                    child: _facts(l),
                  ),

                  if (l.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _panel(
                      title: "What's special",
                      child: Text(l.description,
                          style: _txt(14.5, color: _inkSoft, height: 1.6)),
                    ),
                  ],

                  const SizedBox(height: 12),
                  _panel(
                    title: 'Listed by',
                    child: Text(l.sellerLabel,
                        style: _txt(15, weight: FontWeight.w600, color: _ink)),
                  ),

                  if (l.safety.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _panel(
                      title: 'Before you pay anything',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < l.safety.length; i++) ...[
                            if (i > 0) const SizedBox(height: 12),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Icon(Icons.check_circle_outline,
                                      size: 18, color: _brand),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(l.safety[i],
                                      style: _txt(14,
                                          color: _inkSoft, height: 1.5)),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  if (l.isRent && _viewingFeeWarning.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: _clayPale,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline_rounded,
                              size: 19, color: _clay),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Text(_viewingFeeWarning,
                                style:
                                    _txt(13, color: _inkSoft, height: 1.5)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),

        /*
          The controls over the photos.

          Grouped into one translucent capsule on the right rather than
          left floating separately: over a photo, several loose circles
          read as clutter, and whatever is behind them decides whether
          each one is legible on its own.
        */
        Positioned(
          left: _padH,
          right: _padH,
          top: mq.padding.top + 8,
          child: Row(
            children: [
              _circle(Icons.arrow_back_rounded,
                  onDark: true, onTap: () => Navigator.of(context).maybePop()),
              const Spacer(),
              Container(
                decoration: _liquid(radius: 22, onDark: true),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListenableBuilder(
                      listenable: _SavedStore(),
                      builder: (_, __) {
                        final saved = _SavedStore().isSaved(l.id);
                        return _barIcon(
                          saved
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          colour: saved ? _mint : _white,
                          onTap: () => _SavedStore().toggle(l.id),
                        );
                      },
                    ),
                    _barIcon(
                      Icons.ios_share_rounded,
                      onTap: () => SharePlus.instance.share(
                        ShareParams(
                          uri: Uri.parse(_apiBase)
                              .resolve('/listing/${l.id}'),
                          subject: l.titleText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _actionBar(l, mq),
        ),
      ],
    );
  }

  /// Beds, baths and plot size as icons, the way the facts line is set
  /// on every listing anywhere. Only what this listing actually has:
  /// land has no bedrooms, and "0 beds" is a lie, not a fact.
  Widget _statRow(_Listing l) {
    final stats = <(IconData, String)>[
      // No unitLabel here. Facts & features opens with it a few
      // hundred pixels below, and the title above already names it -
      // it was on screen three times.
      if (l.bedrooms != null)
        (Icons.bed_outlined, '${l.bedrooms} ${l.bedrooms == 1 ? 'bed' : 'beds'}'),
      if (l.bathrooms != null)
        (Icons.shower_outlined,
            '${l.bathrooms} ${l.bathrooms == 1 ? 'bath' : 'baths'}'),
      if (l.sizeDecimals > 0)
        (Icons.straighten_rounded, '${l.sizeDecimals} decimals'),
    ];
    if (stats.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 18,
      runSpacing: 8,
      children: [
        for (final (icon, label) in stats)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: _ink),
              const SizedBox(width: 6),
              Text(label,
                  style: _txt(14.5, weight: FontWeight.w600, color: _ink)),
            ],
          ),
      ],
    );
  }

  /// A white panel with a heading. One subject each.
  Widget _panel({required String title, required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: _title(19, weight: FontWeight.w800)),
            const SizedBox(height: 14),
            child,
          ],
        ),
      );

  Widget _barIcon(IconData icon,
          {required VoidCallback onTap, Color colour = _white}) =>
      _Pressable(
        scale: 0.88,
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 20, color: colour),
        ),
      );

  Widget _circle(
    IconData icon, {
    required bool onDark,
    required VoidCallback onTap,
    Color? colour,
  }) =>
      _Pressable(
        scale: 0.88,
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: _liquid(circle: true, onDark: onDark),
          child: Icon(icon,
              size: 19, color: colour ?? (onDark ? _white : _ink)),
        ),
      );

  // --- Gallery -----------------------------------------------------------

  Widget _gallery(MediaQueryData mq) {
    final photos = _listing!.photos;
    final height = mq.size.height * 0.42;

    if (photos.isEmpty) {
      return SizedBox(
        height: height,
        child: const ColoredBox(
          color: _tile,
          child: Center(
            child: Icon(Icons.image_not_supported_outlined,
                color: _light, size: 34),
          ),
        ),
      );
    }

    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            itemCount: photos.length,
            onPageChanged: (i) => setState(() => _photo = i),
            itemBuilder: (_, i) => CachedNetworkImage(
              imageUrl: photos[i],
              fit: BoxFit.cover,
              placeholder: (_, __) => const ColoredBox(color: _tile),
              errorWidget: (_, __, ___) => const ColoredBox(color: _tile),
            ),
          ),

          // A scrim under the top controls, so a white chevron does not
          // vanish against a bright sky.
          IgnorePointer(
            child: Align(
              alignment: Alignment.topCenter,
              child: FractionallySizedBox(
                heightFactor: 0.32,
                widthFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        _ink.withOpacity(0.38),
                        _ink.withOpacity(0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          if (photos.length > 1)
            Positioned(
              bottom: 14,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < photos.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: _ease,
                      width: i == _photo ? 18 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: i == _photo
                            ? _white
                            : _white.withOpacity(0.55),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // --- Move-in -----------------------------------------------------------

  /// The lump sum, broken down. The number that decides whether a
  /// viewing is worth the trip across town.
  Widget _moveInPanel(_Listing l) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _brandPale,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(
                      color: _white, shape: BoxShape.circle),
                  child: const Icon(Icons.account_balance_wallet_outlined,
                      size: 16, color: _brand),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l.moveInAssumed
                        ? 'To move in you would usually need'
                        : 'To move in you need',
                    style:
                        _txt(13, weight: FontWeight.w600, color: _inkSoft),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(_fullUgx(l.moveInTotal!),
                style: _title(25, weight: FontWeight.w800, color: _brandDark)),

            // Said once, under the number, in the same words the
            // website uses. Not buried at the bottom of the panel:
            // somebody who reads only the big figure has to see it.
            if (l.moveInAssumed) ...[
              const SizedBox(height: 6),
              Text(
                'This listing did not state its terms. That is the usual '
                'advance and deposit for Kampala, not a quote - ask the '
                'landlord what they actually want.',
                style: _txt(12.5, color: _inkSoft, height: 1.45),
              ),
            ],

            if (l.moveInLines.isNotEmpty) ...[
              const SizedBox(height: 14),
              for (final line in l.moveInLines) _moveInLine(line),
            ],

            for (final w in l.moveInWarnings) ...[
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(Icons.warning_amber_rounded,
                        size: 16, color: _clay),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(w,
                        style: _txt(12.5, color: _clay, height: 1.45)),
                  ),
                ],
              ),
            ],
          ],
        ),
      );

  Widget _moveInLine(Map<String, dynamic> line) {
    final months = (line['months'] as num?)?.toInt() ?? 0;
    final amount = (line['amountUGX'] as num?)?.toInt() ?? 0;
    final note = line['note'] as String?;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  months > 0
                      ? '${line['label']} · $months ${months == 1 ? 'month' : 'months'}'
                      : '${line['label'] ?? ''}',
                  style: _txt(13.5, weight: FontWeight.w600, color: _ink),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                amount > 0 ? _fullUgx(amount) : 'Nothing',
                style: _txt(13.5,
                    weight: FontWeight.w600,
                    color: amount > 0 ? _ink : _brand),
              ),
            ],
          ),
          if (note != null && note.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(note, style: _txt(12, color: _mid, height: 1.4)),
          ],
        ],
      ),
    );
  }

  // --- Facts -------------------------------------------------------------

  /*
    Facts & features, as a two-column grid of icon and word.

    This was a stack of label-and-value rows - "Tenure ... Mailo" -
    which is how a spreadsheet lists facts, not how anyone reads one.
    An icon beside each is scannable at arm's length, and the grid
    fits twice as many in the same height.

    Six are shown and the rest are behind "Show more", because the
    list runs to eleven on a well-filled rental and nobody needs the
    water source before they know the rent.

    Only facts the server actually sent. A missing field is left out
    rather than printed as "No" - "no kitchen" and "nobody said"
    are different things, and guessing between them on a listing
    someone will travel across Kampala for is not a small matter.
  */
  Widget _facts(_Listing l) {
    final items = <(IconData, String)>[
      if (l.unitLabel != null) (Icons.home_outlined, l.unitLabel!),
      if (l.bedrooms != null)
        (Icons.bed_outlined, '${l.bedrooms} ${l.bedrooms == 1 ? 'bedroom' : 'bedrooms'}'),
      if (l.selfContained == true)
        (Icons.shower_outlined, 'Self-contained')
      else if (l.selfContained == false)
        (Icons.shower_outlined, 'Shared bathroom'),
      if (l.ownKitchen == true) (Icons.countertops_outlined, 'Own kitchen'),
      if (l.sizeDecimals > 0)
        (Icons.straighten_rounded, '${l.sizeDecimals} decimals'),
      if (l.tenure.isNotEmpty)
        (Icons.description_outlined, '${l.tenureLabel} tenure'),
      (
        l.titleChecked
            ? Icons.verified_outlined
            : Icons.pending_outlined,
        l.titleChecked ? 'Title checked' : 'Title not checked yet',
      ),
      if (l.waterLabel != null) (Icons.water_drop_outlined, l.waterLabel!),
      if (l.powerLabel != null) (Icons.bolt_outlined, l.powerLabel!),
      if (l.fenced == true) (Icons.fence_outlined, 'Fenced compound'),
    ];

    const shown = 6;
    final visible =
        _allFacts || items.length <= shown ? items : items.take(shown).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, c) {
            // Two columns, with the gutter taken out before the split
            // rather than after it - otherwise the right column
            // overflows by exactly the gutter on a narrow phone.
            const gutter = 14.0;
            final colW = (c.maxWidth - gutter) / 2;
            return Wrap(
              spacing: gutter,
              runSpacing: 16,
              children: [
                for (final (icon, label) in visible)
                  SizedBox(
                    width: colW,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, size: 20, color: _ink),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(label,
                              style: _txt(14.5,
                                  color: _inkSoft, height: 1.35)),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        if (items.length > shown) ...[
          const SizedBox(height: 16),
          _Pressable(
            scale: 0.97,
            onTap: () => setState(() => _allFacts = !_allFacts),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_allFacts ? 'Show less' : 'Show more',
                    style:
                        _txt(15, weight: FontWeight.w700, color: _brand)),
                const SizedBox(width: 2),
                Icon(
                  _allFacts
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_right_rounded,
                  size: 20,
                  color: _brand,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /*
    The two things to do about a place, always on screen.

    Solid, not frosted. The glass bar floated over the words and the
    words showed through it, which on a photo-heavy page meant the
    buttons were legible or not depending on what happened to be
    scrolling underneath them. A flat white bar with a hairline above
    it is always readable, and it is also what the website's listing
    page does.

    "Call" only appears when the listing actually carries a number.
    A call button that opens the dialler with nothing in it is the
    kind of dead end that teaches somebody the app does not work.

    The bar is padded by the device's own bottom inset, so on a phone
    with a home indicator the buttons sit above it rather than under
    it.
  */
  Widget _actionBar(_Listing l, MediaQueryData mq) {
    final phone = l.sellerPhone?.trim();
    final canCall = phone != null && phone.isNotEmpty;

    return Container(
      decoration: const BoxDecoration(
        color: _white,
        border: Border(top: BorderSide(color: _hairline)),
      ),
      padding: EdgeInsets.fromLTRB(_padH, 12, _padH, mq.padding.bottom + 12),
      child: Row(
        children: [
          Expanded(
            child: _barButton(
              label: l.isRent ? 'Request a viewing' : 'Enquire',
              filled: true,
              onTap: () => _openEnquiry(l),
            ),
          ),
          if (canCall) ...[
            const SizedBox(width: 10),
            Expanded(
              child: _barButton(
                label: 'Call',
                filled: false,
                onTap: () => _call(phone),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _barButton({
    required String label,
    required bool filled,
    required VoidCallback onTap,
  }) =>
      _Pressable(
        scale: 0.98,
        onTap: onTap,
        child: Container(
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled ? _brand : _white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _brand, width: filled ? 0 : 1.5),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _txt(15.5,
                weight: FontWeight.w700, color: filled ? _white : _brand),
          ),
        ),
      );

  /*
    Open the dialler with the number in it.

    It does not place the call: tel: fills the dialler and the person
    presses the green button themselves, which is the only behaviour
    the platforms allow and the only one anybody would want.

    The number is normalised to +256 first. The server stores them as
    "256772000046", and a tel: with no plus is dialled as a local
    number - which works in Kampala and fails for anybody roaming.
  */
  Future<void> _call(String raw) async {
    final digits = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    final e164 = digits.startsWith('+')
        ? digits
        : digits.startsWith('0')
            ? '+256${digits.substring(1)}'
            : '+$digits';

    final uri = Uri.parse('tel:$e164');
    final opened = await launchUrl(uri);
    if (opened || !mounted) return;

    // No dialler - a tablet, or an emulator. Hand over the number
    // instead of failing silently.
    await Clipboard.setData(ClipboardData(text: e164));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _ink,
        content: Text('No dialler here. Number copied: $e164',
            style: _txt(14, color: _white)),
      ),
    );
  }

  Future<void> _openEnquiry(_Listing l) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _EnquirySheet(listing: l),
      );
}

/// The enquiry form.
///
/// Lands in the admin dashboard's inbox: the same inbox the website's
/// contact form writes to.
class _EnquirySheet extends StatefulWidget {
  const _EnquirySheet({required this.listing});

  final _Listing listing;

  @override
  State<_EnquirySheet> createState() => _EnquirySheetState();
}

class _EnquirySheetState extends State<_EnquirySheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  late final _message = TextEditingController(
    text: 'Hello, is "${widget.listing.titleText}" still available?',
  );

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
          backgroundColor: _ink,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Text('Sent. They will call or WhatsApp you.',
              style: _txt(13.5, color: _white)),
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

    return Padding(
      // Lifts the sheet above the keyboard, or the send button sits
      // under it and cannot be reached.
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                decoration: BoxDecoration(
                  color: _hairline,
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
                      Text('Enquire', style: _title(21)),
                      const SizedBox(height: 4),
                      Text(
                        'Your name and number go to whoever listed this '
                        'place, and nowhere else.',
                        style: _txt(13, color: _mid, height: 1.45),
                      ),
                      const SizedBox(height: 18),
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
                        maxLines: 4,
                        validator: _validateMessage,
                      ),
                      if (_sendError != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                size: 16, color: _ember),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(_sendError!,
                                  style: _txt(12.5,
                                      color: _ember, height: 1.4)),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 20),
                      _Pressable(
                        scale: 0.98,
                        onTap: _sending ? null : _send,
                        child: Container(
                          height: 52,
                          width: double.infinity,
                          alignment: Alignment.center,
                          decoration: _liquid(tint: _action, radius: 26),
                          child: _sending
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: _ink),
                                )
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.send_rounded,
                                        size: 18, color: _ink),
                                    const SizedBox(width: 8),
                                    Text('Send enquiry',
                                        style: _txt(15,
                                            weight: FontWeight.w700,
                                            color: _ink)),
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
