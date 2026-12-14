import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monasebty/main.dart';
import 'package:monasebty/strings.dart';
import 'package:monasebty/calendar.dart';
import 'package:monasebty/api.dart';
import 'package:monasebty/design.dart';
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
    final plan = Plan.fromSnapshot({...data, 'city': 'Casablanca'});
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

  testWidgets('Laayoune is the default and city search accepts either script', (
    tester,
  ) async {
    final plan = Plan.fromSnapshot(data);
    expect(plan.city, 'Laayoune');
    expect(plan.cities.toSet(), hasLength(1547));
    expect(cityMatches(plan.cities, 'Laâyoune'), contains('Laayoune'));
    expect(cityMatches(plan.cities, 'فاس'), contains('Fes'));
    expect(cityMatches(plan.cities, 'Tanger'), contains('Tangier'));
    await tester.pumpWidget(MonasebtyApp(plan: plan));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Laayoune'));
    await tester.enterText(find.byType(TextField), 'الداخلة');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Dakhla'));
    expect(plan.city, 'Dakhla');
  });

  testWidgets('Vendor registration is isolated in the vendor portal', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, find.text('Profile'));
    await tap(tester, find.text('Create account'));
    expect(find.text('Register as a vendor'), findsNothing);
    expect(find.text('Business name'), findsNothing);
    await tap(tester, find.text('Cancel'));
    await tap(tester, find.text('Vendor & admin portal'));
    await tap(tester, find.text('Apply as a vendor'));
    expect(
      find.text('An admin must verify your business first.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextFormField).at(1), '1-------');
    await tap(tester, find.widgetWithText(FilledButton, 'Apply as a vendor'));
    expect(find.text('Check your details.'), findsNWidgets(2));
  });

  testWidgets(
    'Pending vendors see application status and enter the dashboard after approval',
    (tester) async {
      final venue = {
        ...data['venues'][2] as Map<String, dynamic>,
        'availableDates': [dayKey(today)],
        'connected': true,
      };
      final api = _TestInbox(venue, data['categories'])
        ..accountRole = 'pending';
      final plan = Plan.fromSnapshot(
        {
          ...data,
          'demo': true,
          'venues': [venue],
        },
        null,
        api,
      )..role = 'pending';
      await tester.pumpWidget(MonasebtyApp(plan: plan));
      await tester.pumpAndSettle();
      expect(find.text('Vendor portal'), findsOneWidget);
      expect(
        find.text('Your application is awaiting admin verification.'),
        findsOneWidget,
      );
      for (final text in [
        'Vendor verification',
        'Vendor inbox',
        'Test orders',
        'Explore',
        'My wedding',
      ]) {
        expect(find.text(text), findsNothing);
      }
      api.accountRole = 'vendor';
      await tap(tester, find.text('Check status'));
      expect(find.text('Vendor dashboard'), findsOneWidget);
      expect(find.text('Today · ${dateLabel(today)}'), findsOneWidget);
      expect(find.text('My wedding'), findsNothing);
    },
  );

  testWidgets(
    'Super admin sees only dashboard with graphs, requests, users and catalog management',
    (tester) async {
      final api = _TestInbox(data['venues'][2]);
      final plan = Plan.fromSnapshot({...data, 'demo': true}, null, api)
        ..role = 'super_admin';
      await tester.pumpWidget(MonasebtyApp(plan: plan));
      await tester.pumpAndSettle();
      expect(find.text('Admin dashboard'), findsOneWidget);
      expect(find.text('Users by role'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Catalog by category'),
        150,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Catalog by category'), findsOneWidget);
      expect(find.text('My wedding'), findsNothing);
      await tap(tester, find.text('Requests'));
      expect(find.text('applicant@example.com'), findsOneWidget);
      await tap(tester, find.text('Approve'));
      expect(find.text('Dar Sakia'), findsNothing);
      await tap(tester, find.text('Palmier Events'));
      expect(api.assignment, 'demo-2');
      expect(find.text('Approved'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Users'));
      expect(find.text('Manage users'), findsOneWidget);
      expect(find.text('Normal User'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'normal');
      await tester.pumpAndSettle();
      expect(find.text('Normal User'), findsOneWidget);
      expect(find.text('Applicant'), findsNothing);
      await tap(tester, find.text('Manage'));
      expect(find.text('Manage catalog'), findsOneWidget);
      expect(find.text('Add listing'), findsOneWidget);
    },
  );

  testWidgets(
    'Normal customer sees wedding planning Explore without demo checkout or test orders',
    (tester) async {
      final venue = {
        ...data['venues'][2] as Map<String, dynamic>,
        'availableDates': [dayKey(today)],
        'connected': true,
      };
      final api = _TestInbox(venue);
      final plan = Plan.fromSnapshot(
        {
          ...data,
          'demo': true,
          'venues': [venue],
        },
        null,
        api,
      );
      await tester.pumpWidget(MonasebtyApp(plan: plan));
      await tester.pumpAndSettle();
      expect(find.text('Create your wedding'), findsOneWidget);
      expect(find.text('Test mode · No real payments'), findsNothing);
      await tap(tester, find.text('Find your venue'));
      await tap(tester, find.text('Dar Sakia'));
      expect(find.text('Buy in demo'), findsNothing);
      expect(find.text('Request a quote'), findsOneWidget);
      await tap(tester, find.byTooltip('Back'));
      await tap(tester, find.byTooltip('Back'));
      await tap(tester, find.text('Profile'));
      expect(find.text('Test orders'), findsNothing);
    },
  );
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
  testWidgets(
    'City search changes the directory and filters by the selected city',
    (tester) async {
      final plan = await launch(tester);
      await tap(tester, find.text('Casablanca'));
      await tester.enterText(find.byType(TextField), 'raba');
      await tester.pumpAndSettle();
      await tap(tester, find.text('Rabat'));
      expect(plan.city, 'Rabat');
      expect(find.text('Rabat · Any date'), findsOneWidget);
      await tap(tester, find.text('Find your venue'));
      expect(find.text('0 venues in Rabat'), findsOneWidget);
      expect(find.text('Riad Les Orangers'), findsNothing);
      await tap(tester, find.byTooltip('Filters'));
      await tap(tester, find.text('CITY'));
      await tap(tester, find.text('Casablanca'));
      await tap(tester, find.text('Show 2 venues'));
      expect(find.text('2 venues in Casablanca'), findsOneWidget);
    },
  );

  testWidgets(
    'Only published days match and Explore displays the active date',
    (tester) async {
      final plan = await launch(tester);
      plan.venues.first.availableDates.add(dayKey(today));
      await tap(tester, find.byTooltip('Filters'));
      await tap(tester, find.text('WEDDING DATE'));
      await tap(tester, find.text('OK'));
      await tap(tester, find.text('Show 1 venue'));
      expect(find.text('Riad Les Orangers'), findsOneWidget);
      expect(find.text('Terrasse Atlantique'), findsNothing);
      await tap(tester, find.byTooltip('Back'));
      expect(find.text('Casablanca · ${dateLabel(today)}'), findsOneWidget);
      await tap(tester, find.byTooltip('Filters'));
      await tap(tester, find.text('WEDDING DATE'));
      await tap(tester, find.text('Use any date'));
      await tap(tester, find.text('Show 2 venues'));
    },
  );

  testWidgets(
    'Profile switches to French and Arabic with RTL on a small screen',
    (tester) async {
      final plan = await launch(tester, size: const Size(320, 640));
      await tap(tester, find.text('Profile'));
      await tap(tester, find.text('Language'));
      await tap(tester, find.text('Français'));
      expect(plan.language, 'fr');
      expect(find.text('Se connecter'), findsOneWidget);
      await tap(tester, find.text('Langue'));
      await tap(tester, find.text('العربية'));
      expect(plan.language, 'ar');
      expect(
        Directionality.of(tester.element(find.text('اكتشف'))),
        TextDirection.rtl,
      );
      await tap(tester, find.text('اكتشف'));
      await tap(tester, find.text('الدار البيضاء'));
      await tap(tester, find.text('الرباط'));
      expect(plan.city, 'Rabat');
      await tap(tester, find.text('زفافي'));
      await tap(tester, find.text('تاريخ الزفاف'));
      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Register validates name, email and password before connecting', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, find.text('Profile'));
    await tap(tester, find.text('Create account'));
    await tap(tester, find.widgetWithText(FilledButton, 'Create account'));
    expect(find.text('Enter a name of 1 to 80 characters.'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('Use 10 to 128 characters.'), findsOneWidget);
    await tap(tester, find.text('Cancel'));
  });

  testWidgets(
    'Auth dialog switches modes and toggles password on narrow phone',
    (tester) async {
      await launch(tester, size: const Size(320, 640));
      await tap(tester, find.text('Profile'));
      await tap(tester, find.text('Sign in'));
      expect(
        find.text('Sign in to sync your plan and messages.'),
        findsOneWidget,
      );
      await tap(
        tester,
        find
            .descendant(
              of: find.byType(Dialog),
              matching: find.text('Create account'),
            )
            .first,
      );
      expect(
        find.text('Save your wedding plan and send requests to venues.'),
        findsOneWidget,
      );
      await tap(tester, find.byTooltip('Show password'));
      expect(find.byTooltip('Hide password'), findsOneWidget);
      await tap(tester, find.byTooltip('Close'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Vendor categories match venues explore, details and add to plan',
    (tester) async {
      final plan = await launch(tester, size: const Size(390, 844));
      await tap(tester, find.text('Flowers'));
      expect(find.text('4 services'), findsOneWidget);
      expect(find.text('Atelier Jasmin'), findsOneWidget);
      await tap(tester, find.text('Atelier Jasmin'));
      expect(find.text('Service details'), findsOneWidget);
      await tap(tester, find.text('Add to wedding plan'));
      expect(find.text('Saved in wedding plan'), findsOneWidget);
      expect(find.text('Added to your wedding plan.'), findsOneWidget);
      expect(plan.saved, contains('flowers-jasmin'));
      expect(plan.budget['Flowers'], 9500);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip('Back'));
      await tap(tester, find.text('Photography'));
      expect(find.text('Maison Iris'), findsOneWidget);
      await tap(tester, find.text('Catering'));
      expect(find.text('Dar Al-Diyafa'), findsOneWidget);
      await tap(tester, find.text('Saved'));
      expect(find.text('Services · 1'), findsOneWidget);
      expect(find.text('Atelier Jasmin'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('The quote form rejects oversized messages', (tester) async {
    final plan = await launch(tester);
    plan.setDate(today);
    await tap(tester, find.text('Find your venue'));
    await tap(tester, find.text('Riad Les Orangers'));
    await tap(tester, find.text('Request a quote'));
    await tester.enterText(find.byType(TextFormField).at(1), 'qa@example.com');
    await tester.enterText(find.byType(TextFormField).last, 'x' * 2001);
    await tap(tester, find.text('Save quote request'));
    expect(find.text('Use at most 2,000 characters.'), findsOneWidget);
    expect(plan.requests, isEmpty);
  });
  testWidgets(
    'A signed-in customer taps a published day and sends to a vendor inbox',
    (tester) async {
      final day = DateTime(today.year + 1, 8, 12);
      final venue = {
        ...data['venues'].first as Map<String, dynamic>,
        'connected': true,
        'availableDates': [dayKey(day)],
      };
      final api = _TestInbox(venue, data['categories']);
      final plan = Plan.fromSnapshot(
        {
          ...data,
          'city': 'Casablanca',
          'venues': [venue],
        },
        null,
        api,
      )..email = 'customer@example.com';
      await tester.pumpWidget(MonasebtyApp(plan: plan));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Find your venue'));
      await tap(tester, find.text('Riad Les Orangers'));
      await tap(tester, find.text(dateLabel(day)));
      await tap(tester, find.text('Send quote request'));
      expect(find.text('Delivered to vendor'), findsOneWidget);
      expect(api.inbox.single['date'], dayKey(day));
      expect(api.inbox.single['email'], plan.email);
      await tap(tester, find.byTooltip('Close'));
      await tap(tester, find.text('Profile'));
      expect(find.text('Vendor inbox'), findsNothing);
      final vendorPlan = Plan.fromSnapshot(
        {
          ...data,
          'city': 'Casablanca',
          'venues': [venue],
        },
        null,
        api,
      )..role = 'vendor';
      await tester.pumpWidget(MonasebtyApp(key: UniqueKey(), plan: vendorPlan));
      await tester.pumpAndSettle();
      expect(find.text('Vendor dashboard'), findsOneWidget);
      await tap(tester, find.text('Dates & inbox'));
      expect(find.text('Publish date'), findsOneWidget);
      expect(find.text('customer@example.com'), findsOneWidget);
      await tap(tester, find.text('Publish date'));
      await tap(tester, find.text('OK'));
      expect(api.published, dayKey(today));
      await tap(tester, find.text('My listings'));
      expect(find.text('Add listing'), findsOneWidget);
      await tap(tester, find.text('Add listing'));
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Flowers'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Petal Dreams');
      await tester.enterText(find.byType(TextFormField).at(1), '7500');
      await tester.enterText(
        find.byType(TextFormField).last,
        'Custom floral staging.',
      );
      final submitBtn = find.descendant(
        of: find.byType(Dialog),
        matching: find.widgetWithText(FilledButton, 'Add listing'),
      );
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();
      expect(api.createdListing?['category'], 'flowers');
      expect(api.createdListing?['name'], 'Petal Dreams');
    },
  );
}

class _TestInbox extends Fake implements MonasebtyApi {
  _TestInbox(this.venue, [this.categories = const []]);
  final Map<String, dynamic> venue;
  final List<dynamic> categories;
  final inbox = <Map<String, dynamic>>[];
  final vendorServices = <Map<String, dynamic>>[];
  String? published;
  String? assignment;
  String accountRole = 'vendor';
  Map<String, Object?>? createdListing;
  Map<String, dynamic>? receipt;

  @override
  Future<Map<String, dynamic>> catalog() async => {
    'demo': true,
    'city': 'Laayoune',
    'cities': ['Laayoune'],
    'venues': [venue],
    'categories': categories,
  };

  @override
  Future<Map<String, dynamic>> profile() async => {
    'name': 'Applicant',
    'role': accountRole,
    'language': 'en',
    'city': 'Laayoune',
  };

  @override
  Future<Map<String, dynamic>> adminDashboard() async => {
    'users': {
      'total': 4,
      'customer': 2,
      'vendor': 1,
      'pending': 1,
      'rejected': 0,
    },
    'owners': {'demo-1': 'another'},
    'vendorRequests': [
      {
        'id': 'pending',
        'role': 'pending',
        'name': 'Applicant',
        'email': 'applicant@example.com',
        'city': 'Laayoune',
        'application': {'business': 'Test company', 'phone': '0000000002'},
      },
    ],
    'catalog': {
      'venues': 10,
      'categories': [
        {'id': 'catering', 'name': 'Catering', 'count': 4},
        {'id': 'photography', 'name': 'Photography', 'count': 4},
        {'id': 'flowers', 'name': 'Flowers', 'count': 4},
      ],
      'byCity': [
        {'city': 'Laayoune', 'count': 6},
        {'city': 'Casablanca', 'count': 5},
      ],
    },
    'quotes': {'total': 3},
  };

  @override
  Future<Map<String, dynamic>> adminUsers() async => {
    'users': [
      {
        'id': 'user-1',
        'role': 'customer',
        'name': 'Normal User',
        'email': 'normal@example.com',
        'city': 'Casablanca',
      },
      {
        'id': 'pending',
        'role': 'pending',
        'name': 'Applicant',
        'email': 'applicant@example.com',
        'city': 'Laayoune',
      },
    ],
    'summary': {
      'total': 2,
      'customer': 1,
      'vendor': 0,
      'pending': 1,
      'rejected': 0,
    },
  };

  @override
  Future<Map<String, dynamic>> vendorsForReview() async => {
    'owners': {'demo-1': 'another'},
    'vendors': [
      {
        'id': 'pending',
        'role': 'pending',
        'name': 'Applicant',
        'email': 'applicant@example.com',
        'city': 'Laayoune',
        'application': {'business': 'Test company', 'phone': '0000000002'},
      },
    ],
  };

  @override
  Future<void> reviewVendor(String id, {String? venue, bool? approve}) async {
    assignment = venue;
  }

  @override
  Future<Map<String, dynamic>> createVendorListing(
    Map<String, Object?> payload,
  ) async {
    createdListing = payload;
    return {'category': payload['category'], 'item': payload};
  }

  @override
  Future<Map<String, dynamic>> purchase(
    String id,
    String venue,
    DateTime date,
    int price,
  ) async {
    return receipt = {
      'id': id,
      'name': this.venue['name'],
      'date': dayKey(date),
      'total': price,
    };
  }

  @override
  Future<List<Map<String, dynamic>>> orders() async => [receipt!];
  @override
  Future<Map<String, dynamic>> createQuote(Map<String, Object> quote) async {
    final record = {...quote, 'status': 'delivered'};
    inbox.add(record);
    return record;
  }

  @override
  Future<Map<String, dynamic>> vendor() async => {
    'venues': [venue],
    'services': vendorServices,
    'requests': inbox,
  };
  @override
  Future<void> setAvailable(String venue, DateTime date, bool available) async {
    published = dayKey(date);
  }
}
