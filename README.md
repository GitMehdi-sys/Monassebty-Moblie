# Monasebty

Monasebty combines a Moroccan venue directory with a wedding checklist, budget tracker, guest planner and private quote inbox. Flutter runs on Android, iOS and web. A TypeScript gateway connects three HTTP services with JSON storage.

Laayoune is the default for new users. Search 1,547 distinct places from [Morocco’s HCP 2024 census workbook](https://www.hcp.ma/file/242341/) in Arabic or Latin script. This covers communes and named urban centers. Venues, listings, dates and prices in the demo are fictional.

## Try the local demo

Run `cd backend && npm ci && npm run demo`. In another terminal run `cd Monassebty-flutter && flutter pub get && flutter run -d chrome`. Choose **Profile → Sign in**. Open the private file `backend/.demo/logins.json` locally for the four generated passwords.

| Sign in as | Try this |
| --- | --- |
| `admin@demo.example` | Open **Requests** in the admin dashboard, review the pending application and assign Palmier Events. You can revoke access here too. |
| `pending@demo.example` | Open the application status page and tap **Check status** after approval. The vendor dashboard opens when the role changes. |
| `vendor@demo.example` | The **Vendor dashboard** opens at sign-in. Use **My listings** to manage listings and **Dates & inbox** to publish dates for your venues and read quote requests. |
| `customer@demo.example` | Open **Find your venue → Dar Sakia → Buy in demo**, choose an available date and simulate payment. See the receipt under **Profile → Test orders**. |

A simulated purchase removes the date from the test calendar. No money moves and no real venue is reserved. The demo uses loopback only, ignores `.env` and stores its accounts and changes in `backend/.demo/` across restarts. Run one backend at a time on the default ports. See [vendor setup](backend/README.md#connecting-a-vendor) to configure the owner for a separate non-demo installation.

Restart `npm run demo` if `logins.json` and the demo accounts are out of sync. The demo uses the passwords in that file. The app displays today's date in Morocco separately from your saved wedding date.

## Table of contents

- [Features](#features)
- [Technology stack](#technology-stack)
- [Repository structure](#repository-structure)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Quick start](#quick-start)
- [Running the frontend](#running-the-frontend)
- [Running the backend](#running-the-backend)
- [API configuration](#api-configuration)
- [API overview](#api-overview)
- [Offline behavior and data storage](#offline-behavior-and-data-storage)
- [Testing and quality checks](#testing-and-quality-checks)
- [Building for production](#building-for-production)
- [Security and privacy](#security-and-privacy)
- [Known demo limitations](#known-demo-limitations)
- [Troubleshooting](#troubleshooting)
- [License and attribution](#license-and-attribution)

## Features

### Venue discovery

- Choose or search for a city in Explore, Filters or Profile. Browse venues in that city.
- Search venues by name, area, or venue type.
- Filter by vendor-published date, maximum venue capacity and starting price.
- View venue details, ratings, capacity, gallery images, location, description, and starting price.
- Save venues and manage a favorites list.
- Browse catering, photography, and flower categories.

### Quote requests

- Submit a date, guest count, email, optional message, and selected venue.
- Validate that guest counts do not exceed venue capacity.
- Save a private draft as a guest or for an unconnected venue.
- Sign in and choose a vendor-published date to deliver a request to the assigned account. The vendor opens Profile → Vendor inbox. Delivery does not reserve the date.
- Review saved requests and their details from the wedding dashboard.

### Wedding planning

- Set and update the wedding date.
- Track a configurable planning checklist.
- Manage estimated costs for venue, catering, and photography.
- Organize guests into family, friends, and other-guests groups.
- View combined budget and guest totals.

### User experience

- Mobile-first layout with a maximum content width of 480 px.
- Bottom navigation for Explore, Saved, My wedding, and Profile.
- Responsive narrow-phone behavior.
- Select English, French or right-to-left Arabic in Profile → Language.
- Register under Profile, sign in with email and password, edit your name and sync preferences.
- Material 3 theming.
- Instrument Serif display typography and DM Sans interface typography.
- Bundled SVG icons and PNG photographs.
- Android, iOS, and web targets.

## Technology stack

| Area | Technology |
| --- | --- |
| Mobile and web client | Flutter, Dart, Material 3 |
| Client state | `ChangeNotifier` and `AnimatedBuilder` |
| Client persistence | `shared_preferences` |
| HTTP client | Dart `http` package |
| API | Node.js 20.12+, TypeScript, Fastify 5 |
| Validation | Zod |
| Storage | Local JSON documents |
| Security middleware | Helmet and CORS |
| Rate limiting | Fastify rate-limit |

## Repository structure

```text
Monasebty/
├── Monassebty-flutter/
│   ├── lib/
│   │   ├── main.dart        # Application shell and navigation
│   │   ├── design.dart      # Theme, typography, icons, surfaces, and controls
│   │   ├── model.dart       # Venue and planner data models
│   │   ├── api.dart         # Flutter REST API client
│   │   ├── marketplace.dart # Venue discovery and saved venues
│   │   ├── planner.dart     # Wedding dashboard and planning tools
│   │   └── quote.dart       # Quote form and confirmation
│   ├── assets/
│   │   ├── icons/           # SVG interface artwork
│   │   ├── photos/          # Bundled venue and marketing photos
│   │   └── fonts/           # DMSans and Instrument Serif
│   ├── test/
│   │   └── widget_test.dart
│   ├── android/
│   ├── ios/
│   └── web/
└── backend/
    ├── src/
    │   ├── server.ts        # Listener configuration
    │   ├── gateway.ts       # Public REST API
    │   ├── catalog/         # Venue and category MVC
    │   ├── planner/         # Planner MVC
    │   ├── quotes/          # Quote MVC
    │   └── shared/          # HTTP and file helpers
    ├── data/                # Catalog and planner defaults
    ├── test/                # HTTP integration tests
    ├── package.json
    └── .env.example
```

## Architecture

```text
Flutter client and offline cache
         │ JSON over HTTP
         ▼
Fastify gateway and accounts
  ├── Catalog service ── catalog.json, access.json and calendars/
  ├── Planner service ── defaults.json and planners/<uuid>.json
  └── Quotes service  ── quotes/<uuid>.json
```

The gateway combines planner state and quote history. The planner and quote services validate venue IDs against the catalog over HTTP. Each service can run separately. See the [backend guide](backend/README.md) for ports, environment settings and data formats.

## Prerequisites

Choose the platform-specific tools you need:

### Flutter

- Flutter 3.50 or later
- Dart SDK bundled with Flutter
- Android Studio and Android SDK for Android
- Xcode and macOS for iOS
- Chrome for web development

Verify the environment:

```powershell
flutter doctor
flutter --version
dart --version
```

### Backend

Install Node.js 20.12 or later and npm.

## Quick start

For regular development with checkout disabled and no preconfigured accounts, start the API from the repository root.

```sh
cd backend
npm ci
npm run dev
```

In another terminal, run the Flutter app:

```powershell
cd Monassebty-flutter
flutter pub get
flutter run
```

The API is available at `http://localhost:8080`, and its health endpoint is `http://localhost:8080/health`.

## Running the frontend

Install packages:

```powershell
cd Monassebty-flutter
flutter pub get
```

List available devices:

```powershell
flutter devices
```

Run on a specific device:

```powershell
flutter run -d <device-id>
```

Run on Chrome:

```powershell
flutter run -d chrome
```

Run on an Android emulator:

```powershell
flutter emulators
flutter emulators --launch <emulator-id>
flutter run -d <device-id>
```

Run on iOS from macOS:

```sh
cd Monassebty-flutter
flutter pub get
cd ios
pod install
cd ..
flutter run
```

### Default API URLs

The client selects an API URL based on build mode and platform:

| Platform | Default URL |
| --- | --- |
| Web | `http://localhost:8080/api/v1` |
| Android emulator | `http://10.0.2.2:8080/api/v1` |
| iOS simulator | `http://localhost:8080/api/v1` |

Override the URL with `--dart-define` for physical devices or deployments:

```powershell
flutter run --dart-define=API_BASE_URL=https://api.example.com/api/v1
```

For a physical Android or iOS device, `localhost` and `10.0.2.2` point to the wrong machine. Use a computer LAN IP or an HTTPS deployment URL:

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.25:8080/api/v1
```

For an Android device connected by USB, start `npm run dev` in `backend` for the regular API or `npm run demo` for the isolated demo accounts. In `Monassebty-flutter`, forward the device port and run the app:

```powershell
adb reverse tcp:8080 tcp:8080
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8080/api/v1
```

For the demo over Wi-Fi, use the IP and preview port printed by `./start.sh` as the API origin (`http://<IP>:8765/api/v1` by default). Run a debug build for local HTTP. Release builds should use an HTTPS API URL.

## Running the backend

The gateway listens on port 8080 by default. Copy `backend/.env.example` to `backend/.env` to customize the ports, data directory, allowed browser origins or service selection. The [backend guide](backend/README.md) covers independent processes and JSON storage.

## API configuration

Application routes use `/api/v1`. Register or log in to obtain a session token. Send it on profile, planner, vendor and quote routes in the following header.

```text
Authorization: Bearer <token>
```

To point the app at the API, use:

```powershell
flutter run --dart-define=API_BASE_URL=https://api.example.com/api/v1
```

The API URL must be reachable from the device or browser running the app.

## API overview

| Method | Path | Description |
| --- | --- | --- |
| `GET` | `/health` | API process health check |
| `GET` | `/ready` | Check service connectivity |
| `POST` | `/api/v1/auth/register`, `/api/v1/auth/login`, `/api/v1/auth/logout` | Manage accounts and sessions |
| `GET`, `PUT` | `/api/v1/profile` | Load or edit name, language and city |
| `GET`, `PUT` | `/api/v1/admin/vendors` | Review vendor applications and access as the sole admin |
| `GET`, `POST` | `/api/v1/orders` | Read authorized receipts or simulate a customer purchase in demo mode |
| `GET` | `/api/v1/vendor` | Read assigned venues and private inbox |
| `PUT` | `/api/v1/vendor/availability` | Publish or remove an available date |
| `GET` | `/api/v1/catalog` | Retrieve location, venues and vendor categories together |
| `GET` | `/api/v1/venues` | Search and filter venues |
| `GET` | `/api/v1/venues/:id` | Get one venue |
| `GET` | `/api/v1/vendor-categories` | List vendor categories |
| `GET` | `/api/v1/planner` | Load or initialize the planner |
| `PUT` | `/api/v1/planner` | Replace planner data |
| `GET` | `/api/v1/quote-requests` | List requests for the planner |
| `POST` | `/api/v1/quote-requests` | Create a quote request |

Venue search supports:

```text
city=<catalog city>
date=YYYY-MM-DD
query=<text>
capacity=any|small|medium|large
minPrice=<integer>
maxPrice=<integer>
```

Example request:

```powershell
Invoke-RestMethod "http://localhost:8080/api/v1/venues?capacity=medium"
```

Example planner replacement:

```json
{
  "revision": 0,
  "date": "2027-05-17",
  "saved": ["riad"],
  "tasks": [true, false, false, false],
  "budget": {
    "Venue": 30000,
    "Catering": 35000,
    "Photography": 10000
  },
  "groups": {
    "Family": 80,
    "Friends": 50,
    "Other guests": 20
  }
}
```

Example quote request:

```json
{
  "requestId": "aa9c166d-45d6-4e68-b9d7-31161a38ce82",
  "venue": "riad",
  "date": "2027-05-17",
  "guests": 120,
  "email": "couple@example.com",
  "message": "We need an evening ceremony and dinner."
}
```

The API validates request bodies, venue capacity, session credentials, dates, ranges, and maximum field lengths.

## Offline behavior and data storage

Guest plans stay on the device. Each signed-in account has a separate cache. Existing guest data is never automatically sent to a vendor or copied into an account. Sign in again after closing the app or reloading the browser. The client keeps the session token in memory.

The app refreshes the catalog on startup, on resume and every 30 seconds while running. New guest planners load the Node.js planner template, and guest edits stay on the device. If the API is unavailable, Explore labels the bundled or cached catalog as offline. Explore shows today's date in Laayoune using the API clock and the Africa/Casablanca calendar. The app can sync the clock even if the catalog fails to load. A cached availability list can become stale. The backend checks the date again before accepting a quote.

When signed in, edits sync to the API. Temporary failures leave changes pending for retry. Profile → Sync checks the connection. If another device saved a newer planner, the app preserves the local edits and offers to reload the server copy with confirmation. A rejected submission is never labeled delivered. Retried quotes use a stable request ID.

## Testing and quality checks

### Flutter checks

```powershell
cd Monassebty-flutter
flutter analyze
flutter test
flutter test test\widget_test.dart
flutter build web
```

The widget test suite covers:

- venue discovery;
- capacity filtering;
- saving venues;
- quote validation;
- quote tracking;
- narrow-phone layout;
- checklist updates;
- budget updates;
- guest count updates.

### Backend checks

```sh
cd backend
npm ci
npm run build
npm test
```

## Building for production

### Android APK

```powershell
cd Monassebty-flutter
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com/api/v1
```

The release APK is generated under `build/app/outputs/flutter-apk/`.

### Android App Bundle

```powershell
flutter build appbundle --release --dart-define=API_BASE_URL=https://api.example.com/api/v1
```

The bundle is generated under `build/app/outputs/bundle/release/`.

### Web

```powershell
flutter build web --release --dart-define=API_BASE_URL=https://api.example.com/api/v1
```

Deploy `build/web/` to a static hosting provider. The API must allow the deployed web origin through `CORS_ORIGINS`.

### iOS

On macOS:

```sh
cd Monassebty-flutter
flutter build ios --release --dart-define=API_BASE_URL=https://api.example.com/api/v1
```

Then open `ios/Runner.xcworkspace` in Xcode for signing and App Store submission.

### Backend

```sh
cd backend
npm ci
npm run build
npm start
```

This starts the compiled API with local JSON storage and checkout disabled. Keep the data directory on persistent storage.

## Security and privacy

Before production use:

- use HTTPS for the Flutter API URL;
- restrict `CORS_ORIGINS` to exact deployed origins;
- restrict access to internal services and private files;
- add privacy terms, consent, retention, and deletion policies;
- avoid storing or logging unnecessary email and quote message data;
- add monitoring and backup procedures.

The gateway resolves private requests from the authenticated account. Internal HTTP services trust the gateway and must remain private. Protect backups, account files and local caches, which can include contact details. The JSON services require one writer per domain.

## Known demo limitations

- The sample directory contains ten venues and three category listings. Most locations have no sample inventory.
- A vendor must be assigned and publish dates. The app has no connection to external booking calendars.
- Quotes reach the vendor inbox. There are no outbound emails, push notifications, live payments or binding bookings.
- Account recovery, email verification and encrypted local planner storage are not implemented.
- The language setting translates the interface and supplied catalog labels. Additional vendor content needs its own translations.

## Troubleshooting

### Flutter cannot connect to the API

Check the following settings.

- the gateway and three services are running and `/ready` responds;
- the API listens on port `8080`;
- `/health` responds;
- the physical device can reach the API host;
- `API_BASE_URL` includes `/api/v1`;
- CORS includes the web origin.

### Android emulator returns connection refused

Use `10.0.2.2` instead of `localhost`:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1
```

### JSON data errors

Check the service logs, validate both JSON templates in `DATA_DIR` and confirm write access to the planner and quote directories. Back up malformed documents before repairing them.

### Flutter dependency or build cache issues

```powershell
flutter clean
flutter pub get
flutter pub upgrade
```

## License and attribution

The bundled font files include their OFL license text:

- [DMSans license](Monassebty-flutter/assets/fonts/DMSans-OFL.txt)
- [Instrument Serif license](Monassebty-flutter/assets/fonts/InstrumentSerif-OFL.txt)

The app includes locally bundled icon and photo artwork. Confirm source and usage rights before commercial distribution.
