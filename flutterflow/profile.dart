// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'dart:convert';
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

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

/// A list row: it tints like a table cell instead of sliding, because a
/// full-width row that scales looks like the page is coming apart.
class _PressRow extends StatefulWidget {
  const _PressRow({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<_PressRow> createState() => _PressRowState();
}

class _PressRowState extends State<_PressRow> {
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
        child: AnimatedContainer(
          duration: Duration(milliseconds: _down ? 60 : 220),
          color: _down ? _ink.withOpacity(0.05) : Colors.transparent,
          child: widget.child,
        ),
      );
}

/// A text field styled to match the tiles.
class _Field extends StatelessWidget {
  const _Field({
    super.key,
    required this.controller,
    required this.hint,
    this.validator,
    this.keyboardType,
    this.obscure = false,
    this.autofill,
    this.suffix,
  });

  final TextEditingController controller;
  final String hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool obscure;
  final List<String>? autofill;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        obscureText: obscure,
        autofillHints: autofill,
        cursorColor: _brand,
        style: _txt(15, color: _ink),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: _txt(15, color: _light),
          suffixIcon: suffix,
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

// ═══════════════════════════════════════════════════════════════
//  THE WEB APP'S API
// ═══════════════════════════════════════════════════════════════

class _ApiError implements Exception {
  _ApiError(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  bool get isUnauthorized => statusCode == 401;
  @override
  String toString() => message;
}

/// The bearer token lives in the Keychain / Keystore, never in
/// preferences: it is a credential, and anything that can read app
/// preferences could otherwise sign in as this person.
const _secure = FlutterSecureStorage();
const _tokenKey = 'zubia_session_token';

Future<String?> _readToken() => _secure.read(key: _tokenKey);

Future<void> _writeToken(String? token) async {
  if (token == null) {
    await _secure.delete(key: _tokenKey);
  } else {
    await _secure.write(key: _tokenKey, value: token);
  }
}

Future<Map<String, String>> _headers({bool json = false}) async {
  final token = await _readToken();
  return {
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };
}

Map<String, dynamic> _unwrap(http.Response res) {
  Map<String, dynamic> body;
  try {
    body = jsonDecode(res.body) as Map<String, dynamic>;
  } catch (_) {
    throw _ApiError('The server sent something unexpected. Try again.',
        statusCode: res.statusCode);
  }

  // The server's own wording, which distinguishes a wrong password from
  // "accounts are not switched on yet" and from a rate limit.
  final error = body['error'];
  if (error is Map<String, dynamic>) {
    throw _ApiError(error['message'] as String? ?? 'Something went wrong.',
        statusCode: res.statusCode);
  }
  final data = body['data'];
  if (data is Map<String, dynamic>) return data;
  throw _ApiError('The server sent no data.', statusCode: res.statusCode);
}

Future<Map<String, dynamic>> _apiGet(String path) async {
  try {
    final res = await http
        .get(Uri.parse(_apiBase).resolve(path), headers: await _headers())
        .timeout(const Duration(seconds: 20));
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
          headers: await _headers(json: true),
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

/// Saved listings, kept on this phone. Only the count is shown here.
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
}

// ═══════════════════════════════════════════════════════════════
//  THE WIDGET
// ═══════════════════════════════════════════════════════════════

/// Account and settings.
///
/// Signing in is offered, never required: searching, saving and
/// enquiring all work signed out, and asking someone to make an account
/// before they have seen a single room is how a property app loses its
/// first-time users. So the signed-out state is a card that explains
/// who signing in is for, not a wall.
/// Takes no parameters: it switches tabs in code.
class ZubiaProfile extends StatefulWidget {
  const ZubiaProfile({super.key, this.width, this.height});

  /// The session token, or null when signed out. A static on this class
  /// so the Agents page can send a review as the person signed in,
  /// without a second copy of the secure storage.
  static Future<String?> token() => _readToken();

  /// 'join' or 'signin' opens Profile with that form showing. My listings
  /// sets it just before it sends somebody here.
  static String? startWith;

  /// FlutterFlow fills these in from the canvas when "Width and Height"
  /// is switched on. They are not something to wire up, but the
  /// constructor has to accept them or saving fails with:
  /// Parameter "width" not found.
  final double? width;
  final double? height;

  @override
  State<ZubiaProfile> createState() => _ZubiaProfileState();
}

class _ZubiaProfileState extends State<ZubiaProfile> {
  final ScrollController _scroll = ScrollController();
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();

  /// Null when signed out.
  Map<String, dynamic>? _user;

  bool _busy = false;

  /// Which form is open: 'join', 'signin', or neither.
  String? _form = ZubiaProfile.startWith;

  /// They were sent here from My listings, so that is where they go next.
  final bool _goOn = ZubiaProfile.startWith != null;
  bool _hide = true;
  String? _error;

  bool get _signedIn => _user != null;

  String get _displayName =>
      (_user?['fullName'] as String?) ?? (_user?['email'] as String?) ?? '';

  /// An account made in the app has a phone number and no email.
  String get _userEmail => (_user?['email'] as String?) ?? '';

  @override
  void initState() {
    super.initState();
    ZubiaProfile.startWith = null;
    ZubiaSearch.loadGeist();
    _loadLook().then((changed) {
      if (changed && mounted) setState(() {});
    });
    _SavedStore().load();
    _restore();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  /// Checks the stored token on open. An expired one is dropped quietly
  /// and the person carries on browsing signed out, because none of the
  /// four pages needs an account.
  Future<void> _restore() async {
    if (await _readToken() == null) return;
    try {
      final data = await _apiGet('/api/v1/auth/me');
      if (!mounted) return;
      setState(() => _user = data['user'] as Map<String, dynamic>?);
    } on _ApiError catch (e) {
      if (e.isUnauthorized) await _writeToken(null);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final join = _form == 'join';
      final data = join
          ? await _apiPost('/api/v1/auth/register', {
              'name': _name.text.trim(),
              'phone': _email.text.trim(),
              'password': _password.text,
            })
          : await _apiPost('/api/v1/auth/login', {
              'email': _email.text.trim(),
              'password': _password.text,
            });
      await _writeToken(data['token'] as String?);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _user = data['user'] as Map<String, dynamic>?;
        _password.clear();
        _busy = false;
        _form = null;
      });
      if (join || _goOn) ZubiaMyListings.open(context);
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _busy = false;
      });
    }
  }

