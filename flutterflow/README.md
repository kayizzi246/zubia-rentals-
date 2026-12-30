# Zubia — FlutterFlow custom widgets

Five pages and the tab bar they share, each a FlutterFlow **custom
widget**.
Every one talks directly to the Next.js app in [`../web`](../web) over its
`/api/v1` endpoints, so the phone and the website always show the same
listings, the same prices and the same move-in costs.

| File | Widget class | What it is |
|---|---|---|
| `search.dart` | `ZubiaSearch` | **The page the app opens on.** Map, results sheet, filters |
| `listing.dart` | `ZubiaListing` | One listing in full, with the enquiry form |
| `agents.dart` | `ZubiaAgents` | Find an agent: the directory, and each agent's own page |
| `saved.dart` | `ZubiaSaved` | The listings hearted on this phone |
| `profile.dart` | `ZubiaProfile` | Sign-in, and the way to help and listing a property |
| `tab_bar.dart` | `ZubiaTabBar` | The liquid glass tab bar. Not a page: the four tabs show it themselves |

**Four tabs: Search, Agents, Saved, Profile.** Search leads, the way the big
property apps do it — they have no "home" tab either, because the map
and the search field *are* the home screen. Listing is reached by
tapping a card, so it is a page but never a tab.

Set `ZubiaSearch` on your initial FlutterFlow page. `ZubiaSearch` also
hosts `openTab`, so every other page depends on it.

**The widgets refer to each other, so none compiles until all six
exist.** Adding `ZubiaTabBar` to a project that has the five pages: create
it first, with its three packages, then paste the new code over Search,
Agents, Saved and Profile. Those four name `ZubiaTabBar` and will not
build without it. Listing has no tab bar and does not change.

---

## 1. Before you paste anything

### Add the pub packages

FlutterFlow → **Settings → App Settings → Pub Dependencies**. Add:

Each custom widget has its own **Dependencies** box. Put the package in
the box of every widget that needs it.

| Package | Used for | Needed by |
|---|---|---|
| `http` | every API call | the five pages |
| `cached_network_image` | listing photos, cached on disk | search, listing, saved, agents |
| `shared_preferences` | the saved-listing ids | the five pages |
| `google_fonts: ^9.0.0` | **Geist**, the website's typeface | **all six** |
| `liquid_glass_widgets: ^1.35.0` | the glass of the tab bar. Needs Flutter 3.41 | **tab_bar only** |
| `flutter_map: ^8.3.2` | the map on the landing page | **search only** |
| `latlong2: ^0.10.1` | `LatLng` for the map | **search only** |
| `share_plus: ^13.3.1` | sharing a listing's link | search, listing |
| `url_launcher: ^6.3.3` | Call, WhatsApp, the map, website pages | **listing only** (Profile and Agents go through `ZubiaListing.openWeb`) |
| `flutter_secure_storage: ^9.2.2` | the session token | **profile only** |

Every one of these is in use. The build fails with `Couldn't resolve
the package …` for any that is missing from the box of a widget that
imports it, and FlutterFlow will not tell you which widget — so when
that error appears, check this table rather than guessing.

- **`google_fonts` goes in all six boxes.** Every widget has its own
  `_font()`; they cannot share one, because FlutterFlow compiles each
  custom widget separately.

  It fetches Geist once and caches it on the device. A cold first
  launch with no network falls back to the system font for that
  session and picks Geist up next time — legible, not blank.

  > **The code calls `GoogleFonts.getFont('Geist')`, not
  > `GoogleFonts.geist`. Leave it that way.** `GoogleFonts.geist` is a
  > generated static member that only exists in versions of the package
  > regenerated since Geist was published. FlutterFlow resolved an older
  > one and the build died at compile time on all four widgets:
  >
  > ```
  > Error: Member not found: 'GoogleFonts.geist'.
  > ```
  >
  > `getFont()` takes the family as a string, so it compiles against any
  > version. If the version FlutterFlow resolves has no Geist in its
  > manifest it throws at runtime, and `_font()` catches that and hands
  > back the system font instead — the app still runs, it just looks
  > like it did before Geist. Pin `^9.0.0` if you want the real thing.

