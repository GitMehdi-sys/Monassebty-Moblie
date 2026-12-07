# Monasebty Flutter

A mobile-first Flutter implementation of the [Monasebty wedding planning concept](https://www.figma.com/design/2ilz559tOQAAbk9xxnICFB/Monasebty-%E2%80%94-Wedding-Planning-Redesign-Concept?node-id=0-1). Use Explore to search the Casablanca sample catalog, filter venues, view photos, and compare saved venues. My wedding includes a checklist, budget estimates, guest counts, and locally saved quote requests.

## Run

From this directory with Flutter 3.50 or later:

```sh
flutter pub get
flutter run -d chrome
```

For Android or iOS, use `flutter devices` and pass the device ID to `flutter run -d <device-id>`. Running iOS requires macOS and Xcode.

```sh
flutter analyze
flutter test
flutter build web
```

The Casablanca listings, prices, and ratings are Figma sample content. The app syncs planning data and quote requests to the TypeScript API when it is available, with local storage as an offline fallback. Vendors receive no messages from this frontend. The original photos and icon artwork are bundled locally, and the font licenses are in `assets/fonts`.

## API connection

Start the API and database using the instructions in [`../backend/README.md`](../backend/README.md). The Flutter client uses `http://localhost:8080/api/v1` on web and `http://10.0.2.2:8080/api/v1` on the Android emulator. Override this for a device or deployed server:

```sh
flutter run --dart-define=API_BASE_URL=https://your-api.example.com/api/v1
```

Each installation creates a random planner ID and stores it on that device. The current demo has no account system, so the ID provides separation between plans but is not an authentication credential.
