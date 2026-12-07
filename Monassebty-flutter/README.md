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

The Casablanca listings, prices, and ratings are Figma sample content. The app stores favourites, planning changes, and quote drafts on the current device or browser. Vendors receive no messages from this frontend. The React frontend and backend are independent of this app. The original photos and icon artwork are bundled locally, and the font licenses are in `assets/fonts`.
