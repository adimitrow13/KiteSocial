# PwrZone: Flutter client

This is the cross-platform client (Web, iOS, Android) for **PwrZone**, a social platform for kitesurfers and other wind and water sports riders. It talks to the ASP.NET Core API in the repository root. For the backend, the API reference and the full project overview, see [../README.md](../README.md).

The UI text is in Bulgarian, because the app targets the Bulgarian riding scene.

## Screens

The app opens on a login screen. After sign-in, a bottom tab bar switches between four main tabs.

| Screen | File | What it does |
| --- | --- | --- |
| Login / Register | `login_screen.dart` | Username or email login, registration with skill level, forgot password, Google and Apple sign-in buttons, and an **offline demo** entry |
| Feed | `feed_tab.dart` | Current conditions, riders on the water now, club pins, and a post feed with likes. You can switch between everyone and riders you follow. Opens the compose sheet for posts and session logs |
| Comments | `comments_screen.dart` | Comment thread for a post |
| Notifications | `notifications_screen.dart` | Likes, comments and follows, with "mark all as read" |
| Spots | `spots_tab.dart` | VTMIS wind map, a "best today" pick, a spot comparison table, and filters by country, sport, water type and keyword. You can also add a spot or open a country chat from here |
| Spot details | `spot_detail_screen.dart` | Four sub-tabs: forecast, club (announcements, members-only chat, join requests), sessions logged at the spot, and spot info |
| Add spot | `add_spot_screen.dart` | Create a new spot |
| Register club | `register_club_screen.dart` | Create a club for a spot |
| Country chat | `country_chat_screen.dart` | Public chat channel for a country |
| Market | `market_tab.dart` | Gear listings with category and condition filters, search and saved items |
| Listing details / Add listing | `listing_detail_screen.dart`, `add_listing_screen.dart` | View a listing, contact the seller, mark it as sold, and create listings |
| Profile | `profile_tab.dart` | Own profile, session stats (sessions, hours on the water, highest jump, favourite spot), session history, and a light/dark theme switch |
| Edit profile / Public profile | `edit_profile_screen.dart`, `public_profile_screen.dart` | Edit your own profile, or view other riders and follow them |

`log_session_tab.dart` contains a standalone session-logging form. The main flow logs sessions through the compose sheet in `widgets/compose_sheet.dart`.

## Architecture

```
lib/
├── main.dart              # App entry; shows LoginScreen or HomeScreen based on auth state
├── config/
│   └── api_constants.dart # API base URL resolution and every endpoint path
├── models/models.dart     # Data models with fromJson/toJson
├── services/
│   ├── api_service.dart   # REST client: JWT storage and refresh, ProblemDetails errors, demo fallback
│   └── demo_store.dart    # In-memory demo data set (user, spots, stations, posts, clubs, listings, ...)
├── state/app_state.dart   # Single ChangeNotifier holding app state (feed, spots, wind, sessions, market, ...)
├── screens/               # Screens and tabs (see above)
├── widgets/               # Wind map, compose sheet, media dialog, shared UI components
├── theme/                 # PwrZone light and dark themes
└── utils/wind_math.dart   # Wind direction, kite-fit scoring, distance and formatting helpers
```

- **State management.** `AppState` is a singleton `ChangeNotifier`. `main.dart` listens to it with a `ListenableBuilder`, and screens read from it and call its methods. The app uses no third-party state-management package.
- **Networking.** `ApiService` is a singleton wrapper around `package:http`. It stores the access and refresh tokens in `shared_preferences` and refreshes them automatically on `401`. It turns RFC 7807 ProblemDetails responses into readable messages, including the `423` lockout and `429` rate-limit responses.
- **Chat.** The client polls the REST chat endpoints every 8 seconds. The backend also exposes a SignalR hub at `/hubs/chat`, but this client does not use it yet.
- **Dependencies.** The app depends only on `http`, `shared_preferences` and `intl`.

### Demo mode (no backend needed)

The app can run entirely on local sample data from `DemoStore`:

- **Explicit demo mode.** On the login screen, tap **"Офлайн демо преглед"** ("Offline demo preview"). The app signs in as a demo rider and serves every screen from the in-memory `DemoStore`: feed, spots, VTMIS stations, forecasts, clubs, chats, market and notifications. Actions such as posting, liking and logging sessions only change the local data. Nothing is saved, and restarting the app clears demo mode.
- **Automatic fallback.** Even when the app is signed in to a real backend, read requests such as spots, wind stations and forecasts fall back to demo data if the API can't be reached.

## Running the app

Prerequisites: the Flutter SDK (Dart 3), and Chrome or an emulator or device.

```bash
cd kite_social_app
flutter pub get
flutter run -d chrome
```

### Pointing the app at the API

`lib/config/api_constants.dart` chooses the base URL in this order:

1. The `API_URL` compile-time define, if set:
   ```bash
   flutter run -d chrome --dart-define=API_URL=http://localhost:5067
   flutter run --dart-define=API_URL=https://api.example.com
   ```
2. Otherwise `http://localhost:5067` on Web, iOS simulator and desktop.
3. Otherwise `http://10.0.2.2:5067` on Android. The emulator uses `10.0.2.2` to reach the host machine's `localhost`. On a physical device, pass your machine's LAN IP with `API_URL`.

To start the backend, follow [Getting started](../README.md#getting-started) in the main README: either `docker compose up --build`, or `dotnet run` with SQLite. Both serve the API on port 5067.

## Tests

```bash
flutter test
```

`test/widget_test.dart` contains:

- unit tests for `WindMath` (wind direction rotation, offshore detection, kite-fit scoring, distance labels) and for ProblemDetails error parsing;
- widget tests for the login and register screens, and for the Feed, Spots, Spot details, Market and Profile screens running on demo data.
