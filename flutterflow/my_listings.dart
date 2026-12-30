// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';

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

Color get _ember =>
    _dark ? const Color(0xFFFF8A7A) : const Color(0xFFC0392B);
Color get _emberPale =>
    _dark ? const Color(0xFF3A1D1B) : const Color(0xFFFCEDEB);

/// White whatever the setting: words on green, marks on a photo.
const Color _snow = Color(0xFFFFFFFF);
const Color _emberFill = Color(0xFFC0392B);

/// Green behind white words. In the dark it is not the green that
/// words are written in, which has to be much paler to read.
Color get _brandFill =>
    _dark ? const Color(0xFF23862A) : const Color(0xFF1C771D);

/// The message at the foot of the screen.
Color get _toast =>
    _dark ? const Color(0xFF2E3B34) : const Color(0xFF10291F);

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

// ═══════════════════════════════════════════════════════════════
//  THE WEB APP'S API, as whoever is signed in
// ═══════════════════════════════════════════════════════════════

class _ApiError implements Exception {
  _ApiError(this.message, {this.signedOut = false});
  final String message;
  final bool signedOut;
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
  final error = body['error'];
  if (error is Map<String, dynamic>) {
    throw _ApiError(error['message'] as String? ?? 'Something went wrong.',
        signedOut: res.statusCode == 401);
  }
  return (body['data'] as Map<String, dynamic>?) ?? const {};
}

Future<Map<String, dynamic>> _api(String path, [Object? body]) async {
  final token = await ZubiaProfile.token();
  if (token == null) {
    throw _ApiError('Sign in to manage your listings.', signedOut: true);
  }
  final url = Uri.parse(_apiBase).resolve('/api/v1/me/$path');
  final headers = {
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
    if (body != null) 'Content-Type': 'application/json',
  };
  try {
    final res = await (body == null
            ? http.get(url, headers: headers)
            : http.post(url, headers: headers, body: jsonEncode(body)))
        .timeout(const Duration(seconds: 30));
    return _unwrap(res);
  } on _ApiError {
    rethrow;
  } catch (_) {
    throw _ApiError("Can't reach Zubia. Check your connection.");
  }
}

Future<void> _uploadPhoto(String listingId, Uint8List bytes) async {
  final token = await ZubiaProfile.token();
  try {
    final req = http.MultipartRequest(
        'POST',
        Uri.parse(_apiBase)
            .resolve('/api/v1/me/listings/$listingId/photos'))
      ..headers['Accept'] = 'application/json'
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(
          http.MultipartFile.fromBytes('photo', bytes, filename: 'photo.jpg'));
    // Long, because a photo on a slow connection takes a while.
    final sent = await req.send().timeout(const Duration(seconds: 90));
    _unwrap(await http.Response.fromStream(sent));
  } on _ApiError {
    rethrow;
  } catch (_) {
    throw _ApiError("The photo didn't go through. Check your connection.");
  }
}

/// Shrunk on the phone first: quicker to send, less data to pay for, and
/// the server refuses anything over 4.5 MB.
Future<List<Uint8List>> _choosePhotos(ImageSource from, int room) async {
  final picker = ImagePicker();
  final files = <XFile>[];
  if (from == ImageSource.camera || room == 1) {
    final one = await picker.pickImage(
        source: from, maxWidth: 1600, maxHeight: 1600, imageQuality: 82);
    if (one != null) files.add(one);
  } else {
    files.addAll(await picker.pickMultiImage(
        maxWidth: 1600, maxHeight: 1600, imageQuality: 82));
  }
  return [for (final f in files.take(room)) await f.readAsBytes()];
}

/// Everything on these pages, fetched in one go and shared by all of them.
class _Desk extends ChangeNotifier {
  factory _Desk() => _instance;
  _Desk._();
  static final _Desk _instance = _Desk._();

  static const _readKey = 'zubia.news.read';

  Map<String, dynamic>? data;
  String? error;
  bool signedOut = false;
  bool loading = false;
  Set<String> _read = {};

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      _read = (prefs.getStringList(_readKey) ?? const []).toSet();
      data = await _api('listings');
      signedOut = false;
    } on _ApiError catch (e) {
      error = e.message;
      signedOut = e.signedOut;
      // Never one person's listings on the next person's screen.
      if (signedOut) data = null;
    }
    loading = false;
    notifyListeners();
  }

  Map<String, dynamic> get plan =>
      (data?['plan'] as Map<String, dynamic>?) ?? const {};
  List<Map<String, dynamic>> _list(String key) =>
      ((data?[key] as List?) ?? const []).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get listings => _list('listings');
  List<Map<String, dynamic>> get news => _list('news');
  List<Map<String, dynamic>> get plans => _list('plans');
  List<Map<String, dynamic>> get extras => _list('extras');
  bool get paymentsOn => data?['paymentsOn'] == true;
  bool get photosOn => data?['photosOn'] == true;
  int get photoLimit => (plan['photoLimit'] as num?)?.toInt() ?? 5;

  Map<String, dynamic>? listing(String id) {
    for (final l in listings) {
      if (l['id'] == id) return l;
    }
    return null;
  }

  bool isNew(Map<String, dynamic> n) => !_read.contains(n['id']);
  int get unread => news.where(isNew).length;

  Future<void> readAll() async {
    // Only what is still in the list, so this never grows.
    _read = {for (final n in news) n['id'] as String};
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_readKey, _read.toList());
  }
}

// ═══════════════════════════════════════════════════════════════
//  PIECES
// ═══════════════════════════════════════════════════════════════

String _ugx(num amount) =>
    'UGX ${amount.round().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

