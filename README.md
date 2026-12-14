# Monasebty

Monasebty is a mobile-first wedding planning and venue marketplace concept for Casablanca, Morocco. It combines vendor discovery, venue filtering and saved venues with a personal wedding checklist, budget tracker, guest planner, and quote-request workflow.

The Flutter app runs on Android, iOS and web. Its TypeScript backend uses a Fastify gateway, three HTTP services and local JSON files.

> Monasebty is a product concept and demo. The venue catalog, prices, ratings, and vendor categories are sample data. The frontend does not send messages or contact vendors.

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

- Browse featured and all wedding venues in Casablanca.
- Search venues by name, area, or venue type.
- Filter by date, guest capacity, and starting price.
- View venue details, ratings, capacity, gallery images, location, description, and starting price.
- Save venues and manage a favorites list.
- Browse catering, photography, and flower categories.

### Quote requests

- Submit a date, guest count, email, optional message, and selected venue.
- Validate that guest counts do not exceed venue capacity.
- Save requests locally and synchronize them with the API.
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
Fastify gateway
  ├── Catalog service ── catalog.json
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

From the repository root, start the API and services.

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

## Running the backend

The gateway listens on port 8080 by default. Copy `backend/.env.example` to `backend/.env` to customize the ports, data directory, allowed browser origins or service selection. The [backend guide](backend/README.md) covers independent processes and JSON storage.

## API configuration

All application JSON routes use `/api/v1`. Planner and quote routes require:

```text
X-Planner-Id: <installation UUID>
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
  "venue": "riad",
  "date": "2027-05-17",
  "guests": 120,
  "email": "couple@example.com",
  "message": "We need an evening ceremony and dinner."
}
```

The API validates request bodies, venue capacity, UUID headers, dates, ranges, and maximum field lengths.

## Offline behavior and data storage

The Flutter app stores a local JSON snapshot with:

- random `X-Planner-Id` UUID;
- saved venue IDs;
- checklist state;
- budget estimates;
- guest groups;
- wedding date;
- quote requests.

If the API is unavailable:

- saved venues and planning changes remain on the device;
- existing local requests remain visible;
- quote submission still confirms locally;
- planner changes are retried when the API becomes available.

The app refreshes venues, categories, checklist metadata and planner data at startup. Pending local edits are retried against the current checklist by task ID. A clean cache follows server changes. The first offline launch uses `assets/offline.json`.

### Data model

The catalog and initial planner values come from `backend/data/catalog.json` and `backend/data/defaults.json`. The planner and quote services each own a directory of per-installation JSON files. Use one writer per service and keep these directories private.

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

This runs the compiled demo with local JSON storage. Keep the data directory on persistent storage.

## Security and privacy

Before production use:

- replace planner UUID headers with real user authentication;
- authorize each planner, quote request, and mutation by account;
- use HTTPS for the Flutter API URL;
- restrict `CORS_ORIGINS` to exact deployed origins;
- restrict access to internal services and private files;
- add privacy terms, consent, retention, and deletion policies;
- avoid storing or logging unnecessary email and quote message data;
- add server-side ownership checks for every planner resource;
- add monitoring and backup procedures.

The current planner ID is not an authentication credential. Anyone who knows another installation's UUID can potentially read or modify that planner if they call the API directly.

## Known demo limitations

- Only two venues are part of the sample directory.
- Vendor category listings contain no real vendor records.
- Quote requests are saved, but no email or vendor notification is sent.
- The app does not confirm vendor availability.
- A profile is shown as demo UI and has no account system.
- Language preference is display-only.
- Remote and local conflict resolution is intentionally simple.
- There is no password, session, role, or per-user authorization system.
- There are no analytics, payment, booking, or cancellation flows.

## Troubleshooting

### Flutter cannot connect to the API

Check that:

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