- **`url_launcher` needs one line of Android config** that pub cannot
  add for you. Without it `launchUrl` returns false on Android 11 and
  later and Call, WhatsApp and the map quietly do nothing. In
  `android/AndroidManifest.xml`, as a direct child of `<manifest>`:

  ```xml
  <queries>
    <intent>
      <action android:name="android.intent.action.DIAL" />
      <data android:scheme="tel" />
    </intent>
    <intent>
      <action android:name="android.intent.action.VIEW" />
      <data android:scheme="https" />
    </intent>
  </queries>
  ```

  The app handles the refusal anyway — it copies the number and says
  so — but that is the fallback, not the behaviour you want.

The rest:

- **`flutter_map` and `latlong2` both go in `ZubiaSearch`'s box.**
  latlong2 is not optional: flutter_map depends on it but does not
  re-export `LatLng`, so importing it directly needs its own entry.

> **latlong2 must be imported with a prefix.** FlutterFlow's
> `flutter_flow_util.dart` re-exports its own
> `flutter_flow/lat_lng.dart`, which declares a *different* class also
> called `LatLng`. A plain import makes the name ambiguous and every use
> of it fails to compile. `search.dart` imports it `as ll` and writes
> `ll.LatLng` throughout; keep it that way.
- **`flutter_secure_storage` goes in `ZubiaProfile`'s box.** It is not
  interchangeable with `shared_preferences` — see §5.

### Previewing the listing page in Test Mode

`ZubiaListing` shows ONE listing, and whoever navigates to it decides
which, by setting `ZubiaListing.openId` just before the push. Opened on
its own — which is what Test Mode does when you preview its page —
nothing has set it, so there is no listing to show.

It used to ask the server for `/api/v1/listings/` with the id missing
and a trailing slash. Next answers that with a 308 redirect to the
collection, and in a browser a redirect has to pass the CORS check
itself; that one carries no headers, so the request died and the screen
said **"Can't reach Zubia. Check your connection."** Which sent me
looking at the network, the deployment and the API — none of which were
wrong.

Now it says "No listing chosen" and offers Search. **Open a listing by
tapping a card in Search**, which sets the id and navigates; that is the
path the app actually uses, and it works in Test Mode.

The widget takes no listing parameter on purpose: every constructor
parameter has to be declared by hand in FlutterFlow's Parameters panel,
and one that is left out fails the save with *Parameter "x" not found*.
The static costs nothing to paste.

### Dart version: no repeated `_` parameters

FlutterFlow compiles with an older Dart than a current local SDK.
Dart 3.7 allowed several parameters in one signature to all be named
`_`; before that it is a redeclaration error:

```
Error: '_' is already declared in this scope.
  placeholder: (_, _) => const ColoredBox(color: _tile),
```

So these files use `(_, __)` and `(_, __, ___)` throughout. A modern
`dart analyze` will suggest "Unnecessary use of multiple underscores.
Try using '_'" — **ignore it, and do not apply that fix.** It is
correct for the SDK on your machine and it breaks the FlutterFlow
build.

### Before real users: your own map tiles

The map points at OpenStreetMap's public tile servers, which are free
and need no key. Their usage policy is aimed at modest, non-commercial
traffic, so **swap `_tileUrl` in `search.dart` for your own tile source
or a paid provider before launch**, or the tiles will be cut off.

Tiles are also the heaviest thing this app downloads, on connections
paid for by the megabyte. The map opens at one sensible zoom and the
results sheet covers most of it on purpose, so an ordinary search
fetches one screen of tiles and no more.

**The attribution is not optional.** OpenStreetMap's licence requires
the data to be credited wherever the map is shown, which is what the
`© OpenStreetMap` chip above the sheet is for. If you move to another
tile source, credit that one instead — do not simply delete it.

### Tuning the map's colour

Raw OSM tiles are bright: green parks, yellow trunk roads, pink
motorways. A price pin lands on them invisibly, so the tiles go through
a colour matrix and the pins carry the only strong colour on screen —
which is how every property app does it.

Four constants at the top of `search.dart` control it:

```dart
const _MapStyle _mapStyle = _MapStyle.muted;  // muted | standard
const double _mapColour   = 0.45;  // 0 = grey, 1 = OSM's own palette
const double _mapBright   = 1.06;  // lifts the map toward white
const double _mapContrast = 0.93;  // flattens it behind the pins
```

