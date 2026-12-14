import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'design.dart';
import 'model.dart';

part 'marketplace.dart';
part 'planner.dart';
part 'quote.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final plan = await Plan.load();
  runApp(MonasebtyApp(plan: plan));
}

class MonasebtyApp extends StatelessWidget {
  const MonasebtyApp({super.key, required this.plan});
  final Plan plan;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Monasebty',
    debugShowCheckedModeBanner: false,
    theme: appTheme(),
    home: _Shell(plan: plan),
  );
}

enum _Page {
  explore(0),
  results(0),
  vendors(0),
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
  profile(3);

  const _Page(this.tab);
  final int? tab;
}

class _Screen {
  const _Screen(this.page, {this.venue, this.request, this.category});
  final _Page page;
  final Venue? venue;
  final QuoteRequest? request;
  final String? category;
}

class _Shell extends StatefulWidget {
  const _Shell({required this.plan});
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

  void open(_Page page, {Venue? venue, String? category}) {
    setState(() => _stack.add(_Screen(page, venue: venue, category: category)));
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

  Widget content() => switch (screen.page) {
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
    _Page.venue => _VenueDetails(
      venue: screen.venue!,
      plan: plan,
      back: back,
      quote: () => open(_Page.quote, venue: screen.venue!),
    ),
    _Page.quote => _QuoteForm(
      venue: screen.venue!,
      plan: plan,
      back: back,
      initialDate: filters.date ?? plan.date,
      onSubmit: confirm,
    ),
    _Page.confirmation => confirmation(screen.request!),
    _Page.saved => saved(),
    _Page.wedding => wedding(),
    _Page.checklist => checklist(),
    _Page.budget => budget(),
    _Page.guests => guests(),
    _Page.requests => requests(),
    _Page.profile => profile(),
  };

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: plan,
    builder: (context, _) {
      final current = screen;
      final tabIndex = current.page.tab;
      final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
      final bottomColor =
          tabIndex != null ||
              {_Page.quote, _Page.venue, _Page.filters}.contains(current.page)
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
                    minimum: const EdgeInsets.only(top: 40),
                    child: Column(
                      children: [
                        Expanded(
                          child: ColoredBox(
                            color: paper,
                            child: KeyedSubtree(
                              key: ObjectKey(current),
                              child: content(),
                            ),
                          ),
                        ),
                        if (tabIndex != null)
                          _Tabs(selected: tabIndex, onTap: tab),
                        ColoredBox(
                          color: bottomColor,
                          child: SizedBox(
                            width: double.infinity,
                            height: bottomInset < 16 ? 16 : bottomInset,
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
                          Container(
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
                            labels[index],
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
