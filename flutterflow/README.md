# Zubia — FlutterFlow custom widgets

Six pages and the tab bar they share, each a FlutterFlow **custom
widget**.
Every one talks directly to the Next.js app in [`../web`](../web) over its
`/api/v1` endpoints, so the phone and the website always show the same
listings, the same prices and the same move-in costs.

| File | Widget class | What it is |
|---|---|---|
| `search.dart` | `ZubiaSearch` | **The page the app opens on.** Map, results sheet, filters |
| `listing.dart` | `ZubiaListing` | One listing in full. Call and WhatsApp, no form |
| `agents.dart` | `ZubiaAgents` | Find an agent: the directory, and each agent's own page |
| `saved.dart` | `ZubiaSaved` | The listings hearted on this phone |
| `profile.dart` | `ZubiaProfile` | Sign-in, making an account, and the way to help and listing a property |
| `my_listings.dart` | `ZubiaMyListings` | An agent's own listings: add with photos, views and taps, price, plans and boosts. Opened from Profile and Agents |
| `tab_bar.dart` | `ZubiaTabBar` | The liquid glass tab bar. Not a page: the four tabs show it themselves |

**Four tabs: Search, Agents, Saved, Profile.** Search leads, the way the big
property apps do it — they have no "home" tab either, because the map
and the search field *are* the home screen. Listing is reached by
tapping a card, so it is a page but never a tab.

Set `ZubiaSearch` on your initial FlutterFlow page. `ZubiaSearch` also
hosts `openTab`, so every other page depends on it.

**The widgets refer to each other, so none compiles until all seven
exist.** Adding `ZubiaMyListings`: create it first, with its packages,
then paste Profile, Listing and Agents again. Adding `ZubiaTabBar` to a project that has the five pages: create
it first, with its package, then paste the new code over Search,
Agents, Saved and Profile. Those four name `ZubiaTabBar` and will not
build without it. All five pages and the bar name `ZubiaSearch`, so paste
that one next.

---

## 1. Before you paste anything

### Add the pub packages

FlutterFlow → **Settings → App Settings → Pub Dependencies**. Add:

Each custom widget has its own **Dependencies** box. Put the package in
the box of every widget that needs it.

| Package | Used for | Needed by |
|---|---|---|
| `http` | every API call | the six pages |
| `cached_network_image` | listing photos, and Geist, cached on disk | search, listing, saved, agents, my_listings |
| `shared_preferences` | the saved-listing ids | the six pages |
| `image_picker: ^1.1.2` | choosing and taking photos | **my_listings only** |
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

- **`google_fonts` is not used, and can be taken out of every box.** The
  version FlutterFlow resolves is from before Geist was added: the pages
  fell back to Roboto and the tab bar crashed. `ZubiaSearch.loadGeist`
  fetches the same five files itself, about 190 KB, and the image cache
  keeps them on the phone. Every page calls it when it opens. With no
  network on the first launch the text is in the system font.

- **`image_picker` needs two sentences on an iPhone.** In FlutterFlow,
  **Settings → App Settings → Permissions**, switch on Camera and Photo
  Library and say why, e.g. "To add photos to your listing". Without them
  iOS closes the app when Gallery or Camera is pressed.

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

### The map is Mapbox

Standard by day, Dark in dark mode, Satellite behind a button. Mapbox
does not officially support Standard as tiles yet, so if one fails the
map falls back to `streets-v12`. The public
token (`pk.…`) is in three places and has to match: `_mapboxToken` in
`search.dart` and `listing.dart`, and `MAPBOX_TOKEN` in
`web/lib/mapStyle.ts`. Never paste a secret `sk.` token in any of them.

**What keeps it free.** Mapbox counts tile requests and gives a number
of them away each month. Watch the count on the Statistics page of the
Mapbox account. To keep it low:

- tiles are 512px, so a screen takes a quarter of the usual number;
- nothing loads until the map stops moving, and nothing outside Uganda
  and its borders is requested at all;
- Search waits for the first results, so it never draws the wrong place;
- the listing's map loads only when somebody scrolls near it;
- satellite loads only when its button is pressed.

If the monthly allowance runs out the map goes plain and the price pins
stay, so everything else keeps working.

**The logo and the credit are not optional.** `_MapCredit` draws both.
Mapbox's terms require them wherever the map is shown.

To change the look, change the style names in `_mapUrl`: `light-v11`,
`outdoors-v12` and `navigation-night-v1` also work.

`cached_network_image` matters more than it looks: photos are the
heaviest thing the app downloads, and data here is paid for by the
megabyte. `flutter_secure_storage` is not interchangeable with
`shared_preferences` — see §5.

### Point the widgets at your server

Each file opens with one line, just under the imports:

```dart
const String _apiBase = 'https://zubia-rentals.vercel.app';
```

Change it in **all six files** — they must agree.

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

The six page widgets take **no parameters** beyond `width` and
`height`, which FlutterFlow fills in from the canvas itself. Nothing to
declare, no actions to wire up. Paste each one, drop it on a blank page
at full size, and it works. `ZubiaTabBar` takes none either, and does not
go on a page at all.

There are no exceptions: all seven widgets take `width` and `height` and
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
| `ZubiaSearch.loadGeist()` | `search.dart` | every page, when it opens | — |
| `ZubiaProfile.token()` | `profile.dart` | reviews of an agent, everything in My listings, not counting your own views | — |
| `ZubiaProfile.startWith` | `profile.dart` | My listings, to open Profile on `'join'` or `'signin'` | — |
| `ZubiaMyListings.open(context)` | `my_listings.dart` | Profile and Agents | — |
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
| Listing (counting) | `POST /api/v1/listings/{id}/seen` for a view, WhatsApp or a call |
| My listings | `GET` and `POST /api/v1/me/listings`, signed in |
| One of my listings | `POST /api/v1/me/listings/{id}`, `POST /api/v1/me/listings/{id}/photos` |
| Paying | `POST /api/v1/me/checkout`, then Pesapal's page in the browser |
| Agents | `GET /api/v1/agents`, filtered on the phone |
| One agent | `GET /api/v1/listings?seller={name}`, `GET /api/v1/agents/reviews?agent={name}` |
| Review an agent | `POST /api/v1/agents/reviews`, signed in. Shows after an admin approves it |
| Saved | `GET /api/v1/listings/{id}` once per saved id |
| Profile | `POST /api/v1/auth/register`, `POST /api/v1/auth/login`, `GET /api/v1/auth/me`, `DELETE /api/v1/auth/me` |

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
never remembered wrongly. The server only counts that a listing was opened, not by whom — in a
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
tiles, without flutter_map, so its Dependencies box
does not change. It loads only when somebody scrolls near it.

## 8. The design system

Tokens, type and press behaviour are duplicated at the top of
every file — each widget has to compile on its own when pasted into
FlutterFlow. The blocks are identical; if you change one, change all
six.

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