int _digits(String s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

/// "1200000" becomes "1,200,000" as it is typed. Zeros are easy to
/// miscount in shillings.
class _Commas extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (raw.isEmpty) return const TextEditingValue();
    if (raw.length > 12) return oldValue;
    final text = _ugx(int.parse(raw)).substring(4);
    return TextEditingValue(
        text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

void _say(BuildContext context, String words) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: _toast,
      content: Text(words, style: _txt(14, color: _snow)),
    ));

Widget _button(String label, VoidCallback? onTap,
        {bool filled = true, IconData? icon, bool busy = false, Color? color}) =>
    Semantics(
      button: true,
      child: _Pressable(
        scale: 0.98,
        onTap: busy ? null : onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 160),
          opacity: onTap == null && !busy ? 0.45 : 1,
          child: Container(
            height: 54,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: filled ? _brandFill : _brandPale,
              borderRadius: BorderRadius.circular(27),
            ),
            child: busy
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.2, color: filled ? _snow : _brand),
                  )
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon,
                              size: 20,
                              color: color ?? (filled ? _snow : _brand)),
                          const SizedBox(width: 8),
                        ],
                        Text(label,
                            style: _txt(16,
                                weight: FontWeight.w700,
                                color: color ?? (filled ? _snow : _brand))),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );

Widget _box({required Widget child, EdgeInsets? padding}) => Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: _lift,
      ),
      child: child,
    );

/// One choice out of a few. Wide enough for a thumb.
Widget _choice(String label, bool on, VoidCallback onTap) => Semantics(
      button: true,
      selected: on,
      child: _Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: on ? _brandFill : _white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: on ? _brandFill : _hairline, width: 1.2),
          ),
          child: Center(
            widthFactor: 1,
            child: Text(label,
                style: _txt(15,
                    weight: FontWeight.w700, color: on ? _snow : _ink)),
          ),
        ),
      ),
    );

Widget _choices<T>(Map<T, String> all, T? at, ValueChanged<T> pick) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final e in all.entries)
          _choice(e.value, e.key == at, () => pick(e.key)),
      ],
    );

Widget _ask(String words) => Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 11),
      child: Text(words, style: _txt(16, weight: FontWeight.w700, color: _ink)),
    );

class _Line extends StatelessWidget {
  const _Line(
    this.controller,
    this.hint, {
    this.number = false,
    this.money = false,
    this.phone = false,
    this.lines = 1,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final bool number;
  final bool money;
  final bool phone;
  final int lines;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final edge = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: _hairline, width: 1.2),
    );
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged?.call(),
      keyboardType: phone
          ? TextInputType.phone
          : money
              ? TextInputType.number
              : number
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : lines > 1
                      ? TextInputType.multiline
                      : TextInputType.text,
      inputFormatters: [
        if (money) _Commas(),
        if (number) FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
      ],
      minLines: lines,
      maxLines: lines > 1 ? lines + 4 : 1,
      textCapitalization: lines > 1
          ? TextCapitalization.sentences
          : TextCapitalization.words,
      cursorColor: _brand,
      style: _txt(money ? 22 : 16,
          weight: money ? FontWeight.w800 : FontWeight.w500, color: _ink),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: _txt(money ? 22 : 16, color: _light),
        prefixText: money ? 'UGX ' : null,
        prefixStyle: _txt(22, weight: FontWeight.w800, color: _mid),
        filled: true,
        fillColor: _white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: edge,
        enabledBorder: edge,
        focusedBorder:
            edge.copyWith(borderSide: BorderSide(color: _brand, width: 1.6)),
      ),
    );
  }
}

/// The back button, the page's name, and one thing on the right.
Widget _head(BuildContext context, String title,
        {Widget? right, VoidCallback? onBack}) =>
    Padding(
      padding: EdgeInsets.fromLTRB(
          _side(context) - 6, MediaQuery.of(context).padding.top + 10, _side(context), 0),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back',
            child: _Pressable(
              onTap: onBack ?? () => Navigator.of(context).maybePop(),
              child: SizedBox(
                width: 44,
                height: 48,
                child: Icon(Icons.arrow_back_rounded, size: 25, color: _ink),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _title(24, weight: FontWeight.w900)),
          ),
          if (right != null) right,
        ],
      ),
    );

double _side(BuildContext context) =>
    (MediaQuery.sizeOf(context).width * 0.045).clamp(16.0, 24.0);

/// Sizes and colours for the phone it is on, then the page.
Widget _page(BuildContext context, Widget child) {
  final mq = MediaQuery.of(context);
  _ui = (mq.size.width / 390).clamp(0.86, 1.08);
  _dark = _isDark(mq);
  return MediaQuery(
    data: mq.copyWith(
      textScaler: mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2),
    ),
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: _bars.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(backgroundColor: _tile, body: child),
    ),
  );
}

Future<T?> _sheet<T>(BuildContext context, String title,
        List<Widget> Function(BuildContext) children) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: _tile,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              20, 10, 20, 20 + MediaQuery.of(ctx).padding.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                      color: _light, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 18),
              Text(title, style: _title(22, weight: FontWeight.w800)),
              const SizedBox(height: 14),
              ...children(ctx),
            ],
          ),
        ),
      ),
    );

/// Opens Pesapal's page, where MTN, Airtel and cards are paid. The app
/// never sees a PIN or a card number.
Future<void> _pay(BuildContext context, Map<String, String> what) async {
  try {
    final data = await _api('checkout', what);
    if (!await ZubiaListing.openWeb(data['url'] as String)) {
      throw _ApiError("Couldn't open the payment page. Try again.");
    }
  } on _ApiError catch (e) {
    if (context.mounted) _say(context, e.message);
  }
}

