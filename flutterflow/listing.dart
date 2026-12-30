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
import 'package:flutter/gestures.dart' show PointerDeviceKind;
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

  String? get mapUrl {
    final lat = (json['lat'] as num?)?.toDouble() ?? 0;
    final lng = (json['lng'] as num?)?.toDouble() ?? 0;
    if (lat == 0 && lng == 0) return null;
    return 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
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

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      _past.value = _scroll.offset > _photoHeight - 120;
    });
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
      if (mounted) setState(() => _similar = all.take(6).toList());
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
                  : SystemUiOverlayStyle.dark)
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
                          color: _brand,
                          borderRadius: BorderRadius.circular(23),
                        ),
                        child: Text('Go to Search',
                            style: _txt(15,
                                weight: FontWeight.w700, color: _white)),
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
                  label: 'Back',
                  solid: true,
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
                        decoration: BoxDecoration(
                          color: _brand,
                          borderRadius: BorderRadius.circular(23),
                        ),
                        child: Text('Try again',
                            style: _txt(15,
                                weight: FontWeight.w700, color: _white)),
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
                  label: 'Back',
                  solid: true,
                  onTap: () => Navigator.of(context).maybePop()),
            ),
          ],
        ),
      );

  /*
    Photos to the top edge, a white sheet lifted over them, then one
    white panel per subject, and two buttons that never scroll away.
  */
  Widget _content(MediaQueryData mq) {
    final l = _listing!;
    const gap = SizedBox(height: 14);

    return Stack(
      children: [
        CustomScrollView(
          controller: _scroll,
          physics: const BouncingScrollPhysics(),
          slivers: [
            // One sliver for the photos and the sheet over them. As two,
            // the photos painted last and covered the sheet's rounded
            // top and its grabber.
            SliverToBoxAdapter(
              child: Stack(
                children: [
                  _gallery(mq),
                  Padding(
                    padding: EdgeInsets.only(top: _photoHeight - 26),
                    child: _headline(l),
                  ),
                ],
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(_padH, 14, _padH, 0),
              sliver: SliverList.list(
                children: [
                  if (_factsFor(l).isNotEmpty) ...[_keyFacts(l), gap],
                  if (l.isRent) ...[
                    if (l.moveInTotal != null) ...[_moveInPanel(l), gap],
                    if (l.rentLow != null && l.rentHigh != null) ...[
                      _fairRent(l),
                      gap,
                    ],
                  ] else ...[
                    _titlePanel(l),
                    gap,
                  ],
                  if (l.description.trim().isNotEmpty) ...[
                    _panel(
                      title: 'About this place',
                      child: Text(l.description,
                          style: _txt(15, color: _inkSoft, height: 1.6)),
                    ),
                    gap,
                  ],
                  if (l.mapUrl != null) ...[_location(l), gap],
                  _seller(l),
                  if (l.safety.isNotEmpty) ...[gap, _safety(l)],
                ],
              ),
            ),
            if (_similar.isNotEmpty) SliverToBoxAdapter(child: _similarRow()),
            SliverToBoxAdapter(
                child: SizedBox(height: mq.padding.bottom + 104)),
          ],
        ),
        Positioned(left: 0, right: 0, top: 0, child: _topBar(l, mq)),
        Positioned(left: 0, right: 0, bottom: 0, child: _actionBar(l, mq)),
      ],
    );
  }

  Widget _headline(_Listing l) => Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: EdgeInsets.fromLTRB(_padH, 10, _padH, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFD3DDD4),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _pill(
                    l.isRent
                        ? 'For rent'
                        : l.type == 'land'
                            ? 'Land for sale'
                            : 'For sale',
                    _brandPale,
                    _brand),
                if (l.listedAgo != null) _pill(l.listedAgo!, _tile, _mid),
              ],
            ),
            const SizedBox(height: 12),
            Text(l.priceLabel, style: _title(34, weight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text(l.address, style: _txt(15.5, color: _inkSoft, height: 1.4)),
          ],
        ),
      );

  Widget _pill(String label, Color fill, Color ink) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(label,
            style: _txt(12, weight: FontWeight.w700, color: ink)),
      );

  /// Clear over the photos, solid white with the price in it below.
  Widget _topBar(_Listing l, MediaQueryData mq) => ValueListenableBuilder<bool>(
        valueListenable: _past,
        builder: (_, past, __) => AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding:
              EdgeInsets.fromLTRB(_padH, mq.padding.top + 8, _padH, 8),
          decoration: BoxDecoration(
            color: past ? _white : _white.withOpacity(0),
            border: Border(
                bottom: BorderSide(
                    color: past ? _hairline : _hairline.withOpacity(0))),
          ),
          child: Row(
            children: [
              _circle(Icons.arrow_back_rounded,
                  label: 'Back',
                  solid: past,
                  onTap: () => Navigator.of(context).maybePop()),
              Expanded(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: past ? 1 : 0,
                  child: Text(l.priceLabel,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _title(18, weight: FontWeight.w800)),
                ),
              ),
              ListenableBuilder(
                listenable: _SavedStore(),
                builder: (_, __) {
                  final saved = _SavedStore().isSaved(l.id);
                  return _circle(
                    saved
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    label: saved ? 'Remove from saved' : 'Save',
                    solid: past,
                    colour: saved ? (past ? _clay : _mint) : null,
                    onTap: () => _SavedStore().toggle(l.id),
                  );
                },
              ),
              const SizedBox(width: 8),
              _circle(
                Icons.ios_share_rounded,
                label: 'Share',
                solid: past,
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
              color: ok ? _brand : _clayPale,
              shape: BoxShape.circle,
            ),
            child: Icon(
                ok ? Icons.verified_outlined : Icons.warning_amber_rounded,
                size: 24,
                color: ok ? _white : _clay),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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

  /// Hands over to the phone's own map: a second map inside the page
  /// would be another package and another screen of tiles to pay for.
  Widget _location(_Listing l) => _Pressable(
        scale: 0.99,
        onTap: () => _launch(Uri.parse(l.mapUrl!)),
        child: _box(
          Row(
            children: [
              _roundIcon(Icons.map_outlined),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${l.area}, ${l.district}', style: _title(16.5)),
                    const SizedBox(height: 3),
                    Text('Open the map (approximate)',
                        style: _txt(13.5, color: _mid, height: 1.4)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _light),
            ],
          ),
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
                const BoxDecoration(color: _brand, shape: BoxShape.circle),
            child: Text(name.isEmpty ? 'Z' : name[0].toUpperCase(),
                style: _title(20, color: _white)),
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
          if (agent) const Icon(Icons.chevron_right_rounded, color: _light),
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
                    const Padding(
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

  /// Somewhere to go next. The page used to end at the safety notes,
  /// and a place that is nearly right is when people want another.
  Widget _similarRow() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(_padH, 30, _padH, 14),
            child: Text('Similar places',
                style: _title(21, weight: FontWeight.w800)),
          ),
          SizedBox(
            height: 250 * _ui.clamp(1.0, 1.08) + 6,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(_padH, 0, _padH, 18),
                itemCount: _similar.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, i) => _similarCard(_similar[i]),
              ),
            ),
          ),
        ],
      );

  Widget _similarCard(_Listing l) => _Pressable(
        scale: 0.98,
        onTap: () {
          ZubiaListing.openId = l.id;
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ZubiaListing()),
          );
        },
        child: Container(
          width: 236,
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: _lift,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: l.photos.isEmpty
                      ? const ColoredBox(color: _hairline)
                      : CachedNetworkImage(
                          imageUrl: l.photos.first,
                          fit: BoxFit.cover,
                          memCacheWidth: 600,
                          placeholder: (_, __) =>
                              const ColoredBox(color: _hairline),
                          errorWidget: (_, __, ___) =>
                              const ColoredBox(color: _hairline),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.priceLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _title(18, weight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(l.facts,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(13.5, color: _inkSoft)),
                    const SizedBox(height: 2),
                    Text('${l.area}, ${l.district}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(13.5, color: _mid)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  /*
    Everything measurable about a place, once, in the same order and
    words as the website.

    This replaces a line of beds and baths and a grid of up to ten more
    facts, which between them said the bedroom count twice and the plot
    size twice.

    Only facts the server actually sent. A missing field is left out
    rather than printed as "No" - "no kitchen" and "nobody said" are
    different things.
  */
  List<(IconData, String, String)> _factsFor(_Listing l) => [
        if (l.isRent) ...[
          if (l.unitLabel != null)
            (Icons.meeting_room_outlined, l.unitLabel!, 'Room type'),
          if (l.bathroomLabel != null)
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
          if (l.bedrooms != null)
            (Icons.bed_outlined, '${l.bedrooms}', 'Bedrooms'),
          if (l.bathrooms != null)
            (Icons.bathtub_outlined, '${l.bathrooms}', 'Bathrooms'),
          if (l.sizeDecimals > 0) ...[
            if (l.sizeDecimals < 100)
              (Icons.straighten_rounded, '${l.sizeDecimals}', 'Decimals')
            else
              (
                Icons.straighten_rounded,
                (l.sizeDecimals / 100)
                    .toStringAsFixed(2)
                    .replaceFirst(RegExp(r'\.?0+$'), ''),
                l.sizeDecimals == 100 ? 'Acre' : 'Acres',
              ),
            // How land is compared. Not on a house, where most of the
            // price is the building.
            if (l.type == 'land')
              (
                Icons.calculate_outlined,
                'UGX ${_shortUgx((l.priceUGX / l.sizeDecimals).round())}',
                'Per decimal',
              ),
          ],
          if (l.tenure.isNotEmpty)
            (Icons.description_outlined, l.tenureLabel, 'Tenure'),
        ],
        if (l.fenced != null)
          (Icons.fence_outlined, l.fenced! ? 'Fenced' : 'Open', 'Compound'),
      ];

  Widget _keyFacts(_Listing l) => _box(
        LayoutBuilder(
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
                          decoration: const BoxDecoration(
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
          borderRadius: BorderRadius.circular(20),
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

  /// A white panel. One subject each.
  Widget _box(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(20),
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

  Widget _roundIcon(IconData icon) => Container(
        width: 46,
        height: 46,
        decoration:
            const BoxDecoration(color: _brandPale, shape: BoxShape.circle),
        child: Icon(icon, size: 22, color: _brand),
      );

  /// A round control. Dark glass over a photo, which reads on a bright
  /// sky and a dark room alike; a pale disc on the white bar.
  Widget _circle(
    IconData icon, {
    required String label,
    required bool solid,
    required VoidCallback onTap,
    Color? colour,
  }) =>
      Semantics(
        button: true,
        label: label,
        child: _Pressable(
          scale: 0.88,
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: solid ? _tile : const Color(0x73101F18),
              shape: BoxShape.circle,
            ),
            child: Icon(icon,
                size: 21, color: colour ?? (solid ? _ink : _white)),
          ),
        ),
      );

  // --- Gallery -----------------------------------------------------------

  Widget _gallery(MediaQueryData mq) {
    final photos = _listing!.photos;
    if (photos.isEmpty) {
      return SizedBox(
        height: _photoHeight,
        width: double.infinity,
        child: const ColoredBox(
          color: _hairline,
          child: Icon(Icons.image_not_supported_outlined,
              color: _light, size: 34),
        ),
      );
    }

    return SizedBox(
      height: _photoHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ScrollConfiguration(
            behavior: ScrollConfiguration.of(context)
                .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
            child: PageView.builder(
              itemCount: photos.length,
              onPageChanged: (i) => setState(() => _photo = i),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => _openPhotos(i),
                child: CachedNetworkImage(
                  imageUrl: photos[i],
                  fit: BoxFit.cover,
                  placeholder: (_, __) => const ColoredBox(color: _hairline),
                  errorWidget: (_, __, ___) =>
                      const ColoredBox(color: _hairline),
                ),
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

          // How many there are, and that they open.
          Positioned(
            right: _padH,
            bottom: 40,
            child: _Pressable(
              onTap: () => _openPhotos(_photo),
              child: Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: const Color(0x99101F18),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.photo_library_outlined,
                        size: 16, color: _white),
                    const SizedBox(width: 7),
                    Text('${_photo + 1} / ${photos.length}',
                        style: _txt(13,
                            weight: FontWeight.w700, color: _white)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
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
    const shades = [_brand, _mint, _clay];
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
            const Padding(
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
    What to do about a place, always on screen.

    WhatsApp and Call only appear when the listing carries a number: a
    button that opens an empty dialler teaches somebody the app does
    not work.
  */
  Widget _actionBar(_Listing l, MediaQueryData mq) {
    final phone = l.sellerPhone?.trim() ?? '';

    return Container(
      decoration: const BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
              color: Color(0x1F102A1F), blurRadius: 24, offset: Offset(0, -6)),
        ],
      ),
      padding: EdgeInsets.fromLTRB(_padH, 14, _padH, mq.padding.bottom + 14),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: _barButton(
              label: l.isRent ? 'Request a viewing' : 'Ask about it',
              filled: true,
              onTap: () => _openEnquiry(l),
            ),
          ),
          if (phone.isNotEmpty) ...[
            const SizedBox(width: 9),
            Expanded(
              flex: 2,
              child: _barButton(
                label: 'WhatsApp',
                filled: false,
                onTap: () => _whatsApp(
                    phone, 'Hello, is "${l.titleText}" still available?'),
              ),
            ),
            const SizedBox(width: 9),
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
                    color: _brandPale,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child:
                      const Icon(Icons.call_rounded, size: 22, color: _brand),
                ),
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
          height: 52,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: filled ? _brand : _brandPale,
            borderRadius: BorderRadius.circular(16),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label,
                maxLines: 1,
                style: _txt(15.5,
                    weight: FontWeight.w700,
                    color: filled ? _white : _brand)),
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
        backgroundColor: _ink,
        content: Text("Couldn't open that here. Number copied: +$n",
            style: _txt(14, color: _white)),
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
          const Divider(height: 1, thickness: 1, color: _hairline),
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
                      child: const Icon(Icons.keyboard_arrow_down_rounded,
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
                    errorWidget: (_, __, ___) => const Icon(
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
                  Semantics(
                    button: true,
                    label: 'Close photos',
                    child: _Pressable(
                      scale: 0.9,
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _white.withOpacity(0.16),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded,
                            size: 22, color: _white),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text('${_at + 1} of ${photos.length}',
                        textAlign: TextAlign.center,
                        style: _txt(15,
                            weight: FontWeight.w700, color: _white)),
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
                                color: i == _at
                                    ? _white
                                    : _white.withOpacity(0),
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
          backgroundColor: _ink,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Text('Sent. Keep your phone near for a call or WhatsApp.',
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
                            const Icon(Icons.error_outline_rounded,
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
                                borderRadius: BorderRadius.circular(16),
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
                            color: _brand,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: _sending
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: _white),
                                )
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.send_rounded,
                                        size: 18, color: _white),
                                    const SizedBox(width: 8),
                                    Text('Send request',
                                        style: _txt(15,
                                            weight: FontWeight.w700,
                                            color: _white)),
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
