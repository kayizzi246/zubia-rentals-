// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as lg;

// ═══════════════════════════════════════════════════════════════
//  ZUBIA'S TAB BAR
//
//  Liquid glass, from the liquid_glass_widgets package. Search, Agents,
//  Saved and Profile all show this one bar, so the package is a
//  dependency of this widget only and the bar changes in one place.
//
//  The pages place it with ZubiaTabBar.at. There is nothing to drop on
//  the canvas and no parameter to fill in.
// ═══════════════════════════════════════════════════════════════

const double _height = 64;
const Color _clay = Color(0xFFA8441F);
const Color _snow = Color(0xFFFFFFFF);

Color _brand(bool dark) =>
    dark ? const Color(0xFF7CCB7E) : const Color(0xFF1C771D);
Color _ink(bool dark) =>
    dark ? const Color(0xFFD0DAD4) : const Color(0xFF26443A);
Color _panel(bool dark) =>
    dark ? const Color(0xFF1A211D) : const Color(0xFFFFFFFF);

/// Apple's glass, frosted more. As it comes, the page's own words show
/// through and run into the tab names.
lg.LiquidGlassSettings _glass(bool dark) => dark
    ? lg.LiquidGlassSettings.ios27Dark
        .copyWith(glassColor: const Color(0xC21A211D), frost: 18)
    : lg.LiquidGlassSettings.ios27Light
        .copyWith(glassColor: const Color(0xC7FCFCFA), frost: 18);

/// What marks the tab you are on.
Color _lens(bool dark) =>
    dark ? const Color(0x2E7CCB7E) : const Color(0x211C771D);

/// Null until the first label has found out.
bool? _geistAvailable;

/// Geist, or the phone's own font. FlutterFlow can resolve a google_fonts
/// from before Geist was added, and asking that one for it throws. The
/// error box then covers the whole page.
TextStyle _label(double size, FontWeight weight, [Color? color]) {
  final base = TextStyle(
      fontSize: size, fontWeight: weight, color: color, height: 1.1);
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

const List<(IconData, IconData, String)> _tabs = [
  (Icons.search_rounded, Icons.search_rounded, 'Search'),
  (Icons.real_estate_agent_outlined, Icons.real_estate_agent, 'Agents'),
  (Icons.favorite_border_rounded, Icons.favorite_rounded, 'Saved'),
  (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
];

/// What [ZubiaSearch.openTab] calls each of them, left to right.
const List<int> _pages = [0, 3, 1, 2];

/// The package has to load its shaders once before it can draw.
class _Boot {
  static bool ready = false;
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= _run();

  static Future<void> _run() async {
    try {
      await lg.LiquidGlassWidgets.initialize();
    } catch (e) {
      debugPrint('Liquid glass: $e');
    }
    ready = true;
  }
}

/// Stateful like the five pages, though it keeps no state: FlutterFlow
/// answered "No widget found" when it was not.
class ZubiaTabBar extends StatefulWidget {
  const ZubiaTabBar({super.key, this.width, this.height});

  /// FlutterFlow fills these in from the canvas when "Width and Height"
  /// is switched on. They are not something to wire up.
  final double? width;
  final double? height;

  /// The bar on a page. [slot] counts from the left: 0 Search, 1 Agents,
  /// 2 Saved, 3 Profile. [saved] is the number on the heart.
  static Widget at(int slot, {bool dark = false, int saved = 0}) =>
      _Bar(slot: slot, dark: dark, saved: saved);

  @override
  State<ZubiaTabBar> createState() => _ZubiaTabBarState();
}

class _ZubiaTabBarState extends State<ZubiaTabBar> {
  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.width,
        height: widget.height,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: _Bar(
              slot: 0,
              dark: MediaQuery.platformBrightnessOf(context) ==
                  Brightness.dark,
              saved: 0),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════
//  FROM ONE PAGE TO THE NEXT
//
//  Each tab is its own page with its own bar, so the lens has to cross
//  from one bar to the other. A Hero does it: Flutter lifts the bar
//  above both pages while they swap, and the lifted one starts on the
//  old tab and moves to the new.
// ═══════════════════════════════════════════════════════════════
class _Bar extends StatefulWidget {
  const _Bar({required this.slot, required this.dark, required this.saved});

  final int slot;
  final bool dark;
  final int saved;

  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> {
  /// Where the lens is. Only a drag moves it off this page's own tab.
  late int _at = widget.slot;

  Offset? _down;
  bool _dragged = false;
  bool _leaving = false;

  Future<void> _open(int slot) async {
    if (_leaving) return;
    if (slot == widget.slot) {
      if (_at != slot) setState(() => _at = slot);
      return;
    }
    _leaving = true;
    HapticFeedback.selectionClick();
    if (_dragged) {
      // The finger has already carried the lens there. Let it settle.
      setState(() => _at = slot);
      await Future<void>.delayed(const Duration(milliseconds: 180));
      if (!mounted) return;
    }
    unawaited(ZubiaSearch.openTab(context, _pages[slot]));
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            12, 0, 12, math.max(MediaQuery.paddingOf(context).bottom, 12)),
        child: Listener(
          onPointerDown: (e) {
            _down = e.position;
            _dragged = false;
          },
          onPointerMove: (e) {
            final from = _down;
            if (from != null && (e.position.dx - from.dx).abs() > 18) {
              _dragged = true;
            }
          },
          child: Hero(
            tag: 'zubia-tab-bar',
            flightShuttleBuilder: _flight,
            child: _Face(
                at: _at,
                dark: widget.dark,
                saved: widget.saved,
                onOpen: _open),
          ),
        ),
      );

  static Widget _flight(BuildContext context, Animation<double> animation,
      HeroFlightDirection direction, BuildContext from, BuildContext to) {
    final a = (from.widget as Hero).child as _Face;
    final b = (to.widget as Hero).child as _Face;
    return _Crossing(
        from: MediaQuery.disableAnimationsOf(context) ? b.at : a.at, to: b);
  }
}

class _Crossing extends StatefulWidget {
  const _Crossing({required this.from, required this.to});

  final int from;
  final _Face to;

  @override
  State<_Crossing> createState() => _CrossingState();
}

class _CrossingState extends State<_Crossing> {
  late int _at = widget.from;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _at = widget.to.at);
    });
  }

  @override
  Widget build(BuildContext context) =>
      _Face(at: _at, dark: widget.to.dark, saved: widget.to.saved);
}