void _openPlans(BuildContext context) {
  final desk = _Desk();
  _sheet<void>(
    context,
    'Choose a plan',
    (ctx) => [
      for (final p in desk.plans) ...[
        _box(
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text((p['name'] as String).replaceAll(' (yearly)', ''),
                        style:
                            _txt(16.5, weight: FontWeight.w800, color: _ink)),
                    const SizedBox(height: 3),
                    Text('${_ugx(p['priceUGX'] as num)} a ${p['per']}',
                        style:
                            _txt(14.5, weight: FontWeight.w700, color: _brand)),
                    const SizedBox(height: 3),
                    Text(
                        '${p['listingQuota'] ?? 'Unlimited'} listings, '
                        '${p['photoLimit'] ?? 40} photos each',
                        style: _txt(13.5, color: _mid)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 84,
                child: _button('Pay', () {
                  Navigator.pop(ctx);
                  _pay(context, {'planId': p['id'] as String});
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
      const SizedBox(height: 4),
      Text('MTN, Airtel Money or card.',
          textAlign: TextAlign.center, style: _txt(13.5, color: _mid)),
    ],
  );
}

(String, Color, Color) _stateLook(String state) => switch (state) {
      'live' => ('Live', _brandPale, _brand),
      'checking' => ('Being checked', _hairline, _ink),
      'refused' => ('Not accepted', _emberPale, _ember),
      'ended' => ('Ended', _emberPale, _ember),
      _ => ('Taken down', _hairline, _mid),
    };

Widget _stateChip(String state) {
  final (label, back, front) = _stateLook(state);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
    decoration:
        BoxDecoration(color: back, borderRadius: BorderRadius.circular(14)),
    child: Text(label,
        style: _txt(12.5, weight: FontWeight.w700, color: front)),
  );
}

Widget _photo(String url) => CachedNetworkImage(
      imageUrl: url.startsWith('http')
          ? url
          : Uri.parse(_apiBase).resolve(url).toString(),
      fit: BoxFit.cover,
      placeholder: (_, __) => ColoredBox(color: _hairline),
      errorWidget: (_, __, ___) => ColoredBox(
          color: _hairline,
          child: Icon(Icons.image_outlined, color: _light)),
    );

/// Three numbers side by side.
Widget _threeNumbers(int views, int whatsapp, int calls) => Row(
      children: [
        for (final (icon, n, label) in [
          (Icons.visibility_outlined, views, views == 1 ? 'view' : 'views'),
          (Icons.chat_rounded, whatsapp, 'WhatsApp'),
          (Icons.call_outlined, calls, calls == 1 ? 'call' : 'calls'),
        ])
          Expanded(
            child: Column(
              children: [
                Icon(icon, size: 21, color: _brand),
                const SizedBox(height: 7),
                Text('$n', style: _title(24, weight: FontWeight.w900)),
                const SizedBox(height: 2),
                Text(label, style: _txt(13.5, color: _mid)),
              ],
            ),
          ),
      ],
    );

int _num(Map<String, dynamic> l, String key) =>
    ((l['numbers'] as Map?)?[key] as num?)?.toInt() ?? 0;

// ═══════════════════════════════════════════════════════════════
//  THE WIDGET
// ═══════════════════════════════════════════════════════════════

/// An agent's or owner's own listings: add one with photos, see how many
/// people opened it, change it, pay for a plan or a boost.
///
/// Reached from Profile and Agents, never a tab: most people here are
/// looking for a home. Takes no parameters.
class ZubiaMyListings extends StatefulWidget {
  const ZubiaMyListings({super.key, this.width, this.height});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const ZubiaMyListings()));

  /// FlutterFlow fills these in from the canvas when "Width and Height"
  /// is switched on. They are not something to wire up, but the
  /// constructor has to accept them or saving fails with:
  /// Parameter "width" not found.
  final double? width;
  final double? height;

  @override
  State<ZubiaMyListings> createState() => _ZubiaMyListingsState();
}

class _ZubiaMyListingsState extends State<ZubiaMyListings>
    with WidgetsBindingObserver {
  final _desk = _Desk();

  @override
  void initState() {
    super.initState();
    ZubiaSearch.loadGeist();
    _loadLook().then((changed) {
      if (changed && mounted) setState(() {});
    });
    WidgetsBinding.instance.addObserver(this);
    // After the first frame: load() tells listeners at once.
    WidgetsBinding.instance.addPostFrameCallback((_) => _desk.load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back from paying in the browser: show what was bought.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_desk.loading) _desk.load();
  }

  Future<void> _add() async {
    final quota = (_desk.plan['listingQuota'] as num?)?.toInt();
    final used = (_desk.plan['used'] as num?)?.toInt() ?? 0;
    // Said before the questions, not after answering them all.
    if (quota != null && used >= quota) {
      if (_desk.paymentsOn) {
        _openPlans(context);
      } else {
        _say(context,
            'You can have $quota live ${quota == 1 ? 'listing' : 'listings'}. Take one down to add another.');
      }
      return;
    }
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const _AddPage()));
  }

  void _openNews() {
    final news = _desk.news;
    // Kept for this look at the list; opening it marks them read.
    final fresh = {
      for (final n in news)
        if (_desk.isNew(n)) n['id']
    };
    _desk.readAll();
    _sheet<void>(
      context,
      'News',
      (ctx) => [
        if (news.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Text(
                'Nothing yet. When people open your listings, you see it here.',
                style: _txt(15, color: _mid, height: 1.45)),
          ),
        for (final n in news)
          _Pressable(
            scale: 0.98,
            onTap: () {
              Navigator.pop(ctx);
              final id = n['listingId'] as String?;
              if (id != null) {
                _manage(id);
              } else if (_desk.paymentsOn) {
                _openPlans(context);
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration:
                        BoxDecoration(color: _brandPale, shape: BoxShape.circle),
                    child: Icon(
                        switch (n['kind']) {
                          'views' => Icons.visibility_outlined,
                          'whatsapp' => Icons.chat_rounded,
                          'call' => Icons.call_outlined,
                          'live' => Icons.check_rounded,
                          'refused' => Icons.close_rounded,
                          _ => Icons.schedule_rounded,
                        },
                        size: 20,
                        color: _brand),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Text(n['text'] as String? ?? '',
                        style: _txt(15,
                            weight: fresh.contains(n['id'])
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: _ink,
                            height: 1.35)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _manage(String id) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => _ManagePage(id: id)));

  @override
  Widget build(BuildContext context) => _page(
        context,
        ListenableBuilder(
          listenable: _desk,
          builder: (context, _) => Column(
            children: [
              _head(context, 'My listings',
                  right: _desk.data == null ? null : _bell()),
              Expanded(child: _body()),
            ],
          ),
        ),
      );

  Widget _bell() => Semantics(
        button: true,
        label: 'News, ${_desk.unread} new',
        child: _Pressable(
          onTap: _openNews,
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
                color: _white, shape: BoxShape.circle, boxShadow: _lift),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(Icons.notifications_none_rounded, size: 24, color: _ink),
                if (_desk.unread > 0)
                  Positioned(
                    right: 5,
                    top: 5,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 17),
                      height: 17,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: _emberFill,
                          borderRadius: BorderRadius.circular(9)),
                      child: Text('${_desk.unread}',
                          style: _txt(10.5,
                              weight: FontWeight.w800,
                              color: _snow,
                              height: 1)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );

  Widget _body() {
    if (_desk.data == null) {
      if (_desk.error == null) {
        return Center(child: CircularProgressIndicator(color: _brand));
      }
      return _notice();
    }

    final side = _side(context);
    final all = _desk.listings;
    var views = 0, whatsapp = 0, calls = 0;
    for (final l in all) {
      views += _num(l, 'views');
      whatsapp += _num(l, 'whatsapp');
      calls += _num(l, 'calls');
    }

    return RefreshIndicator(
      color: _brand,
      onRefresh: _desk.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        padding: EdgeInsets.fromLTRB(
            side, 16, side, 30 + MediaQuery.of(context).padding.bottom),
        children: [
          if (all.isNotEmpty) ...[
            _box(child: _threeNumbers(views, whatsapp, calls)),
            const SizedBox(height: 12),
          ],
          _planCard(),
          const SizedBox(height: 14),
          _button('Add a listing', _add, icon: Icons.add_rounded),
          const SizedBox(height: 22),
          if (all.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 26),
              child: Column(
                children: [
                  Icon(Icons.add_home_outlined, size: 44, color: _light),
                  const SizedBox(height: 12),
                  Text('Nothing listed yet',
                      style: _title(19, weight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text('It takes about two minutes.',
                      style: _txt(14.5, color: _mid)),
                ],
              ),
            ),
          for (final l in all) ...[_card(l), const SizedBox(height: 12)],
        ],
      ),
    );
  }

  Widget _notice() => Padding(
        padding: EdgeInsets.symmetric(horizontal: _side(context) + 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
                _desk.signedOut
                    ? Icons.add_home_outlined
                    : Icons.cloud_off_rounded,
                size: 48,
                color: _brand),
            const SizedBox(height: 16),
            Text(_desk.signedOut ? 'List your property' : "Couldn't open this",
                textAlign: TextAlign.center,
                style: _title(23, weight: FontWeight.w900)),
            const SizedBox(height: 7),
            Text(
                _desk.signedOut
                    ? 'Your name, your phone number and a password. That is all.'
                    : _desk.error!,
                textAlign: TextAlign.center,
                style: _txt(15, color: _mid, height: 1.45)),
            const SizedBox(height: 22),
            if (_desk.signedOut) ...[
              _button('Create account', () => _toProfile(true)),
              const SizedBox(height: 10),
              _button('Sign in', () => _toProfile(false), filled: false),
            ] else
              _button('Try again', _desk.load),
          ],
        ),
      );

  void _toProfile(bool join) {
    ZubiaProfile.startWith = join ? 'join' : 'signin';
    final nav = Navigator.of(context);
    nav.popUntil((r) => r.isFirst);
    ZubiaSearch.openTab(nav.context, 2);
  }

  Widget _planCard() {
    final p = _desk.plan;
    final days = (p['daysLeft'] as num?)?.toInt();
    final quota = (p['listingQuota'] as num?)?.toInt();
    return _box(
      padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    days == null
                        ? '${p['name']}'
                        : '${p['name']}, $days ${days == 1 ? 'day' : 'days'} left',
                    style: _txt(16, weight: FontWeight.w800, color: _ink)),
                const SizedBox(height: 3),
                Text(
                    quota == null
                        ? 'Unlimited listings, ${_desk.photoLimit} photos each'
                        : '${p['used']} of $quota used, ${_desk.photoLimit} photos each',
                    style: _txt(13.5, color: _mid)),
              ],
            ),
          ),
          if (_desk.paymentsOn) ...[
            const SizedBox(width: 10),
            SizedBox(
              width: 104,
              child: _button(p['paid'] == true ? 'Renew' : 'Upgrade',
                  () => _openPlans(context),
                  filled: false),
            ),
          ],
        ],
      ),
    );
  }

  Widget _card(Map<String, dynamic> l) {
    final photos = (l['photos'] as List).cast<String>();
    return Semantics(
      button: true,
      child: _Pressable(
        scale: 0.985,
        onTap: () => _manage(l['id'] as String),
        child: _box(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 96,
                  height: 104,
                  child: photos.isEmpty
                      ? ColoredBox(
                          color: _brandPale,
                          child: Icon(Icons.add_a_photo_outlined,
                              size: 26, color: _brand))
                      : _photo(photos.first),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _stateChip(l['state'] as String),
                    const SizedBox(height: 7),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(_price(l),
                          style: _title(18, weight: FontWeight.w900)),
                    ),
                    const SizedBox(height: 2),
                    Text(l['title'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(14, color: _mid)),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        for (final (icon, key) in const [
                          (Icons.visibility_outlined, 'views'),
                          (Icons.chat_rounded, 'whatsapp'),
                          (Icons.call_outlined, 'calls'),
                        ]) ...[
                          Icon(icon, size: 15, color: _brand),
                          const SizedBox(width: 4),
                          Text('${_num(l, key)}',
                              style: _txt(13.5,
                                  weight: FontWeight.w700, color: _ink)),
                          const SizedBox(width: 13),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 22, color: _light),
            ],
          ),
        ),
      ),
    );
  }
}