There is no pale tile server behind this — it is OSM's ordinary tiles
with the colour pulled out on the device. The website does exactly the
same thing with a CSS filter (`.zb-map--muted .leaflet-tile-pane` in
`web/app/globals.css`), and **the three numbers are deliberately the
same on both.** Change one, change the other, or the phone and the
site stop looking like the same product.

CSS runs `saturate`, `contrast` and `brightness` as three passes;
Flutter takes a single 4×5 matrix, so `_mapFilter` composes them by
hand into one. The arithmetic and why it is equivalent are written out
above that getter.

Turn `_mapColour` up if you want more of the city legible, down for a
quieter backdrop. The filter is applied to the tile layer only, never
to the whole map — filtering the markers too would wash the price pins
out along with everything else.

A filter can lighten and desaturate, but it cannot recolour one map
feature on its own. OSM's trunk roads are warm, so they come out pale
cream rather than the cool blue-grey that Google's greyscale style
gives them. Closing that last gap needs vector tiles with a custom
theme (MapTiler, Protomaps) — the same move the tile `TODO` already
calls for.

`cached_network_image` matters more than it looks: photos are the
heaviest thing the app downloads, and data here is paid for by the
megabyte. `flutter_secure_storage` is not interchangeable with
`shared_preferences` — see §5.

### Point the widgets at your server

Each file opens with one line, just under the imports:

```dart
const String _apiBase = 'https://zubia-rentals.vercel.app';
```

Change it in **all five files** — they must agree.

| Where the app runs | What `_apiBase` should be |
|---|---|
| FlutterFlow web preview, server on your laptop | `http://localhost:3001` |
| Android emulator, server on your laptop | `http://10.0.2.2:3001` |
| iOS simulator, server on your laptop | `http://localhost:3001` |
| A real phone, server on your laptop | `http://<your-laptop-LAN-ip>:3001` |
| Production | `https://zubia-rentals.vercel.app` (what the files ship with) |

`10.0.2.2` is the Android emulator's alias for the host machine;
`127.0.0.1` inside the emulator is the emulator itself. Getting this
wrong is the commonest reason a new app cannot see a server the browser
on the same machine can.

> The port is **3001** and not 3000 only because something else was
> holding 3000 when this was set up. Check what `npm run dev` actually
> printed in `../web` and use that.

---

## 2. Creating each widget

For each file: **Custom Code → + Add → Widget**, name it exactly the
class name in the table above, then replace the whole editor contents
with the file.

FlutterFlow regenerates the import header at the top:

```dart
// Automatic FlutterFlow imports
import '/backend/backend.dart';
...
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!
```

Leave that block alone. Everything below it is the widget.

### Parameters to declare: none

The five page widgets take **no parameters** beyond `width` and
`height`, which FlutterFlow fills in from the canvas itself. Nothing to
declare, no actions to wire up. Paste each one, drop it on a blank page
at full size, and it works. `ZubiaTabBar` takes none either, and does not
go on a page at all.

There are no exceptions: all six widgets take `width` and `height` and
nothing else.

> **Leave "Width and Height" switched on.** Every widget here accepts
> `width` and `height` for exactly that reason. Switching it off, or
> removing those two from the constructor, produces
> `Parameter "width" not found.` when you save.

### Replacing an earlier version of a widget

FlutterFlow keeps the parameter list you declared last time and checks
the new code against it. Pasting these files over an older version will
fail to save until the stale entries are gone.

In **Define Parameters**, delete everything except `width` and `height`
— that means `activeIndex`, `savedCount`, `onHome`, `onSearch`,
`onSaved`, `onProfile`, `onOpenSearch`, `onOpenListing`, `onHomeTap`,
`onSearchTap`, `onSavedTap`, `onProfileTap`, `onBack`, `initialType` and
`listingId`, wherever each appears.

A dialog saying `Parameter "x" not found. Are you sure you want to save?`
is naming a declaration you still need to delete. Cancel, remove it, and
save again — saying "Yes, Save" leaves a declaration pointing at a
constructor argument that no longer exists.

### How they reach each other, with no parameters

Everything happens in code — but **only through statics on the widget
classes**, and that detail is not optional.

FlutterFlow generates `custom_code/widgets/index.dart` as a list of
`export 'zubia_listing.dart' show ZubiaListing;` lines. The `show` means
**the widget class is the only thing that crosses from one custom widget
file to another**. A top-level function or variable is invisible, and the
build fails with `The setter 'x' isn't defined` / `The method 'x' isn't
defined`.