// ═══════════════════════════════════════════════════════════════
//  THE GLASS
// ═══════════════════════════════════════════════════════════════
class _Face extends StatefulWidget {
  const _Face(
      {required this.at,
      required this.dark,
      required this.saved,
      this.onOpen});

  final int at;
  final bool dark;
  final int saved;
  final ValueChanged<int>? onOpen;

  @override
  State<_Face> createState() => _FaceState();
}

class _FaceState extends State<_Face> {
  @override
  void initState() {
    super.initState();
    if (!_Boot.ready) {
      _Boot.load().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  void _open(int slot) => widget.onOpen?.call(slot);

  @override
  Widget build(BuildContext context) {
    final dark = widget.dark;
    return SizedBox(
      height: _height,
      child: Material(
        type: MaterialType.transparency,
        child: !_Boot.ready
            ? _plain()
            : lg.LiquidGlassWidgets.wrap(
                // Zubia's own light or dark, not the phone's: somebody may
                // have chosen the other one in Profile.
                brightnessResolver: (_) =>
                    dark ? Brightness.dark : Brightness.light,
                // Measures the phone and draws simpler glass on a slow one.
                adaptiveQuality: true,
                child: lg.GlassTabBar.bottom(
                  selectedIndex: widget.at,
                  onTabSelected: _open,
                  tabs: [
                    for (var i = 0; i < _tabs.length; i++)
                      lg.GlassTab(
                        icon: _icon(i, _tabs[i].$1),
                        activeIcon: _icon(i, _tabs[i].$2),
                        label: _tabs[i].$3,
                      ),
                  ],
                  // The package puts 20 around the bar unless told not to.
                  horizontalPadding: 0,
                  verticalPadding: 0,
                  barHeight: _height,
                  settings: _glass(dark),
                  indicatorColor: _lens(dark),
                  iconSize: 24,
                  iconLabelSpacing: 3,
                  selectedIconColor: _brand(dark),
                  selectedLabelColor: _brand(dark),
                  unselectedIconColor: _ink(dark),
                  unselectedLabelColor: _ink(dark),
                  selectedLabelStyle: _label(11, FontWeight.w700),
                  unselectedLabelStyle: _label(11, FontWeight.w600),
                ),
              ),
      ),
    );
  }

  /// The heart carries how many homes are saved.
  Widget _icon(int i, IconData icon) {
    final count = i == 2 ? widget.saved : 0;
    if (count == 0) return Icon(icon);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon),
        Positioned(
          left: 14,
          top: -5,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1),
            constraints: const BoxConstraints(minWidth: 17),
            decoration: BoxDecoration(
              color: _clay,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: _panel(widget.dark), width: 1.5),
            ),
            alignment: Alignment.center,
            child: Text(count > 99 ? '99+' : '$count',
                style: _label(9.5, FontWeight.w700, _snow)),
          ),
        ),
      ],
    );
  }

  /// The same bar without the glass, for the moment before it loads.
  Widget _plain() => DecoratedBox(
        decoration: BoxDecoration(
          color: _panel(widget.dark).withOpacity(0.9),
          borderRadius: BorderRadius.circular(_height / 2),
        ),
        child: Row(
          children: [
            for (var i = 0; i < _tabs.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _open(i),
                  child: IconTheme(
                    data: IconThemeData(size: 24, color: _tint(i)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _icon(i, i == widget.at ? _tabs[i].$2 : _tabs[i].$1),
                        const SizedBox(height: 3),
                        Text(_tabs[i].$3,
                            maxLines: 1,
                            style: _label(11, FontWeight.w600, _tint(i))),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      );

  Color _tint(int i) => i == widget.at ? _brand(widget.dark) : _ink(widget.dark);
}