String _price(Map<String, dynamic> l) =>
    '${_ugx(l['priceUGX'] as num)}${l['type'] == 'rent' ? ' /mo' : ''}';

// ═══════════════════════════════════════════════════════════════
//  ADDING ONE
// ═══════════════════════════════════════════════════════════════

/// One question at a time, nearly all of them a tap. The title is written
/// for them, and nothing is asked that this kind of place does not need.
class _AddPage extends StatefulWidget {
  const _AddPage();

  @override
  State<_AddPage> createState() => _AddPageState();
}

class _AddPageState extends State<_AddPage> {
  static const _kinds = {
    'rent': ('To rent', Icons.key_rounded),
    'buy': ('House for sale', Icons.home_outlined),
    'land': ('Land for sale', Icons.landscape_outlined),
  };
  static const _sellers = {
    'owner': 'The owner',
    'broker': 'A broker',
    'agency': 'An agency',
  };
  // The codes and names of web/lib/uganda.ts.
  static const _units = {
    'single_room': 'Single room',
    'double_room': 'Double room',
    'bedsitter': 'Bedsitter',
    'one_bedroom': '1 bedroom',
    'two_bedroom': '2 bedrooms',
    'three_bedroom': '3+ bedrooms',
    'house': 'Whole house',
    'bq': "Boys' quarters",
    'hostel': 'Hostel room',
  };
  static const _toilets = {
    'inside': 'Inside',
    'outside_private': 'Outside, private',
    'shared': 'Shared',
  };
  static const _tenures = {
    'mailo': 'Mailo',
    'freehold': 'Freehold',
    'leasehold': 'Leasehold',
    'kibanja': 'Kibanja',
    'condominium': 'Condominium',
  };
  static const _districts = {
    'Kampala': 'Kampala',
    'Wakiso': 'Wakiso',
    'Entebbe': 'Entebbe',
    'Mukono': 'Mukono',
  };