So everything shared hangs off a class:

| Member | Lives on | Set by | Read by |
|---|---|---|---|
| `ZubiaListing.openId` | `listing.dart` | Search and Saved, before navigating | `ZubiaListing` on open |
| `ZubiaSearch.openType` | `search.dart` | whoever opens a typed search | `ZubiaSearch` on open |
| `ZubiaSearch.openTab(context, i)` | `search.dart` | every tab bar. 0 Search, 1 Saved, 2 Profile, 3 Agents | — |
| `ZubiaTabBar.at(slot, dark:, saved:)` | `tab_bar.dart` | Search, Agents, Saved and Profile. Left to right: 0 Search, 1 Agents, 2 Saved, 3 Profile | — |
| `ZubiaAgents.openAgent(context, name)` | `agents.dart` | the seller on a listing | — |
| `ZubiaListing.openWeb(path)` | `listing.dart` | Profile's rows, e.g. `'/help'`; Agents, for `tel:` and WhatsApp | — |

```dart
ZubiaListing.openId = l.id;
Navigator.of(context).push(
  MaterialPageRoute(builder: (_) => const ZubiaListing()),
);
```

`openTab` lives on `ZubiaSearch` because Search is the page the app
opens on and is always present. It uses `pushReplacement`, so tapping
Search from Saved lands on Search instead of stacking a second Search on
top of it. Opening a listing uses a plain `push`, so the back button
returns where you were.

### The import header

FlutterFlow writes the header itself, and it only lists files your
project actually has. A project with no backend configured has no
`lib/backend/`, so these three lines must **not** be there:

```dart
import '/backend/backend.dart';              // only with a backend
import '/backend/schema/structs/index.dart';  // only with a backend
import '/custom_code/actions/index.dart';     // only with custom actions
```

Leaving them in gives `Error reading 'lib/backend/backend.dart' (No such
file or directory)`. The files here ship with only the four lines that
always exist. If your project does have a backend, let FlutterFlow
regenerate the header rather than pasting one in.

Each page places `ZubiaTabBar` with its own tab already selected, so
there is no shared scaffold to build.

---

## 3. What each page asks the web app for

| Page | Request |
|---|---|
| Search | `GET /api/v1/listings?…filters…&limit=30&offset=…` and `GET /api/v1/meta` |
| Search (count on the button) | `GET /api/v1/listings?…&limit=1` — `total` is what is wanted |
| Listing | `GET /api/v1/listings/{id}`, then `GET /api/v1/listings?type=…&limit=60` for similar places |
| Listing (enquiry) | `POST /api/v1/messages` |
| Agents | `GET /api/v1/agents`, filtered on the phone |
| One agent | `GET /api/v1/listings?seller={name}` |
| Saved | `GET /api/v1/listings/{id}` once per saved id |
| Profile | `POST /api/v1/auth/login`, `GET /api/v1/auth/me`, `DELETE /api/v1/auth/me` |

Every response is wrapped as `{ data }` or `{ error }`. The widgets
unwrap it and show the server's own `error.message` rather than a status
code — that wording already distinguishes a wrong password from
"accounts are not switched on yet" from a rate limit.

The filter names in `search.dart` (`q`, `district`, `max`, `beds`,
`title`, `unit`, `sc`, `movein`) are the same ones `web/lib/search.ts`
parses, so a search built in the app and one built on the website mean
exactly the same thing.

---

## 4. CORS, for web builds only

A web build is a different origin from the API, and without the right
headers the browser blocks every response — and reports it as a network
failure, which looks exactly like the server being down. Native Android
and iOS builds never hit this; CORS is a browser rule.

[`../web/proxy.ts`](../web/proxy.ts) already allows any `localhost` or
`127.0.0.1` origin **outside production**. Before shipping a web build
on a real domain, add that one origin there. Do not reach for a
wildcard: it would let any site on the internet call this API using its
visitors' sessions.

---

## 5. Two things not to "simplify"

**The session token is in the Keychain / Keystore, not preferences.**
`profile.dart` uses `flutter_secure_storage` for it deliberately. It is
a bearer credential; anything that can read app preferences could
otherwise sign in as that person. Saved listing ids are fine in
`shared_preferences` because they are not credentials.

