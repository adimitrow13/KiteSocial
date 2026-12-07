# PwrZone

A social platform for kitesurfers and other wind and water sports riders. You can check the wind at your spot, log sessions, post to the community feed, join spot clubs and buy or sell gear.

[![CI](https://github.com/adimitrow13/KiteSocial/actions/workflows/ci.yml/badge.svg)](https://github.com/adimitrow13/KiteSocial/actions/workflows/ci.yml)
![.NET 10](https://img.shields.io/badge/.NET-10-512BD4?logo=dotnet&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-Web%20%7C%20iOS%20%7C%20Android-02569B?logo=flutter&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-4169E1?logo=postgresql&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-ready-2496ED?logo=docker&logoColor=white)

<p align="center">
  <img src="docs/demo.gif" alt="PwrZone demo" width="320">
</p>

PwrZone has two parts:

- an **ASP.NET Core (.NET 10) REST API** with JWT authentication, EF Core (SQLite or PostgreSQL) and a SignalR chat hub. It lives in the repository root.
- a **Flutter client** for Web, iOS and Android, in [`kite_social_app/`](kite_social_app/README.md).

The seeded content and the client UI are aimed at the Bulgarian riding scene: Black Sea coast spots, inland reservoirs and wake parks. Station readings come from a configurable VTMIS feed of coastal weather stations; forecasts come from Open-Meteo.

---

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/01-feed.png" width="220" alt="Feed"><br><sub>Feed</sub></td>
    <td align="center"><img src="docs/screenshots/02-spots.png" width="220" alt="Spots and wind map"><br><sub>Spots &amp; wind map</sub></td>
    <td align="center"><img src="docs/screenshots/03-spot-detail.png" width="220" alt="Spot details"><br><sub>Spot details</sub></td>
    <td align="center"><img src="docs/screenshots/04-profile.png" width="220" alt="Profile and session stats"><br><sub>Profile &amp; session stats</sub></td>
  </tr>
</table>

---

## Features

**Accounts and profiles**
- Register and log in with a username or email. Uses short-lived JWT access tokens with refresh-token rotation, reuse detection and revocation.
- Forgot/reset password flow. Experimental Google and Apple sign-in endpoints (ID-token signature validation still to be added), which turn on when `GOOGLE_CLIENT_ID` / `APPLE_CLIENT_ID` are set.
- Public rider profiles with skill level, bio and home spot. Profiles can be edited.
- Follow and unfollow riders, see follower and following lists, and search users.

**Spots and wind**
- A catalogue of more than 35 seeded Bulgarian spots: Black Sea beaches, reservoirs, wake parks and the Struma river. Each spot has its coordinates, best wind directions, water type (flat / chop / waves / mixed) and supported sports.
- Filter spots by country, keyword, water type and sport. Signed-in users can add new spots.
- Station readings (wind speed, gusts, direction, temperature, pressure) refreshed every minute by a background service. Real data comes from a VTMIS feed when `Wind:VtmisFeedUrl` is configured; without it the API serves simulated readings so the app works out of the box.
- Per-spot multi-day forecast from Open-Meteo (ICON-EU), with a fallback forecast when the provider can't be reached.
- Wind-alert subscriptions per spot with a minimum wind threshold (stored; alert delivery is not implemented yet).

**Sessions**
- Log a session: spot, date, duration, wind, kite size, board type (twin tip, surfboard, hydrofoil, wing foil) and max jump height.
- Personal stats: total sessions, hours on the water, highest-jump record and favourite spot.

**Social feed**
- Posts with text and media, optionally linked to a spot or a logged session.
- Feed scopes: everyone, or only riders you follow.
- Likes and comments. Authors can delete their own posts and comments. Likes, comments and follows create notifications.

**Clubs and chat**
- Each spot can have a club. A club is either open, or its admins approve join requests.
- Club announcements, and a members-only club chat.
- Public country-wide chat channels.
- Real-time message delivery through a SignalR hub (`/hubs/chat`). The Flutter client currently polls the REST chat endpoints instead.

**Marketplace**
- Gear listings with category, condition and price. Filter and search listings, save favourites and mark items as sold.
- Buyers can send inquiries, and sellers see the inquiries on their listings.

**Media and notifications**
- Presigned upload URLs for S3-compatible storage such as Cloudflare R2.
- In-app notifications with "mark all as read", plus device-token registration (push sending is not implemented yet).

---

## Tech stack

| Area | Technologies |
| --- | --- |
| Backend | ASP.NET Core (.NET 10), C#, ASP.NET Core Identity, JWT Bearer auth, SignalR |
| Data | Entity Framework Core 10, SQLite (default for local dev), PostgreSQL 16 (Docker / production) |
| API hardening | Global rate limiting (5 req/min on auth, 120 req/min on other endpoints), account lockout, RFC 7807 ProblemDetails error handling, CORS, health checks |
| External data | Open-Meteo forecast API, optional VTMIS station feed |
| Client | Flutter / Dart (Web, iOS, Android), Material 3, `http`, `shared_preferences` |
| Testing | xUnit, Moq, EF Core InMemory provider, Flutter widget and unit tests |
| DevOps | Docker multi-stage build (runs as a non-root user), Docker Compose, GitHub Actions CI |

---

## Architecture

The API is a layered ASP.NET Core application:

- **Controllers** are thin. They read the user ID from the JWT, call a service, and map the result to the right HTTP response (`404`, `403`, `201` and so on).
- **Services** hold the business logic. Each one has an interface in `Services/Interfaces` and works on the EF Core `DbContext`.
- **DTOs** keep the API contracts separate from the EF Core entities in `Models/Entities`.
- **Infrastructure** contains the dependency-injection setup, split into core platform services and community services, and the global exception handler.
- **ChatHub** (SignalR) handles country and club chat channels. The REST chat endpoints also broadcast new messages through the hub. Club channels are restricted to approved members.

On startup the API applies EF Core migrations and runs an idempotent seeder for the Bulgarian spot catalogue.

```
KiteSocial/
├── Controllers/            # 12 REST controllers (Auth, Users, Spots, Sessions, Posts, Clubs,
│                           #   Chats, Listings, Media, Notifications, Wind, Health)
├── Hubs/
│   └── ChatHub.cs          # SignalR hub for real-time country and club chat
├── Services/               # Business logic (+ Interfaces/), JWT TokenService,
│                           #   WindService, VtmisPollingBackgroundService
├── Infrastructure/         # DI registration and GlobalExceptionHandler (ProblemDetails)
├── Models/Entities/        # EF Core entities (users, spots, sessions, posts, clubs, chat,
│                           #   listings, notifications, refresh tokens, ...)
├── DTOs/                   # Request/response contracts, grouped by feature
├── Data/
│   ├── KiteSocialDbContext*.cs
│   ├── BulgarianSpotSeeder.cs
│   └── Migrations/
├── KiteSocial.Tests/       # xUnit tests: Controllers/, Services/, Hubs/, Common/
├── kite_social_app/        # Flutter client (Web / iOS / Android)
├── .github/workflows/ci.yml
├── Dockerfile
├── docker-compose.yml
├── .env.example
├── KiteSocial.API.http     # Ready-made HTTP request collection
├── KiteSocial.slnx
└── Program.cs
```

---

## API reference

The base URL for local development is `http://localhost:5067`. Endpoints marked **JWT** need an `Authorization: Bearer <token>` header. In Development, the OpenAPI document is served at `/openapi/v1.json`.

### Auth: `/api/auth`

| Method | Route | Auth | Description |
| --- | --- | --- | --- |
| POST | `/api/auth/register` | Public | Create an account; returns access and refresh tokens |
| POST | `/api/auth/login` | Public | Log in with username or email and password |
| POST | `/api/auth/refresh` | Public | Exchange a refresh token for a new token pair |
| POST | `/api/auth/revoke` | Public | Revoke a refresh token (logout) |
| POST | `/api/auth/forgot-password` | Public | Request a password reset token |
| POST | `/api/auth/reset-password` | Public | Reset the password with a reset token |
| POST | `/api/auth/external/google` | Public | Sign in with a Google ID token |
| POST | `/api/auth/external/apple` | Public | Sign in with an Apple ID token |
| GET | `/api/auth/me` | JWT | Current user's profile |

All auth endpoints share the stricter global `auth-limit` rate limit (5 requests per minute across all clients).

### Users: `/api/users`

| Method | Route | Auth | Description |
| --- | --- | --- | --- |
| GET | `/api/users/{id}` | Public | Public profile |
| PUT | `/api/users/me` | JWT | Update own profile |
| POST | `/api/users/{id}/follow` | JWT | Follow a user |
| DELETE | `/api/users/{id}/follow` | JWT | Unfollow a user |
| GET | `/api/users/{id}/followers` | Public | List followers |
| GET | `/api/users/{id}/following` | Public | List followed users |
| GET | `/api/users/search?q=` | Public | Search users |

### Spots: `/api/spots`

| Method | Route | Auth | Description |
| --- | --- | --- | --- |
| GET | `/api/spots?search=&country=&waterType=&sport=` | Public | List and filter spots |
| GET | `/api/spots/{id}` | Public | Spot details |
| POST | `/api/spots` | JWT | Add a spot |
| GET | `/api/spots/{id}/sessions` | Public | Sessions logged at a spot |

### Wind: `/api/wind`

| Method | Route | Auth | Description |
| --- | --- | --- | --- |
| GET | `/api/wind/vtmis` | Public | All VTMIS station readings |
| GET | `/api/wind/vtmis/{stationId}` | Public | A single station reading |
| POST | `/api/wind/vtmis/refresh` | Public | Force a refresh of station readings |
| GET | `/api/wind/spots/{spotId}/forecast` | Public | Spot forecast (Open-Meteo, with fallback) |

### Sessions: `/api/sessions`

| Method | Route | Auth | Description |
| --- | --- | --- | --- |
| GET | `/api/sessions?spotId=&userId=` | Public | List sessions, filtered by spot or user |
| GET | `/api/sessions/{id}` | Public | Session details |
| POST | `/api/sessions` | JWT | Log a session |
| GET | `/api/sessions/my` | JWT | Own sessions |
| GET | `/api/sessions/stats` | JWT | Own aggregated stats |
| DELETE | `/api/sessions/{id}` | JWT | Delete own session |

### Posts: `/api/posts`

| Method | Route | Auth | Description |
| --- | --- | --- | --- |
| GET | `/api/posts?spotId=&userId=&page=&pageSize=&scope=` | Public | Paginated feed (`scope=following` for followed riders) |
| GET | `/api/posts/{id}` | Public | Single post |
| POST | `/api/posts` | JWT | Create a post (text, media, optional spot or session) |
| DELETE | `/api/posts/{id}` | JWT | Delete own post |
| POST | `/api/posts/{id}/like` | JWT | Toggle like |
| GET | `/api/posts/{id}/comments` | Public | List comments |
| POST | `/api/posts/{id}/comments` | JWT | Add a comment |
| DELETE | `/api/posts/{id}/comments/{commentId}` | JWT | Delete own comment |

### Clubs: `/api/clubs`

| Method | Route | Auth | Description |
| --- | --- | --- | --- |
| GET | `/api/clubs/by-spot/{spotId}` | Public | The club attached to a spot |
| GET | `/api/clubs/my` | JWT | Clubs the user belongs to |
| POST | `/api/clubs` | JWT | Register a club for a spot |
| POST | `/api/clubs/{clubId}/join` | JWT | Join, or request to join |
| GET | `/api/clubs/{clubId}/requests` | JWT (club admin) | Pending join requests |
| PUT | `/api/clubs/{clubId}/requests/{userId}` | JWT (club admin) | Approve or reject a request |
| PUT | `/api/clubs/{clubId}/mode` | JWT (club admin) | Switch between `Open` and `ApprovalRequired` |
| GET | `/api/clubs/{clubId}/announcements` | Public | List announcements |
| POST | `/api/clubs/{clubId}/announcements` | JWT (club admin) | Post an announcement |

### Chats: `/api/chats`

| Method | Route | Auth | Description |
| --- | --- | --- | --- |
| GET | `/api/chats/country/{country}?limit=` | Public | Country channel history |
| POST | `/api/chats/country/{country}` | JWT | Send to a country channel |
| GET | `/api/chats/club/{clubId}?limit=` | JWT (approved member) | Club channel history |
| POST | `/api/chats/club/{clubId}` | JWT (approved member) | Send to a club channel |

**SignalR hub: `/hubs/chat`** (JWT; pass the token as the `access_token` query parameter)

- Hub methods: `JoinCountryChannel`, `LeaveCountryChannel`, `JoinClubChannel`, `LeaveClubChannel`, `SendCountryMessage`, `SendClubMessage`.
- Clients receive new messages on `ReceiveMessage`.

### Marketplace: `/api/listings`

| Method | Route | Auth | Description |
| --- | --- | --- | --- |
| GET | `/api/listings?category=&condition=&search=&onlySaved=` | Public | List and filter listings |
| GET | `/api/listings/{id}` | Public | Listing details |
| POST | `/api/listings` | JWT | Create a listing |
| PUT | `/api/listings/{id}/sold` | JWT (owner) | Mark as sold or available |
| DELETE | `/api/listings/{id}` | JWT (owner) | Delete a listing |
| POST | `/api/listings/{id}/save` | JWT | Toggle saved |
| POST | `/api/listings/{id}/inquiries` | JWT | Send an inquiry to the seller |
| GET | `/api/listings/{id}/inquiries` | JWT (owner) | Inquiries on own listing |

### Media: `/api/media`

| Method | Route | Auth | Description |
| --- | --- | --- | --- |
| POST | `/api/media/presign` | JWT | Get a presigned upload URL and a public URL |

### Notifications: `/api/notifications`

| Method | Route | Auth | Description |
| --- | --- | --- | --- |
| GET | `/api/notifications` | JWT | Own notifications |
| POST | `/api/notifications/read-all` | JWT | Mark all as read |
| PUT | `/api/notifications/wind-alerts/{spotId}` | JWT | Create or update a wind alert for a spot |
| POST | `/api/devices/token` | JWT | Register a device push token |

### Health

| Method | Route | Auth | Description |
| --- | --- | --- | --- |
| GET | `/api/health` | Public | Service status, environment and version |
| GET | `/healthz` | Public | All health checks |
| GET | `/health/live` | Public | Liveness probe |
| GET | `/health/ready` | Public | Readiness probe (includes the database) |

---

## Getting started

### Option A: Docker (API + PostgreSQL)

Requires Docker with Compose.

```bash
cp .env.example .env      # then edit the values in .env
docker compose up --build
```

If you ran an older version of this project with Docker, reset the old database volume first (this deletes its data): `docker compose down -v`.

The API runs on **http://localhost:5067** and PostgreSQL on port 5432. Migrations and spot seeding run automatically on startup.

| Variable | Purpose |
| --- | --- |
| `JWT_SECRET_KEY` | Key used to sign JWTs; at least 32 random characters |
| `DATABASE_PROVIDER` | `Sqlite` (default) or `PostgreSql`; Compose sets `PostgreSql` |
| `POSTGRES_CONNECTION_STRING` | Npgsql connection string; Compose builds it from the values below |
| `POSTGRES_USER` | PostgreSQL user |
| `POSTGRES_PASSWORD` | PostgreSQL password |
| `POSTGRES_DB` | PostgreSQL database name |

Optional settings for the full feature set: `GOOGLE_CLIENT_ID` and `APPLE_CLIENT_ID` for social sign-in, and `S3_ENDPOINT`, `S3_BUCKET`, `S3_ACCESS_KEY_ID`, `S3_SECRET_ACCESS_KEY` and `MEDIA_PUBLIC_BASE_URL` for media uploads.

### Option B: Local development (SQLite, no Docker)

Requires the [.NET 10 SDK](https://dotnet.microsoft.com/download).

```bash
dotnet user-secrets set "Jwt:Key" "<at least 32 random characters>"
dotnet run
```

SQLite is the default provider, so the database is created as `kitesocial.db` in the project folder. Ports come from `Properties/launchSettings.json`:

- `http` profile (the default): http://localhost:5067
- `https` profile (`dotnet run --launch-profile https`): https://localhost:7249 and http://localhost:5067

### Option C: Flutter client

See [`kite_social_app/README.md`](kite_social_app/README.md). The client expects the API at `http://localhost:5067`, or `http://10.0.2.2:5067` on the Android emulator. It also has an offline demo mode that runs without the backend.

---

## Testing

```bash
dotnet test KiteSocial.slnx
```

`KiteSocial.Tests` covers the feature controllers and services and the SignalR hub. It uses xUnit, Moq and the EF Core InMemory provider.

The [CI workflow](.github/workflows/ci.yml) runs on every push and pull request to `main`. It restores, builds and tests the solution in Release mode, then checks that the Docker image builds.

For manual testing, [`KiteSocial.API.http`](KiteSocial.API.http) is a ready-made request collection that walks through register, login, spots, sessions and posts. It works with Visual Studio, JetBrains Rider and VS Code with the REST Client extension.

Flutter tests: `cd kite_social_app && flutter test`.

---

## Author

**Aleks Dimitrov**: [LinkedIn](https://www.linkedin.com/in/adimitrow/) · [GitHub](https://github.com/adimitrow13)
