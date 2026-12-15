import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'calendar.dart';
import 'strings.dart';
import 'design.dart';
import 'model.dart';

part 'marketplace.dart';
part 'planner.dart';
part 'quote.dart';
part 'account.dart';
part 'commerce.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final plan = await Plan.load();
  runApp(MonasebtyApp(plan: plan));
}

class MonasebtyApp extends StatefulWidget {
  const MonasebtyApp({super.key, required this.plan});
  final Plan plan;

  @override
  State<MonasebtyApp> createState() => _AppState();
}

class _AppState extends State<MonasebtyApp> {
  late Plan plan = widget.plan;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: plan,
    builder: (context, _) {
      language = plan.language;
      return MaterialApp(
        title: 'Monasebty',
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        locale: Locale(language),
        supportedLocales: const [Locale('en'), Locale('fr'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: _Shell(
          key: ObjectKey(plan),
          plan: plan,
          replace: (value) => setState(() => plan = value),
        ),
      );
    },
  );
}

enum _Page {
  explore(0),
  results(0),
  vendors(0),
  service(null),
  filters(null),
  venue(null),
  quote(null),
  confirmation(null),
  saved(1),
  wedding(2),
  checklist(2),
  budget(2),
  guests(2),
  requests(2),
  vendor(3),
  vendorListings(3),
  admin(3),
  portal(3),
  profile(3);

  const _Page(this.tab);
  final int? tab;
}

class _Screen {
  const _Screen(
    this.page, {
    this.venue,
    this.service,
    this.request,
    this.category,
    this.date,
  });
  final _Page page;
  final Venue? venue;
  final VendorService? service;
  final QuoteRequest? request;
  final String? category;
  final DateTime? date;
}

class _Shell extends StatefulWidget {
  const _Shell({super.key, required this.plan, required this.replace});
  final ValueChanged<Plan> replace;
  final Plan plan;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  final _stack = <_Screen>[const _Screen(_Page.explore)];
  VenueFilters filters = const VenueFilters();
  String query = '';
  Plan get plan => widget.plan;
  _Screen get screen => _stack.last;