**Saved listings stay on the phone.** Only ids are stored, never whole
listings, so a price that changed or a listing that was taken down is
never remembered wrongly. Nothing about what someone is searching for
reaches the server until they enquire about a particular listing — in a
market where a landlord knowing you are desperate changes the price,
that is not a small thing. The trade-off is honest: saved listings do
not follow you to a new phone.

---

## 6. Two lints you will see, and why they stay

Analysed on Flutter 3.47-dev these files report 115 info-level lints and
**no errors or warnings**. All of them are one of two rules:

- **`deprecated_member_use` (83)** — `withOpacity`, whose replacement
  `withValues` arrived in Flutter 3.27.
- **`unnecessary_underscores` (32)** — wants `(_, _)` instead of
  `(_, __)`. Duplicate `_` parameters only became legal in Dart 3.7.

Both older forms still compile — `withOpacity` is deprecated, not
removed — so the files build as they are. They are kept because they
also work on a project pinned to an older Flutter, where the modern
forms would not.

> **Correction to an earlier note:** this section first claimed that
> modernising either one would break "the SDK that matters". That was
> wrong. FlutterFlow 7.2 ships Flutter 3.47.1, which supports
> `withValues` and `(_, _)` perfectly well, so you may switch to them
> if you never intend to open these files on an older SDK. Nothing
> about the current code is broken either way.

---

## 7. The map and the results sheet

The landing page is a map with the results over it, the way the big
property apps open.

- **Pins carry the price**, not a dot. On a map of rentals the number is
  the whole reason to look.
- **The sheet snaps** to three stops: 28% leaves the map readable, 60%
  is the default, the top one covers it for reading through a list. The same
  screen serves someone browsing an area and someone comparing places.
- **The map re-centres** on the middle pin after each search, in the
  strip above the sheet, at a zoom that fits the nearest half. Not a
  fitted bounding box: one listing 200km away would otherwise zoom out
  until every pin in Kampala sat on top of the others.
- **Quick filters** sit under the count (`_quickRow`). The count and
  Sort stay pinned while the list scrolls.
- **Rotation is off.** People spin a map by accident with two fingers
  and then cannot find north again.
- **A listing with no coordinates** is left off the map rather than
  dropped at 0,0 in the Gulf of Guinea. It still appears in the list.

The listing page draws its own small map (`_TileMap`) from the same
tiles and the same colours, without flutter_map, so its Dependencies box
does not change. It loads only when somebody scrolls near it.

## 8. The design system

Tokens, type and press behaviour are duplicated at the top of
every file — each widget has to compile on its own when pasted into
FlutterFlow. The blocks are identical; if you change one, change all
five.

- **White cards on an off-white page**, each with the same soft lift
  (`_lift`), as on the website.
- **Glass for what floats** (`_Glass`): the bars at the top
  once you scroll, the controls over the map and the buttons on a
  listing. Never behind a paragraph, and never on every card in a list:
  each blur is work for a cheap phone. It turns solid when the phone's
  "Increase contrast" setting is on.
- **The tab bar** (`ZubiaTabBar`) is `GlassTabBar` from the
  `liquid_glass_widgets` package, frosted more than it comes so the page
  does not run into the tab names. Its lens marks the open tab, slides to
  the next one while the pages change, and can be dragged. A `Hero`
  carries it from one page to the next. It measures the phone and draws
  simpler glass on a slow one.
- **Light and dark** follow the phone, or the choice under Appearance in
  Profile, kept on the phone as `zubia.look`. Every colour is a getter
  that asks `_dark`, so none of them can sit inside a `const`. White
  words on green are `_snow`, and the green behind them `_brandFill`;
  `_white` and `_brand` change in the dark.
- **Colours** are Zubia's, matching `web/app/globals.css` — green at
  three depths (`#1c771d` / `#124e13` / `#edf7ed`), a warm
  off-white page (`#f8f7f3`), clay (`#A8441F`) as the supporting hue,
  ember reserved for destructive actions so it keeps its meaning.
- **No amber in the app.** Every main button is the primary green. On
  the website amber is kept for listing a property and paying for a plan.
- **Type** is Geist, as on the website, and tightens as it gets larger.
- **Every tap responds**: buttons and cards scale, list rows tint.
- **Loading shows skeletons, not spinners.** A spinner says "wait"; a
  card-shaped block says "cards, shortly".
