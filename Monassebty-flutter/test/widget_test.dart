import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monasebty/main.dart';
import 'package:monasebty/model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, dynamic> data;
  setUpAll(() async {
    data = jsonDecode(
      await rootBundle.loadString('assets/offline.json'),
    ) as Map<String, dynamic>;
    final display = FontLoader('Instrument Serif')
      ..addFont(rootBundle.load('assets/fonts/InstrumentSerif-Regular.ttf'));
    final body = FontLoader('DM Sans')
      ..addFont(rootBundle.load('assets/fonts/DMSans.ttf'));
    await Future.wait([display.load(), body.load()]);
  });

  Future<Plan> launch(
    WidgetTester tester, {
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final plan = Plan.fromSnapshot(data);
    await tester.pumpWidget(MonasebtyApp(plan: plan));
    await tester.pumpAndSettle();
    return plan;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    if (finder.hitTestable().evaluate().isEmpty &&
        find.byType(ListView).evaluate().isNotEmpty) {
      await tester.scrollUntilVisible(
        finder.hitTestable(),
        150,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    await tester.tap(finder.hitTestable().first);
    await tester.pumpAndSettle();
  }

  testWidgets('Venue discovery, filtering, saving, and quote tracking', (
    tester,
  ) async {
    final plan = await launch(tester);
    plan.setDate(DateTime(DateTime.now().year + 1, 5, 17));
    await tap(tester, find.text('Find your venue'));
    expect(find.text('2 venues in Casablanca'), findsOneWidget);
    await tap(tester, find.byTooltip('Filters'));
    await tap(tester, find.text('200+'));
    await tap(tester, find.text('Show 1 venue'));
    expect(find.text('1 venue in Casablanca'), findsOneWidget);
    expect(find.text('Riad Les Orangers'), findsNothing);
    await tap(tester, find.byTooltip('Save Terrasse Atlantique'));
    await tap(tester, find.text('Terrasse Atlantique'));
    await tap(tester, find.text('Request a quote'));
    await tap(tester, find.text('Save quote request'));
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'couple@example.com',
    );
    await tap(tester, find.text('Save quote request'));
    expect(find.text('Request saved'), findsOneWidget);
    await tap(tester, find.text('Go to My wedding'));
    expect(find.text('Terrasse Atlantique'), findsOneWidget);
    await tap(tester, find.text('Terrasse Atlantique'));
    expect(find.text('couple@example.com'), findsOneWidget);
    await tap(tester, find.text('Done'));
    await tap(tester, find.text('Saved'));
    expect(find.text('Venues · 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Planning tools work on a narrow phone', (tester) async {
    await launch(tester, size: const Size(320, 640));
    await tap(tester, find.text('My wedding'));
    await tap(tester, find.text('Checklist'));
    await tap(tester, find.text('Choose a venue'));
    expect(find.text('2 of 4 tasks complete'), findsOneWidget);
    await tap(tester, find.byTooltip('Back'));
    await tap(tester, find.text('Budget'));
    await tap(tester, find.text('30,000 MAD'));
    await tester.enterText(find.byType(TextField), '20000');
    await tap(tester, find.text('Save'));
    expect(find.text('65,000 MAD'), findsOneWidget);
    await tap(tester, find.byTooltip('Back'));
    await tap(tester, find.text('Guest list'));
    await tap(tester, find.text('50 guests'));
    await tester.enterText(find.byType(TextField), '60');
    await tap(tester, find.text('Save'));
    expect(find.text('160 guests'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom categories, empty directory and a single task', (
    tester,
  ) async {
    final plan = Plan.fromSnapshot({
      ...data,
      'city': 'Rabat',
      'venues': [],
      'categories': [
        {
          'id': 'music',
          'name': 'Music',
          'description': 'Live music',
          'listings': [
            {'name': 'Jazz Duo', 'description': 'Live jazz'},
          ],
        },
      ],
      'tasks': [false],
      'checklist': [
        {'id': 'music', 'title': 'Book a band', 'subtitle': 'Choose a song'},
      ],
    });
    await tester.pumpWidget(MonasebtyApp(plan: plan));
    await tester.pumpAndSettle();
    expect(find.text('Rabat'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('No venues available yet.'), findsOneWidget);
    await tap(tester, find.text('Music'));
    expect(find.text('Live music'), findsOneWidget);
    expect(find.text('Jazz Duo'), findsOneWidget);
    await tap(tester, find.text('Saved'));
    expect(find.text('Venues · 0'), findsOneWidget);
    await tap(tester, find.text('My wedding'));
    await tap(tester, find.text('Checklist'));
    await tap(tester, find.text('Book a band'));
    expect(find.text('1 of 1 tasks complete'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