  final _desk = _Desk();
  final _scroll = ScrollController();
  final _size = TextEditingController();
  final _area = TextEditingController();
  final _phone = TextEditingController();
  final _money = TextEditingController();
  final _words = TextEditingController();

  int _step = 0;
  String? _type, _seller, _unit, _toilet, _tenure, _district;
  int? _beds;
  final List<Uint8List> _photos = [];

  /// What it is doing, while it sends.
  String? _busy;
  String? _error;

  bool get _askPhone => _desk.data?['phone'] == null;
  int get _last => _desk.photosOn ? 4 : 3;

  bool get _ready => switch (_step) {
        0 => _type != null && _seller != null,
        1 => _type == 'rent'
            ? _unit != null
            : (double.tryParse(_size.text) ?? 0) > 0 && _tenure != null,
        2 => _district != null &&
            _area.text.trim().length >= 2 &&
            (!_askPhone ||
                _phone.text.replaceAll(RegExp(r'[^0-9]'), '').length >= 9),
        3 => _digits(_money.text) >= 1000,
        _ => true,
      };

  @override
  void dispose() {
    for (final c in [_size, _area, _phone, _money, _words]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  void _go(int step) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = step;
      _error = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _pick(ImageSource from) async {
    try {
      final more = await _choosePhotos(from, _desk.photoLimit - _photos.length);
      if (mounted) setState(() => _photos.addAll(more));
    } catch (_) {
      if (mounted) {
        _say(context, "Couldn't open that. Check that Zubia may use your photos.");
      }
    }
  }

  Future<void> _send() async {
    setState(() {
      _busy = 'Sending…';
      _error = null;
    });
    String id;
    try {
      final done = await _api('listings', {
        'type': _type,
        'sellerType': _seller,
        if (_type == 'rent') ...{'unitType': _unit, 'bathroom': _toilet},
        if (_type != 'rent') ...{
          'sizeDecimals': _size.text,
          'tenure': _tenure,
          'bedrooms': _beds,
        },
        'district': _district,
        'area': _area.text.trim(),
        if (_askPhone) 'phone': _phone.text,
        'priceUGX': _digits(_money.text),
        'description': _words.text.trim(),
      });
      id = done['id'] as String;
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = null;
        _error = e.message;
      });
      return;
    }

    // The listing exists now, so a photo that fails is not a failed
    // listing: it can be added again from its own page.
    var lost = 0;
    for (var i = 0; i < _photos.length; i++) {
      if (mounted) {
        setState(() => _busy = 'Photo ${i + 1} of ${_photos.length}…');
      }
      try {
        await _uploadPhoto(id, _photos[i]);
      } on _ApiError {
        lost++;
      }
    }
    await _desk.load();
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => _ManagePage(id: id)));
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: _toast,
      content: Text(
          lost == 0
              ? 'Sent. We check it, then it goes live.'
              : 'Sent, but $lost ${lost == 1 ? 'photo' : 'photos'} did not go through. Add them here.',
          style: _txt(14, color: _snow)),
    ));
  }

  void _back() {
    if (_busy != null) return;
    if (_step > 0) {
      _go(_step - 1);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final side = _side(context);
    return PopScope(
      canPop: _step == 0 && _busy == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back();
      },
      child: _page(
        context,
        Column(
          children: [
            _head(context, 'Add a listing', onBack: _back),
            Padding(
              padding: EdgeInsets.fromLTRB(side, 12, side, 0),
              child: Row(
                children: [
                  for (var i = 0; i <= _last; i++) ...[
                    if (i > 0) const SizedBox(width: 5),
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        height: 5,
                        decoration: BoxDecoration(
                          color: i <= _step ? _brandFill : _hairline,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scroll,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(side, 4, side, 24),
                children: _questions(),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(side, 12, side,
                  12 + MediaQuery.of(context).padding.bottom),
              decoration: BoxDecoration(
                color: _tile,
                border: Border(top: BorderSide(color: _hairline)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null) ...[
                    Text(_error!,
                        style: _txt(14,
                            weight: FontWeight.w600, color: _ember)),
                    const SizedBox(height: 10),
                  ],
                  if (_busy != null)
                    SizedBox(
                      height: 54,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.2, color: _brand),
                          ),
                          const SizedBox(width: 12),
                          Text(_busy!,
                              style: _txt(16,
                                  weight: FontWeight.w700, color: _ink)),
                        ],
                      ),
                    )
                  else
                    _button(
                      _step < _last ? 'Next' : 'Send',
                      !_ready
                          ? null
                          : _step < _last
                              ? () => _go(_step + 1)
                              : _send,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _questions() {
    void redraw() => setState(() {});
    switch (_step) {
      case 0:
        return [
          _ask('What is it?'),
          for (final e in _kinds.entries) ...[
            _tileChoice(e.value.$1, e.value.$2, _type == e.key,
                () => setState(() => _type = e.key)),
            const SizedBox(height: 10),
          ],
          _ask('You are'),
          _choices(_sellers, _seller, (v) => setState(() => _seller = v)),
        ];
      case 1:
        if (_type == 'rent') {
          return [
            _ask('What kind of place?'),
            _choices(_units, _unit, (v) => setState(() => _unit = v)),
            _ask('Toilet and shower'),
            _choices(_toilets, _toilet, (v) => setState(() => _toilet = v)),
          ];
        }
        return [
          if (_type == 'buy') ...[
            _ask('Bedrooms'),
            _choices({for (var i = 1; i <= 8; i++) i: '$i'}, _beds,
                (v) => setState(() => _beds = v)),
          ],
          _ask('Plot size in decimals'),
          _Line(_size, 'e.g. 12', number: true, onChanged: redraw),
          const SizedBox(height: 7),
          Text('A 50 by 100 plot is about 12 decimals. An acre is 100.',
              style: _txt(13.5, color: _mid)),
          _ask('Land title'),
          _choices(_tenures, _tenure, (v) => setState(() => _tenure = v)),
        ];
      case 2:
        return [
          _ask('District'),
          _choices(_districts, _district, (v) => setState(() => _district = v)),
          _ask('Area'),
          _Line(_area, 'e.g. Ntinda', onChanged: redraw),
          if (_askPhone) ...[
            _ask('WhatsApp number'),
            _Line(_phone, '0772 123 456', phone: true, onChanged: redraw),
          ],
        ];
      case 3:
        return [
          _ask(_type == 'rent' ? 'Rent for one month' : 'Price'),
          _Line(_money, _type == 'rent' ? '500,000' : '90,000,000',
              money: true, onChanged: redraw),
          _ask('Anything else? You can skip this'),
          _Line(_words, 'Water inside, near the stage, parking…', lines: 4),
        ];
      default:
        return [
          _ask('Photos, up to ${_desk.photoLimit}'),
          _photoGrid(
            count: _photos.length,
            limit: _desk.photoLimit,
            image: (i) => Image.memory(_photos[i],
                fit: BoxFit.cover, gaplessPlayback: true),
            onRemove: (i) => setState(() => _photos.removeAt(i)),
          ),
          if (_photos.length < _desk.photoLimit) ...[
            const SizedBox(height: 14),
            _photoButtons(_pick),
          ],
        ];
    }
  }

  Widget _tileChoice(
          String label, IconData icon, bool on, VoidCallback onTap) =>
      Semantics(
        button: true,
        selected: on,
        child: _Pressable(
          scale: 0.98,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: on ? _brandPale : _white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: on ? _brand : _hairline, width: on ? 2 : 1.2),
            ),
            child: Row(
              children: [
                Icon(icon, size: 26, color: _brand),
                const SizedBox(width: 15),
                Expanded(
                  child: Text(label,
                      style: _txt(17, weight: FontWeight.w700, color: _ink)),
                ),
                if (on)
                  Icon(Icons.check_circle_rounded, size: 24, color: _brand),
              ],
            ),
          ),
        ),
      );
}

Widget _photoButtons(ValueChanged<ImageSource> pick, {bool busy = false}) =>
    Row(
      children: [
        Expanded(
          child: _button('Gallery', () => pick(ImageSource.gallery),
              filled: false, icon: Icons.photo_library_outlined, busy: busy),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _button('Camera', () => pick(ImageSource.camera),
              filled: false, icon: Icons.photo_camera_outlined, busy: busy),
        ),
      ],
    );

/// The photos, and an empty frame for each one still free.
Widget _photoGrid({
  required int count,
  required int limit,
  required Widget Function(int) image,
  required ValueChanged<int> onRemove,
  ValueChanged<int>? onCover,
}) =>
    GridView.count(
      crossAxisCount: 3,
      mainAxisSpacing: 9,
      crossAxisSpacing: 9,
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (var i = 0; i < count; i++)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  onTap: i == 0 || onCover == null ? null : () => onCover(i),
                  child: image(i),
                ),
                if (i == 0 || onCover != null)
                  Positioned(
                    left: 6,
                    bottom: 6,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: i == 0 ? _brandFill : const Color(0xB3101F18),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Text(i == 0 ? 'Cover' : 'Make cover',
                            style: _txt(11,
                                weight: FontWeight.w700, color: _snow)),
                      ),
                    ),
                  ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: Semantics(
                    button: true,
                    label: 'Remove photo ${i + 1}',
                    child: _Pressable(
                      onTap: () => onRemove(i),
                      child: Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        child: Container(
                          width: 27,
                          height: 27,
                          decoration: const BoxDecoration(
                              color: Color(0xB3101F18), shape: BoxShape.circle),
                          child: const Icon(Icons.close_rounded,
                              size: 17, color: _snow),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        // A big plan's forty empty frames would be a page of nothing.
        for (var i = count; i < limit && i < 6; i++)
          DecoratedBox(
            decoration: BoxDecoration(
              color: _white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _hairline, width: 1.2),
            ),
            child: Icon(Icons.image_outlined, size: 25, color: _light),
          ),
      ],
    );

// ═══════════════════════════════════════════════════════════════
//  RUNNING ONE
// ═══════════════════════════════════════════════════════════════

class _ManagePage extends StatefulWidget {
  const _ManagePage({required this.id});
  final String id;

  @override
  State<_ManagePage> createState() => _ManagePageState();
}

class _ManagePageState extends State<_ManagePage> {
  final _desk = _Desk();

  /// What is being saved: 'photos', 'state', or null.
  String? _busy;

  Future<bool> _save(String what, Object body, {String? said}) async {
    setState(() => _busy = what);
    try {
      final done = await _api('listings/${widget.id}', body);
      await _desk.load();
      if (mounted) {
        final words = done['checking'] == true
            ? 'Saved. We check it, then it goes live.'
            : said;
        if (words != null) _say(context, words);
      }
      return true;
    } on _ApiError catch (e) {
      if (mounted) _say(context, e.message);
      return false;
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _addPhotos(ImageSource from, int room) async {
    List<Uint8List> more;
    try {
      more = await _choosePhotos(from, room);
    } catch (_) {
      if (mounted) {
        _say(context, "Couldn't open that. Check that Zubia may use your photos.");
      }
      return;
    }
    if (more.isEmpty || !mounted) return;
    setState(() => _busy = 'photos');
    String? failed;
    for (final bytes in more) {
      try {
        await _uploadPhoto(widget.id, bytes);
      } on _ApiError catch (e) {
        failed = e.message;
      }
    }
    await _desk.load();
    if (!mounted) return;
    setState(() => _busy = null);
    if (failed != null) _say(context, failed);
  }

  void _changePrice(Map<String, dynamic> l) {
    final money = TextEditingController(
        text: _ugx(l['priceUGX'] as num).substring(4));
    _sheet<void>(
      context,
      l['type'] == 'rent' ? 'Rent for one month' : 'Price',
      (ctx) => [
        _Line(money, '', money: true),
        const SizedBox(height: 16),
        _button('Save', () {
          Navigator.pop(ctx);
          _save('state', {'priceUGX': _digits(money.text)},
              said: 'The new price is live.');
        }),
      ],
    );
  }

  void _changeWords(Map<String, dynamic> l) {
    final title = TextEditingController(text: l['title'] as String);
    final words = TextEditingController(text: l['description'] as String);
    _sheet<void>(
      context,
      'Title and details',
      (ctx) => [
        _Line(title, 'Title'),
        const SizedBox(height: 12),
        _Line(words, 'Water inside, near the stage, parking…', lines: 5),
        if (l['state'] == 'live') ...[
          const SizedBox(height: 10),
          Text('It comes off the site while we check the new words.',
              style: _txt(13.5, color: _mid)),
        ],
        const SizedBox(height: 16),
        _button('Save', () {
          Navigator.pop(ctx);
          _save(
              'state', {'title': title.text, 'description': words.text},
              said: 'Saved.');
        }),
      ],
    );
  }

  void _boost(Map<String, dynamic> l) => _sheet<void>(
        context,
        'Get seen first',
        (ctx) => [
          for (final e in _desk.extras)
            if (e['kind'] == 'boost' ||
                (l['titleChecked'] != true &&
                    l['titleCheckOrdered'] != true)) ...[
              _box(
                padding: const EdgeInsets.fromLTRB(18, 15, 14, 15),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e['name'] as String,
                              style: _txt(16,
                                  weight: FontWeight.w800, color: _ink)),
                          const SizedBox(height: 3),
                          Text(_ugx(e['priceUGX'] as num),
                              style: _txt(14.5,
                                  weight: FontWeight.w700, color: _brand)),
                          if (e['kind'] != 'boost') ...[
                            const SizedBox(height: 3),
                            Text(e['summary'] as String,
                                style: _txt(13.5, color: _mid)),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 84,
                      child: _button('Pay', () {
                        Navigator.pop(ctx);
                        _pay(context, {
                          'extraId': e['id'] as String,
                          'listingId': widget.id,
                        });
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          Text('MTN, Airtel Money or card.',
              textAlign: TextAlign.center, style: _txt(13.5, color: _mid)),
        ],
      );

  void _takeDown() => _sheet<void>(
        context,
        'Take it down?',
        (ctx) => [
          Text('Nobody will see it. You can put it back any time.',
              style: _txt(15, color: _mid, height: 1.45)),
          const SizedBox(height: 18),
          _button('Take it down', () {
            Navigator.pop(ctx);
            _save('state', {'action': 'withdraw'}, said: 'Taken down.');
          }),
          const SizedBox(height: 10),
          _button('Keep it', () => Navigator.pop(ctx), filled: false),
        ],
      );

  @override
  Widget build(BuildContext context) => _page(
        context,
        ListenableBuilder(
          listenable: _desk,
          builder: (context, _) {
            final l = _desk.listing(widget.id);
            return Column(
              children: [
                _head(context, 'Listing',
                    right: l == null ? null : _stateChip(l['state'] as String)),
                Expanded(
                  child: l == null
                      ? Center(
                          child: Text('This listing is gone.',
                              style: _txt(15, color: _mid)))
                      : _content(l),
                ),
              ],
            );
          },
        ),
      );

  Widget _content(Map<String, dynamic> l) {
    final side = _side(context);
    final state = l['state'] as String;
    final live = state == 'live';
    final up = live || state == 'checking';
    final photos = (l['photos'] as List).cast<String>();
    final room = _desk.photoLimit - photos.length;
    final boosted = l['boostedUntil'] as String?;
    const gap = SizedBox(height: 12);

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
          side, 14, side, 30 + MediaQuery.of(context).padding.bottom),
      children: [
        Text(_price(l), style: _title(27, weight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text('${l['title']}, ${l['district']}',
            style: _txt(15.5, color: _mid, height: 1.35)),
        if (state == 'refused' && l['reason'] != null) ...[
          gap,
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
                color: _emberPale, borderRadius: BorderRadius.circular(16)),
            child: Text(l['reason'] as String,
                style: _txt(14.5, color: _ember, height: 1.4)),
          ),
        ],
        const SizedBox(height: 16),
        _box(
          child: Column(
            children: [
              _threeNumbers(
                  _num(l, 'views'), _num(l, 'whatsapp'), _num(l, 'calls')),
              if (_num(l, 'views') > 0) ...[
                const SizedBox(height: 18),
                _week(((l['numbers'] as Map)['week'] as List).cast<num>()),
              ],
            ],
          ),
        ),
        gap,
        if (_desk.photosOn || photos.isNotEmpty) ...[
          _box(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                        child: Text('Photos',
                            style: _title(18, weight: FontWeight.w800))),
                    Text('${photos.length} of ${_desk.photoLimit}',
                        style: _txt(14, weight: FontWeight.w600, color: _mid)),
                  ],
                ),
                const SizedBox(height: 13),
                IgnorePointer(
                  ignoring: _busy != null,
                  child: _photoGrid(
                    count: photos.length,
                    limit: _desk.photoLimit,
                    image: (i) => _photo(photos[i]),
                    onRemove: (i) => _save('photos', {
                      'photos': [...photos]..removeAt(i)
                    }),
                    onCover: (i) => _save('photos', {
                      'photos': [
                        photos[i],
                        for (final p in photos)
                          if (p != photos[i]) p
                      ]
                    }),
                  ),
                ),
                if (_desk.photosOn && room > 0) ...[
                  const SizedBox(height: 13),
                  _photoButtons((from) => _addPhotos(from, room),
                      busy: _busy == 'photos'),
                  if (live) ...[
                    const SizedBox(height: 10),
                    Text('New photos are checked before it shows again.',
                        style: _txt(13.5, color: _mid)),
                  ],
                ] else if (_desk.paymentsOn && _desk.plan['paid'] != true) ...[
                  const SizedBox(height: 13),
                  _button('Get more photos', () => _openPlans(context),
                      filled: false),
                ],
              ],
            ),
          ),
          gap,
        ],
        if (live && _desk.paymentsOn) ...[
          _button(boosted == null ? 'Get seen first' : 'Boosted. Add more days',
              () => _boost(l),
              icon: Icons.rocket_launch_outlined),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(
              child: _button('Price', () => _changePrice(l),
                  filled: false, icon: Icons.sell_outlined),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _button('Details', () => _changeWords(l),
                  filled: false, icon: Icons.edit_outlined),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (live) ...[
          _button('See it as people do', () {
            ZubiaListing.openId = widget.id;
            Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ZubiaListing()));
          }, filled: false, icon: Icons.visibility_outlined),
          const SizedBox(height: 10),
        ],
        up
            ? _button('Take it down', _takeDown,
                filled: false, color: _ember, busy: _busy == 'state')
            : _button('Put it back',
                () => _save('state', {'action': 'relist'}),
                busy: _busy == 'state'),
      ],
    );
  }

  /// Views on each of the last seven days. Today is the last bar.
  Widget _week(List<num> days) {
    final top = days.fold<num>(1, (a, b) => a > b ? a : b);
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    // The day in Kampala, which is how the server counts them.
    final today = DateTime.now().toUtc().add(const Duration(hours: 3)).weekday;
    return Semantics(
      label: 'Views in the last seven days: ${days.join(', ')}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < days.length; i++)
            Expanded(
              child: Column(
                children: [
                  Text(days[i] == 0 ? '' : '${days[i]}',
                      style:
                          _txt(12, weight: FontWeight.w700, color: _ink)),
                  const SizedBox(height: 4),
                  Container(
                    height: 4 + 52 * (days[i] / top),
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: days[i] == 0 ? _hairline : _brandFill,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                      i == days.length - 1
                          ? 'Today'
                          : names[(today - 1 - (days.length - 1 - i)) % 7],
                      style: _txt(11.5,
                          weight: i == days.length - 1
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: i == days.length - 1 ? _ink : _mid)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