  Future<void> _signOut() async {
    try {
      await http
          .delete(Uri.parse(_apiBase).resolve('/api/v1/auth/me'),
              headers: await _headers())
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      // Offline: still forget the token locally. The session row is
      // revoked next time the server hears from this device.
    }
    await _writeToken(null);
    if (!mounted) return;
    setState(() => _user = null);
  }

  double get _padH =>
      (MediaQuery.sizeOf(context).width * 0.045).clamp(16.0, 24.0);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    _ui = (mq.size.width / 390).clamp(0.86, 1.08);
    _dark = _isDark(mq);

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
          color: _tile,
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
                        bottom: mq.padding.bottom + _tabBarHeight + 34),
                    children: [
                      _hero(mq.padding.top),
                      const SizedBox(height: 14),
                      if (_signedIn) _accountCard() else _guestCard(),
                      _groupTitle('Property'),
                      _group([
                        _row(
                          icon: Icons.add_home_outlined,
                          title: 'List a property',
                          sub: 'Your first listing is free',
                          onTap: _list,
                        ),
                        _row(
                          icon: Icons.real_estate_agent_outlined,
                          title: 'Find an agent',
                          sub: 'Agencies and brokers on Zubia',
                          onTap: () => ZubiaSearch.openTab(context, 3),
                        ),
                      ]),
                      _groupTitle('Appearance'),
                      _lookPicker(),
                      _groupTitle('Help'),
                      _group([
                        _web(Icons.shield_outlined, 'Stay safe when paying',
                            'What to check before you hand over money',
                            '/help'),
                        _web(Icons.chat_bubble_outline_rounded, 'Contact us',
                            null, '/contact'),
                        _web(Icons.flag_outlined, 'Report a listing', null,
                            '/contact?topic=report'),
                      ]),
                      _groupTitle('About'),
                      _group([
                        _web(Icons.description_outlined, 'Terms of use', null,
                            '/terms'),
                        _web(Icons.lock_outline_rounded, 'Privacy', null,
                            '/privacy'),
                        _row(
                          icon: Icons.info_outline_rounded,
                          title: 'Version',
                          trailing: '0.1.0',
                        ),
                      ]),
                      if (_signedIn) ...[
                        const SizedBox(height: 22),
                        _group([
                          _row(
                            icon: Icons.logout_rounded,
                            title: 'Sign out',
                            destructive: true,
                            onTap: _confirmSignOut,
                          ),
                        ]),
                      ],
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: _TopGlass(scroll: _scroll, title: 'Profile'),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: ListenableBuilder(
                    listenable: _SavedStore(),
                    builder: (_, __) => ZubiaTabBar.at(3,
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

  /// A row that opens a page of the website.
  Widget _web(IconData icon, String title, String? sub, String path) => _row(
        icon: icon,
        title: title,
        sub: sub,
        onTap: () => _openWeb(path),
      );

  Future<void> _openWeb(String path) async {
    if (await ZubiaListing.openWeb(path) || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _toast,
        content: Text("Couldn't open the browser. Try again.",
            style: _txt(14, color: _snow)),
      ),
    );
  }

  // --- Header ------------------------------------------------------------

  Widget _hero(double top) {
    final name = _signedIn ? _displayName.trim() : '';
    final first = name.isEmpty ? '' : name.split(' ').first;
    final saved = _SavedStore().ids.length;

    return Padding(
      padding: EdgeInsets.fromLTRB(_padH, top + 18, _padH, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      first.isNotEmpty ? 'Hi, $first' : 'Welcome to Zubia',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _title(30, weight: FontWeight.w900),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _signedIn
                          ? _userEmail
                          : 'Free for anyone looking for a home. Always.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _txt(15, color: _mid, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: _brandFill, shape: BoxShape.circle),
                child: name.isEmpty
                    ? const Icon(Icons.person_rounded,
                        size: 28, color: _snow)
                    : Text(name[0].toUpperCase(),
                        style: _title(22, color: _snow)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _quick(
                  Icons.favorite_rounded,
                  saved == 0 ? 'Saved' : '$saved saved',
                  () => ZubiaSearch.openTab(context, 1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _quick(Icons.search_rounded, 'Search',
                    () => ZubiaSearch.openTab(context, 0)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quick(IconData icon, String label, VoidCallback onTap) =>
      _Pressable(
        scale: 0.97,
        onTap: onTap,
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(27),
            boxShadow: _lift,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: _brand),
              const SizedBox(width: 9),
              Text(label,
                  style: _txt(15.5, weight: FontWeight.w700, color: _ink)),
            ],
          ),
        ),
      );

  // --- Account -----------------------------------------------------------

  Widget _panel(Widget child) => Padding(
        padding: EdgeInsets.symmetric(horizontal: _padH),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: _lift,
          ),
          child: child,
        ),
      );

  Widget _accountCard() => _panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your listings', style: _title(20, weight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('See who is looking. Change the price or photos.',
                style: _txt(14.5, color: _mid, height: 1.45)),
            const SizedBox(height: 16),
            _button('My listings', true, () => ZubiaMyListings.open(context)),
          ],
        ),
      );

  /// Signed out. Who an account is for comes first and the form second,
  /// because most people here are looking for a home and need neither.
  Widget _guestCard() => _panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Agent or owner?', style: _title(20, weight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
              _form == 'join'
                  ? 'Free. List a place and get calls and WhatsApp messages.'
                  : 'Looking for a place? You do not need an account.',
              style: _txt(14.5, color: _mid, height: 1.45),
            ),
            const SizedBox(height: 16),
            if (_form == null)
              Row(
                children: [
                  Expanded(
                    child: _button(
                        'Create account', true, () => _show('join')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _button('Sign in', false, () => _show('signin')),
                  ),
                ],
              )
            else
              _fields(),
          ],
        ),
      );

  Widget _button(String label, bool filled, VoidCallback? onTap,
          {bool busy = false}) =>
      _Pressable(
        scale: 0.98,
        onTap: onTap,
        child: Container(
          height: 52,
          width: double.infinity,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: filled ? _brandFill : _brandPale,
            borderRadius: BorderRadius.circular(26),
          ),
          child: busy
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.2, color: _snow),
                )
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label,
                      style: _txt(15.5,
                          weight: FontWeight.w700,
                          color: filled ? _snow : _brand)),
                ),
        ),
      );

  void _show(String form) => setState(() {
        _form = form;
        _error = null;
      });

  /// Straight to the page when signed in, or to the form that gets there.
  void _list() {
    if (_signedIn) {
      ZubiaMyListings.open(context);
      return;
    }
    _show('join');
    _scroll.animateTo(0,
        duration: const Duration(milliseconds: 320), curve: _ease);
  }

  static bool _isPhone(String v) =>
      RegExp(r'^(256|0)?[37]\d{8}$')
          .hasMatch(v.replaceAll(RegExp(r'[^0-9]'), ''));

  Widget _fields() {
    final join = _form == 'join';
    return AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (join) ...[
                _Field(
                  key: const ValueKey('name'),
                  controller: _name,
                  hint: 'Your name or agency',
                  autofill: const [AutofillHints.name],
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Enter your name.'
                      : null,
                ),
                const SizedBox(height: 10),
              ],
              _Field(
                key: ValueKey(join ? 'phone' : 'login'),
                controller: _email,
                hint: join ? 'WhatsApp number' : 'Phone or email',
                keyboardType:
                    join ? TextInputType.phone : TextInputType.emailAddress,
                autofill: join
                    ? const [AutofillHints.telephoneNumber]
                    : const [AutofillHints.username],
                validator: (v) =>
                    _isPhone(v ?? '') || (!join && (v ?? '').contains('@'))
                        ? null
                        : join
                            ? 'Use a number like 0772 123 456.'
                            : 'Check that number or email.',
              ),
              const SizedBox(height: 10),
              _Field(
                key: ValueKey(join ? 'new' : 'password'),
                controller: _password,
                hint: join ? 'Password, 10 or more letters' : 'Password',
                obscure: _hide,
                suffix: Semantics(
                  button: true,
                  label: _hide ? 'Show password' : 'Hide password',
                  child: IconButton(
                    onPressed: () => setState(() => _hide = !_hide),
                    icon: Icon(
                        _hide
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 21,
                        color: _mid),
                  ),
                ),
                autofill: join
                    ? const [AutofillHints.newPassword]
                    : const [AutofillHints.password],
                validator: (v) => (v == null || v.isEmpty)
                    ? 'Enter your password.'
                    : join && v.length < 10
                        ? 'Use 10 or more letters or numbers.'
                        : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline_rounded,
                        size: 17, color: _ember),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(_error!,
                          style: _txt(13.5, color: _ember, height: 1.4)),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              _button(join ? 'Create account' : 'Sign in', true,
                  _busy ? null : _submit,
                  busy: _busy),
              const SizedBox(height: 8),
              _button(join ? 'I have an account' : 'Create account', false,
                  () => _show(join ? 'signin' : 'join')),
            ],
          ),
        ),
      );
  }

  // --- Appearance --------------------------------------------------------

  Widget _lookPicker() {
    const looks = [
      ('auto', 'Auto', Icons.brightness_auto_outlined),
      ('light', 'Light', Icons.light_mode_outlined),
      ('dark', 'Dark', Icons.dark_mode_outlined),
    ];
    final at = looks.indexWhere((l) => l.$1 == _look).clamp(0, 2);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: _padH),
      child: Container(
        height: 56,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: _lift,
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 320),
              curve: _ease,
              alignment: Alignment(at - 1.0, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / 3,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _brandFill,
                    borderRadius: BorderRadius.circular(23),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final (value, label, icon) in looks)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: value == _look,
                      child: _Pressable(
                        onTap: () => _setLook(value),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(icon,
                                    size: 18,
                                    color: value == _look ? _snow : _mid),
                                const SizedBox(width: 7),
                                Text(label,
                                    style: _txt(15,
                                        weight: FontWeight.w700,
                                        color:
                                            value == _look ? _snow : _ink)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setLook(String value) async {
    if (value == _look) return;
    setState(() => _look = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lookKey, value);
  }

  // --- Grouped rows ------------------------------------------------------

  Widget _groupTitle(String t) => Padding(
        padding: EdgeInsets.fromLTRB(_padH + 2, 26, _padH, 10),
        child: Text(t, style: _title(19, weight: FontWeight.w800)),
      );

  Widget _group(List<Widget> rows) => Padding(
        padding: EdgeInsets.symmetric(horizontal: _padH),
        child: Container(
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: _lift,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: EdgeInsets.only(left: 66),
                    child:
                        Divider(height: 1, thickness: 1, color: _hairline),
                  ),
                rows[i],
              ],
            ],
          ),
        ),
      );

  Widget _row({
    required IconData icon,
    required String title,
    String? sub,
    String? trailing,
    bool destructive = false,
    VoidCallback? onTap,
  }) {
    final color = destructive ? _ember : _ink;

    return _PressRow(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: destructive ? _emberPale : _brandPale,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child:
                  Icon(icon, size: 18, color: destructive ? _ember : _brand),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          _txt(16, weight: FontWeight.w600, color: color)),
                  if (sub != null)
                    Text(sub,
                        maxLines: 2,
                        style: _txt(13.5, color: _mid, height: 1.35)),
                ],
              ),
            ),
            if (trailing != null)
              Text(trailing,
                  style: _txt(14, weight: FontWeight.w600, color: _mid))
            else if (onTap != null && !destructive)
              Icon(Icons.chevron_right_rounded,
                  size: 20, color: _light),
          ],
        ),
      ),
    );
  }

  // --- Confirm -----------------------------------------------------------

  /// Two stacked full-width buttons rather than a dialog with two small
  /// ones side by side — on a phone the destructive choice should not
  /// be a thumb-width away from the safe one.
  void _confirmSignOut() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SafeArea(
        child: Container(
          margin: const EdgeInsets.all(10),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: _hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 18),
              Text('Sign out?', style: _title(19), textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(
                "You'll need to sign in again to manage your listings. Your "
                'saved places stay on this phone either way.',
                textAlign: TextAlign.center,
                style: _txt(13.5, color: _mid, height: 1.45),
              ),
              const SizedBox(height: 20),
              _Pressable(
                scale: 0.98,
                onTap: () {
                  Navigator.pop(ctx);
                  _signOut();
                },
                child: Container(
                  height: 50,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _emberFill,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Text('Sign out',
                      style:
                          _txt(15, weight: FontWeight.w600, color: _snow)),
                ),
              ),
              const SizedBox(height: 8),
              _Pressable(
                scale: 0.98,
                onTap: () => Navigator.pop(ctx),
                child: Container(
                  height: 50,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _tile,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Text('Cancel',
                      style: _txt(15, weight: FontWeight.w600, color: _ink)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