  Timer? retryTimer;
  AppLifecycleListener? lifecycle;
  Future<void>? _syncing;
  int _syncVersion = 0;
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: sync);
    if (plan.preferences != null) {
      retryTimer = Timer.periodic(const Duration(seconds: 30), (_) => sync());
    }
  }

  Future<void> sync() => _syncing ??= _sync().whenComplete(() {
    _syncing = null;
  });

  Future<void> _sync() async {
    await plan.refreshCatalog();
    if (!mounted) return;
    if (plan.pending && !plan.expired) await plan.retry();
    if (!mounted) return;
    await plan.refreshAccount();
    if (mounted && plan.catalogOnline) setState(() => _syncVersion++);
  }

  @override
  void dispose() {
    lifecycle?.dispose();
    retryTimer?.cancel();
    super.dispose();
  }

  void open(
    _Page page, {
    Venue? venue,
    VendorService? service,
    String? category,
    DateTime? date,
  }) {
    setState(
      () => _stack.add(
        _Screen(
          page,
          venue: venue,
          service: service,
          category: category,
          date: date,
        ),
      ),
    );
  }

  void back() {
    if (_stack.length > 1) setState(_stack.removeLast);
  }

  void tab(int index) => setState(() {
    _stack
      ..clear()
      ..add(
        _Screen(
          [_Page.explore, _Page.saved, _Page.wedding, _Page.profile][index],
        ),
      );
  });

  void browse({String? search}) => setState(() {
    if (search != null) query = search;
    if (screen.page != _Page.results) _stack.add(const _Screen(_Page.results));
  });

  void clearResults() => setState(() {
    filters = const VenueFilters();
    query = '';
  });

  void applyFilters(VenueFilters value) => setState(() {
    filters = value;
    _stack.removeLast();
    if (screen.page != _Page.results) _stack.add(const _Screen(_Page.results));
  });

  void confirm(QuoteRequest value) => setState(() {
    _stack.removeLast();
    _stack.add(_Screen(_Page.confirmation, request: value));
  });

  void viewRequests() => setState(() {
    _stack
      ..clear()
      ..addAll([const _Screen(_Page.wedding), const _Screen(_Page.requests)]);
  });

  Widget content() {
    final venue = screen.venue == null
        ? null
        : plan.venueById(screen.venue!.id);
    final service = screen.service == null
        ? null
        : plan.serviceById(screen.service!.id);
    if (plan.catalogOnline &&
        ((screen.venue != null && venue == null) ||
            (screen.service != null && service == null))) {
      return Column(
        children: [
          screenHeader('Listing unavailable', back),
          Expanded(
            child: Center(
              child: supporting('This listing is no longer in the directory.'),
            ),
          ),
        ],
      );
    }
    return switch (screen.page) {
      _Page.explore => explore(),
      _Page.results => results(),
      _Page.filters => _Filters(
        plan: plan,
        initial: filters,
        query: query,
        close: back,
        apply: applyFilters,
      ),
      _Page.vendors => vendors(screen.category),
      _Page.service => _VendorDetails(
        service: service ?? screen.service!,
        plan: plan,
        back: back,
      ),
      _Page.venue => _VenueDetails(
        venue: venue ?? screen.venue!,
        plan: plan,
        back: back,
        quote: (date) => open(_Page.quote, venue: screen.venue!, date: date),
      ),
      _Page.quote => _QuoteForm(
        venue: venue ?? screen.venue!,
        plan: plan,
        back: back,
        initialDate: screen.date ?? filters.date ?? plan.date,
        onSubmit: confirm,
      ),
      _Page.confirmation => confirmation(screen.request!),
      _Page.saved => saved(),
      _Page.wedding => wedding(),
      _Page.checklist => checklist(),
      _Page.budget => budget(),
      _Page.guests => guests(),
      _Page.requests => requests(),
      _Page.vendor || _Page.vendorListings => profile(),
      _Page.admin => profile(),
      _Page.portal => _VendorPortalPage(
        plan: plan,
        back: back,
        openPage: open,
        onAuth: ({bool register = false}) =>
            authenticate(register: register, portal: true),
        onSignOut: signOut,
      ),
      _Page.profile => profile(),
    };
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: plan,
    builder: (context, _) {
      if (!plan.expired && plan.role == 'super_admin') {
        return _AdminConsole(
          plan: plan,
          onSignOut: signOut,
          onLanguage: chooseLanguage,
        );
      }
      if (plan.signedIn &&
          !plan.expired &&
          const {'vendor', 'pending', 'rejected'}.contains(plan.role)) {
        final settings = screen.page == _Page.profile;
        return PopScope(
          canPop: _stack.length == 1,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) back();
          },
          child: Scaffold(
            backgroundColor: border,
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ColoredBox(
                  color: paper,
                  child: SafeArea(
                    child: settings
                        ? Column(
                            children: [
                              screenHeader('Vendor dashboard', back),
                              Expanded(child: profile()),
                            ],
                          )
                        : plan.role == 'vendor'
                        ? _VendorPage(
                            plan: plan,
                            back: back,
                            onProfile: () => open(_Page.profile),
                            syncVersion: _syncVersion,
                            initialTab: switch (screen.page) {
                              _Page.vendor => 0,
                              _Page.vendorListings => 1,
                              _ => 2,
                            },
                          )
                        : vendorStatus(),
                  ),
                ),
              ),
            ),
          ),
        );
      }
      final current = plan.expired && plan.role != 'customer'
          ? const _Screen(_Page.profile)
          : screen;
      final tabIndex = current.page.tab;
      final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
      final bottomInset = MediaQuery.paddingOf(context).bottom;
      final bottomColor =
          tabIndex != null ||
              {
                _Page.quote,
                _Page.venue,
                _Page.service,
                _Page.filters,
              }.contains(current.page)
          ? white
          : paper;
      return PopScope(
        canPop: _stack.length == 1,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) back();
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: bottomColor,
          ),
          child: Scaffold(
            backgroundColor: border,
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ColoredBox(
                  color: paper,
                  child: SafeArea(
                    bottom: false,
                    minimum: const EdgeInsets.only(top: 8),
                    child: Column(
                      children: [
                        Expanded(
                          child: ColoredBox(
                            color: paper,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              child: KeyedSubtree(
                                key: ObjectKey(current),
                                child: current.page == _Page.profile
                                    ? profile()
                                    : content(),
                              ),
                            ),
                          ),
                        ),
                        if (tabIndex != null &&
                            (plan.conflict ||
                                plan.expired ||
                                plan.invalidPlan ||
                                plan.cacheError ||
                                plan.pending))
                          TextButton(
                            onPressed: () => tab(3),
                            child: Text(tr(syncLabel)),
                          ),
                        if (tabIndex != null)
                          _Tabs(selected: tabIndex, onTap: tab),
                        ColoredBox(
                          color: bottomColor,
                          child: SizedBox(
                            width: double.infinity,
                            height: keyboardOpen
                                ? 0
                                : (bottomInset < 8 ? 8 : bottomInset),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.selected, required this.onTap});
  final int selected;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    const labels = ['Explore', 'Saved', 'My wedding', 'Profile'];
    const icons = ['SearchMuted', 'HeartMuted', 'CalendarMuted', 'UserMuted'];
    return Material(
      color: white,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: border)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          child: Row(
            children: List.generate(labels.length, (index) {
              final active = index == selected;
              return Expanded(
                child: Semantics(
                  selected: active,
                  button: true,
                  child: InkWell(
                    onTap: () => onTap(index),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Column(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 58,
                            height: 29,
                            decoration: BoxDecoration(
                              color: active ? pink : Colors.transparent,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            alignment: Alignment.center,
                            child: artIcon(icons[index], size: 21),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tr(labels[index]),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: active ? berry : muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
