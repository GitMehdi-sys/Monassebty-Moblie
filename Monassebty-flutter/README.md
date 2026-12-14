# Monasebty Flutter

A mobile-first Flutter implementation of the [Monasebty wedding planning concept](https://www.figma.com/design/2ilz559tOQAAbk9xxnICFB/Monasebty-%E2%80%94-Wedding-Planning-Redesign-Concept?node-id=0-1). Use Explore to choose a Moroccan city and search its listings, filter venues, view photos, and compare saved venues. My wedding includes a checklist, budget estimates, guest counts, and locally saved quote requests.

New plans start in Laayoune. City search accepts Arabic and Latin spellings. Follow the [demo walkthrough](../README.md#try-the-local-demo) for the administrator, vendor and customer accounts, sample dates and simulated checkout.

## Android

From this directory with Flutter 3.50 or later and the Android SDK installed:

```sh
flutter pub get
flutter build apk --debug
```

The installable APK is at `build/app/outputs/flutter-apk/app-debug.apk`.
To run the app on a connected Android phone or emulator, use `flutter devices` and pass the device ID to `flutter run -d <device-id>`.

## iOS and web

Running the iOS app requires macOS and Xcode. For a browser preview, run `flutter run -d chrome`.

## Checks

```sh
flutter analyze
flutter test
flutter build web
```

The Casablanca listings, prices, and ratings are Figma sample content. The app syncs planning data and quote requests to the TypeScript API when it is available, with local storage as an offline fallback. A signed-in user can request a published date from a linked vendor. See [vendor setup](../backend/README.md#connecting-a-vendor). The original photos and icon artwork are bundled locally, and the font licenses are in `assets/fonts`.

## API connection

Start the gateway and services using the instructions in [`../backend/README.md`](../backend/README.md). The Flutter client uses `http://localhost:8080/api/v1` on web and `http://10.0.2.2:8080/api/v1` on the Android emulator. Override this for a device or deployed server:

```sh
flutter run --dart-define=API_BASE_URL=https://your-api.example.com/api/v1
```

Choose English, French or Arabic under Profile → Language. Guests keep a local planner. Accounts use email and password, separate caches and an in-memory session. Sign in after restarting to resume cloud sync and pending deliveries. Profile → Vendor inbox lets verified vendors manage dates and read requests. The super admin reviews vendor applications in Profile → Vendor verification.
