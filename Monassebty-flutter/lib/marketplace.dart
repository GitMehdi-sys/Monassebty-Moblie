part of 'main.dart';

typedef _Category = ({
  String id,
  String name,
  String description,
  List<Map<String, dynamic>> listings,
  String icon,
  Color color,
});

(String, Color) _categoryStyle(String id) => switch (id) {
  'catering' => ('UtensilsInk', peach),
  'photography' => ('CameraInk', lilac),
  'flowers' => ('FlowerInk', sage),
  _ => ('StarBerry', pink),
};

Future<void> _showLocation(BuildContext context, Plan plan) async {
  var filter = '';
  final selected = await showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, update) {
        final choices = cityMatches(plan.cities, filter);
        return AlertDialog(
          title: Text(tr('Choose a city')),
          content: SizedBox(
            width: 340,
            height: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: InputDecoration(hintText: tr('Search cities')),
                  onChanged: (text) => update(() => filter = text.trim()),
                ),
                if (choices.isEmpty) supporting('No matching cities'),
                Expanded(
                  child: ListView.builder(
                    key: ValueKey(filter),
                    itemCount: choices.length,
                    itemBuilder: (context, i) {
                      final city = choices[i];
                      return ListTile(
                        title: Text(tr(city)),
                        selected: plan.city == city,
                        trailing: plan.city == city
                            ? artIcon('CheckForest')
                            : null,
                        onTap: () => Navigator.pop(context, city),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('Cancel')),
            ),
          ],
        );
      },
    ),
  );
  if (selected != null && selected != plan.city) {
    plan.updateProfile(location: selected);
  }
}

extension _Marketplace on _ShellState {
  List<_Category> get _categories => [
    (
      id: 'venues',
      name: 'Venues',
      description: '',
      listings: const <Map<String, dynamic>>[],
      icon: 'ArchInk',
      color: pink,
    ),
    for (final category in plan.categories)
      (
        id: category['id'] as String,
        name: category['name'] as String,
        description: category['description'] as String,
        listings: (category['listings'] as List? ?? [])
            .cast<Map<String, dynamic>>(),
        icon: _categoryStyle(category['id'] as String).$1,
        color: _categoryStyle(category['id'] as String).$2,
      ),
  ];

  Future<void> searchVenues() async {
    final value = await askForText(
      context,
      'Search venues',
      initial: query,
      label: 'Venue name or area',
      validate: (value) =>
          value.length > 200 ? tr('Use at most 200 characters.') : null,
      action: 'Search',
    );
    if (mounted && value != null) browse(search: value);
  }

  Widget explore() {
    final featured = filters.results('', plan.localVenues).firstOrNull;
    return ListView(
      padding: const EdgeInsets.fromLTRB(21, 6, 27, 16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: heading('Monasebty', size: 35)),
            const SizedBox(width: 8),
            Flexible(
              child: pill(
                tr(plan.city),
                selected: true,
                padding: 12,
                onTap: () => _showLocation(context, plan),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        heading('Create your wedding', size: 36),
        supporting('Search venues and services to build your day.'),
        const SizedBox(height: 6),
        Surface(
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: searchVenues,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(15, 8, 0, 8),
                    child: Row(
                      children: [
                        artIcon('SearchBerry'),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              section('What are you looking for?', size: 15),
                              supporting(
                                '${tr(plan.city)} · ${filters.date == null ? tr("Any date") : dateLabel(filters.date!)}',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => open(_Page.filters),
                icon: artIcon('SlidersBerry', size: 20),
                tooltip: tr('Filters'),
              ),
              const SizedBox(width: 3),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Surface(
          radius: 22,
          outlined: false,
          onTap: () => browse(search: ''),
          child: Stack(
            children: [
              photo('dinner', height: 205, width: double.infinity),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0x001f0c1b),
                        const Color(0x0a1f0c1b),
                        const Color(0x471f0c1b),
                        const Color(0xc91f0c1b),
                        const Color(0xfa1f0c1b),
                      ],
                      stops: const [0, .32, .52, .73, 1],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 19,
                right: 16,
                bottom: 17,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          eyebrow(
                            tr('Wedding venues in {0}', [
                              tr(plan.city),
                            ]).toUpperCase(),
                            color: white,
                          ),
                          const SizedBox(height: 3),
                          heading('Find your venue', size: 38, color: white),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    roundButton(
                      'Browse venues',
                      'ArrowBerry',
                      () => browse(search: ''),
                      outlined: false,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        section('Browse by category'),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            runSpacing: 12,
            children: _categories.indexed.map((entry) {
              final (index, item) = entry;
              return SizedBox(
                width: constraints.maxWidth / 4,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: index == 0
                      ? () => browse(search: '')
                      : () => open(_Page.vendors, category: item.name),
                  child: Column(
                    children: [
                      Container(
                        width: 48,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: item.color,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: artIcon(item.icon, size: 22),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr(item.name),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: section('Featured venues', size: 22)),
            TextButton(
              onPressed: () => browse(search: ''),
              child: Text(tr('View all')),
            ),
          ],
        ),
        if (featured == null)
          supporting('No venues available yet.')
        else
          _VenueCard(
            venue: featured,
            plan: plan,
            compact: true,
            open: () => open(_Page.venue, venue: featured),
          ),
      ],
    );
  }

  Widget results() {
    final listings = filters.results(query, plan.localVenues);
    final active =
        filters.capacity != Capacity.any ||
        filters.minimum > 0 ||
        filters.maximum != null ||
        filters.date != null ||
        query.isNotEmpty;
    return Column(
      children: [
        screenHeader(
          'Explore',
          back,
          action: roundButton(
            'Filters',
            'SlidersInk',
            () => open(_Page.filters),
          ),
        ),
        Expanded(
          child: screenScroll([
            heading('Wedding venues', size: 43),
            const SizedBox(height: 4),
            supporting(
              tr(
                listings.length == 1 ? '1 venue in {1}' : '{0} venues in {1}',
                [listings.length, tr(plan.city)],
              ),
            ),
            const SizedBox(height: 11),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                pill(
                  plan.city,
                  selected: true,
                  onTap: () => _showLocation(context, plan),
                ),
                if (filters.capacity == Capacity.any || filters.date != null)
                  pill(
                    filters.date == null
                        ? 'Any date'
                        : dateLabel(filters.date!),
                    selected: filters.date != null,
                    onTap: () => open(_Page.filters),
                  ),
                pill(
                  filters.capacity == Capacity.any
                      ? 'Guests'
                      : tr('{0} guests', [tr(filters.capacity.label)]),
                  selected: filters.capacity != Capacity.any,
                  onTap: () => open(_Page.filters),
                ),
                if (query.isNotEmpty)
                  pill(query, selected: true, onTap: searchVenues),
              ],
            ),
            if (filters.date != null) ...[
              gap,
              supporting(
                plan.catalogOnline
                    ? 'Only dates published by vendors are shown.'
                    : 'Offline calendar. Dates will be checked before delivery.',
              ),
            ],
            const SizedBox(height: 20),
            for (final venue in listings) ...[
              _VenueCard(
                venue: venue,
                plan: plan,
                open: () => open(_Page.venue, venue: venue),
              ),
              const SizedBox(height: 18),
            ],
            if (listings.isEmpty) ...[
              section('No matching venues'),
              supporting('Try another search or adjust your filters.'),
              gap,
            ],
            if (active) primary('Clear filters', clearResults),
          ], top: 1),
        ),
      ],
    );
  }

  Widget saved() {
    final listings = plan.saved
        .toList()
        .reversed
        .map(plan.venueById)
        .whereType<Venue>()
        .toList();
    return screenScroll([
      heading('Saved venues', size: 48),
      gap,
      supporting('Keep your favourites together as you compare.', size: 16),
      const SizedBox(height: 10),
      Align(
        alignment: Alignment.centerLeft,
        child: pill(
          '${tr('Venues')} · ${listings.length}',
          selected: true,
          padding: 23,
        ),
      ),
      const SizedBox(height: 22),
      for (final venue in listings) ...[
        _VenueCard(
          venue: venue,
          plan: plan,
          open: () => open(_Page.venue, venue: venue),
        ),
        const SizedBox(height: 18),
      ],
      if (listings.isEmpty || listings.length < plan.venues.length) ...[
        const SizedBox(height: 23),
        section(
          listings.isEmpty ? 'No saved venues yet' : 'Still looking?',
          size: 22,
        ),
        const SizedBox(height: 4),
        supporting(tr('Explore more venues around {0}.', [tr(plan.city)])),
        const SizedBox(height: 18),
        primary('Browse venues', () => browse(search: '')),
      ],
    ], top: 20);
  }

  Widget vendors(String? category) => _VendorsPage(
    plan: plan,
    categories: _categories.skip(1).toList(),
    initialCategory: category,
    back: back,
  );
}

class _VendorsPage extends StatefulWidget {
  const _VendorsPage({
    required this.plan,
    required this.categories,
    required this.initialCategory,
    required this.back,
  });
  final Plan plan;
  final List<_Category> categories;
  final String? initialCategory;
  final VoidCallback back;

  @override
  State<_VendorsPage> createState() => _VendorsPageState();
}

class _VendorsPageState extends State<_VendorsPage> {
  late String? selected = widget.categories.any(
    (c) => c.name == widget.initialCategory,
  )
      ? widget.initialCategory
      : null;

  @override
  void didUpdateWidget(covariant _VendorsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCategory != widget.initialCategory) {
      selected = widget.categories.any((c) => c.name == widget.initialCategory)
          ? widget.initialCategory
          : null;
    }
  }

  String _bannerPhoto(_Category? active) => switch (active?.id) {
    'catering' => 'dinner',
    'photography' => 'garden',
    _ => 'florals',
  };

  List<Map<String, dynamic>> _ordered(List<Map<String, dynamic>> items) {
    final city = widget.plan.city;
    return [
      ...items.where((item) => item['city'] == city),
      ...items.where((item) => item['city'] != city),
    ];
  }

  Future<void> _showDetails(_Category category, Map<String, dynamic> item) {
    final name = item['name'] as String;
    final description = item['description'] as String;
    final city = item['city'] as String?;
    final price = item['price'] as int?;
    final rate = item['rate'] as String?;
    final specialty = item['specialty'] as String?;
    final image = item['photo'] as String? ?? _bannerPhoto(category);
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: paper,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: const BorderSide(color: border),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    photo(
                      image,
                      width: double.infinity,
                      height: 170,
                      radius: 18,
                    ),
                    PositionedDirectional(
                      top: 10,
                      end: 10,
                      child: roundButton(
                        'Close',
                        'CloseInk',
                        () => Navigator.pop(context),
                        size: 38,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                eyebrow(tr(specialty ?? category.name).toUpperCase()),
                const SizedBox(height: 4),
                heading(name, size: 32),
                if (city != null || rate != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (city != null) ...[
                        artIcon('PinBerry', size: 15),
                        const SizedBox(width: 5),
                        Expanded(child: supporting(tr(city), size: 14)),
                      ] else
                        const Spacer(),
                      if (rate != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: pink,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              artIcon('StarBerry', size: 14),
                              const SizedBox(width: 4),
                              Text(
                                rate,
                                style: const TextStyle(
                                  color: ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                supporting(description, size: 15),
                if (price != null) ...[
                  const SizedBox(height: 14),
                  Surface(
                    color: pink,
                    outlined: false,
                    radius: 16,
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr('From {0}', [money(price)]),
                            style: const TextStyle(
                              color: berry,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                primary('Done', () => Navigator.pop(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _vendorCard(_Category category, Map<String, dynamic> item) {
    final name = item['name'] as String;
    final description = item['description'] as String;
    final city = item['city'] as String?;
    final price = item['price'] as int?;
    final rate = item['rate'] as String?;
    final specialty = item['specialty'] as String?;
    final thumb = item['photo'] as String?;
    final inCity = city == widget.plan.city;
    return Surface(
      radius: 20,
      onTap: () => _showDetails(category, item),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (thumb != null)
                photo(thumb, width: 64, height: 64, radius: 14)
              else
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: category.color,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: artIcon(category.icon, size: 22),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (specialty != null) ...[
                      eyebrow(tr(specialty).toUpperCase()),
                      const SizedBox(height: 2),
                    ],
                    section(name, size: 18),
                    if (city != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          artIcon('PinBerry', size: 14),
                          const SizedBox(width: 4),
                          Flexible(
                            child: supporting(
                              inCity
                                  ? '${tr(city)} · ${tr('Your city')}'
                                  : tr(city),
                              size: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (rate != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: pink,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      artIcon('StarBerry', size: 14),
                      const SizedBox(width: 4),
                      Text(
                        rate,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          supporting(description, size: 14),
          if (price != null) ...[
            const Divider(color: border, height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr('From {0}', [money(price)]),
                    style: const TextStyle(
                      color: berry,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  tr('View details'),
                  style: const TextStyle(
                    color: ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 4),
                artIcon('ChevronMuted', size: 16),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = selected == null
        ? null
        : widget.categories.where((c) => c.name == selected).firstOrNull;
    final visible = active == null ? widget.categories : [active];
    return Column(
      children: [
        screenHeader('Explore', widget.back),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 10),
          child: Row(
            children: [
              pill(
                'All',
                selected: selected == null,
                onTap: () => setState(() => selected = null),
              ),
              for (final item in widget.categories) ...[
                const SizedBox(width: 8),
                pill(
                  item.name,
                  selected: selected == item.name,
                  onTap: () => setState(() => selected = item.name),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: KeyedSubtree(
            key: ValueKey(selected),
            child: screenScroll([
            heading('Wedding vendors', size: 40),
            const SizedBox(height: 4),
            supporting('Find the people who bring your day together.'),
            const SizedBox(height: 16),
            Surface(
              radius: 22,
              outlined: false,
              child: Stack(
                children: [
                  photo(
                    _bannerPhoto(active),
                    width: double.infinity,
                    height: 164,
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0x001f0c1b),
                            const Color(0x551f0c1b),
                            const Color(0xdf1f0c1b),
                          ],
                          stops: const [0, .45, 1],
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: 18,
                    end: 18,
                    bottom: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        eyebrow(
                          tr(
                            active == null ? 'Browse by category' : active.name,
                          ).toUpperCase(),
                          color: peach,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          active == null
                              ? tr('{0} categories', [widget.categories.length])
                              : tr('{0} services', [active.listings.length]),
                          style: const TextStyle(
                            color: white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            for (final item in visible) ...[
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: item.color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: artIcon(item.icon, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        section(item.name, size: 20),
                        supporting(item.description, size: 13),
                      ],
                    ),
                  ),
                  if (item.listings.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: pink,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${item.listings.length}',
                        style: const TextStyle(
                          color: berry,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              gap,
              if (item.listings.isEmpty)
                Surface(
                  padding: const EdgeInsets.all(16),
                  child: supporting(
                    tr('No listings for {0} yet.', [tr(item.name)]),
                  ),
                )
              else
                for (final listing in _ordered(item.listings)) ...[
                  _vendorCard(item, listing),
                  gap,
                ],
              const SizedBox(height: 8),
            ],
          ], top: 8),
          ),
        ),
      ],
    );
  }
}

class _VenueCard extends StatelessWidget {
  const _VenueCard({
    required this.venue,
    required this.plan,
    required this.open,
    this.compact = false,
  });
  final Venue venue;
  final Plan plan;
  final VoidCallback open;
  final bool compact;

  @override
  Widget build(BuildContext context) => Surface(
    radius: 22,
    child: Stack(
      children: [
        InkWell(
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: compact
                ? Row(
                    children: [
                      photo(venue.photo, width: 83, height: 83, radius: 12),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(end: 37),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              heading(venue.name, size: 25),
                              supporting(
                                '${tr('Up to {0} guests', [venue.capacity])} · ${venue.rate}',
                                size: 13,
                              ),
                              const SizedBox(height: 5),
                              _venuePrice(venue, size: 13),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      photo(
                        venue.photo,
                        width: double.infinity,
                        height: 126,
                        radius: 15,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 6, 8, 3),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: heading(venue.name, size: 25)),
                                const SizedBox(width: 5),
                                _rating(venue, badge: true),
                              ],
                            ),
                            const SizedBox(height: 3),
                            supporting(
                              '${tr(venue.area)} · ${tr('Up to {0} guests', [venue.capacity])}',
                            ),
                            const Divider(color: border, height: 8),
                            _venuePrice(venue),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        PositionedDirectional(
          end: compact ? 2 : 19,
          top: compact ? 6 : 14,
          child: _saveVenue(venue, plan, size: 46),
        ),
      ],
    ),
  );
}

Widget _venuePrice(Venue venue, {double size = 14}) => Text(
  tr('From {0}', [money(venue.price)]),
  style: TextStyle(color: berry, fontSize: size, fontWeight: FontWeight.w700),
);

Widget _saveVenue(
  Venue venue,
  Plan plan, {
  double size = 48,
  bool outlined = false,
}) {
  final saved = plan.saved.contains(venue.id);
  return roundButton(
    saved
        ? tr('Remove {0} from saved venues', [venue.name])
        : tr('Save {0}', [venue.name]),
    'HeartBerry',
    () => plan.toggleSaved(venue),
    size: size,
    color: saved ? pink : white,
    outlined: outlined && !saved,
  );
}

Widget _rating(Venue venue, {bool badge = false}) => Container(
  padding: EdgeInsets.symmetric(horizontal: badge ? 7 : 0, vertical: 4),
  decoration: BoxDecoration(
    color: badge ? pink : Colors.transparent,
    borderRadius: BorderRadius.circular(20),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      artIcon('StarBerry', size: badge ? 14 : 16),
      const SizedBox(width: 4),
      Text(
        venue.rating,
        style: TextStyle(
          color: ink,
          fontSize: badge ? 12 : 14,
          fontWeight: badge ? FontWeight.w500 : FontWeight.w700,
        ),
      ),
    ],
  ),
);

class _VenueDetails extends StatefulWidget {
  const _VenueDetails({
    required this.venue,
    required this.plan,
    required this.back,
    required this.quote,
  });
  final Venue venue;
  final Plan plan;
  final VoidCallback back;
  final ValueChanged<DateTime?> quote;

  @override
  State<_VenueDetails> createState() => _VenueDetailsState();
}

class _VenueDetailsState extends State<_VenueDetails> {
  String? selection;
  Venue get venue => widget.venue;

  @override
  Widget build(BuildContext context) {
    final garden = venue.photo == 'garden';
    return Column(
      children: [
        screenHeader(
          'Venue details',
          widget.back,
          action: _saveVenue(venue, widget.plan, outlined: true),
        ),
        Expanded(
          child: screenScroll([
            photo(
              selection ?? venue.photo,
              width: double.infinity,
              height: 234,
              radius: 22,
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (index, image) in venue.gallery.indexed)
                  Semantics(
                    label: tr('Show venue photo {0}', [index + 1]),
                    button: true,
                    selected: image == (selection ?? venue.photo),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => selection = image),
                      child: photo(image, width: 76, height: 48, radius: 10),
                    ),
                  ),
              ],
            ),
            const Divider(color: border, height: 27),
            eyebrow(tr(venue.type).toUpperCase()),
            const SizedBox(height: 5),
            heading(venue.name, size: 44),
            const SizedBox(height: 8),
            Row(
              children: [
                artIcon('PinBerry', size: 16),
                const SizedBox(width: 6),
                Expanded(child: supporting(venue.area)),
                _rating(venue),
                const SizedBox(width: 8),
              ],
            ),
            const SizedBox(height: 17),
            Surface(
              color: garden ? sage : lilac,
              outlined: false,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  artIcon(garden ? 'PeopleForest' : 'PeopleDark'),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tr('Up to {0} guests', [venue.capacity]),
                      style: TextStyle(
                        color: garden ? forest : plum,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            section('Available dates'),
            gap,
            if (venue.availableDates.isEmpty)
              supporting('No dates published yet.'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final day in venue.availableDates.take(6))
                  pill(
                    dateLabel(DateTime.parse(day)),
                    onTap: () => widget.quote(DateTime.parse(day)),
                  ),
                if (venue.availableDates.length > 6)
                  TextButton(
                    onPressed: () async {
                      final day = await selectDate(
                        context,
                        null,
                        available: venue.availableDates,
                      );
                      if (day != null && mounted) widget.quote(day);
                    },
                    child: Text(tr('View all')),
                  ),
              ],
            ),
            gap,
            section('About the venue'),
            const SizedBox(height: 3),
            supporting(venue.description, size: 16),
          ], top: 8),
        ),
        stickyAction(
          'Request a quote',
          () => widget.quote(null),
          note: venue.connected
              ? tr('From {0}', [money(venue.price)])
              : tr('Save a quote draft in your wedding plan.'),
        ),
      ],
    );
  }
}

class _Filters extends StatefulWidget {
  const _Filters({
    required this.plan,
    required this.initial,
    required this.query,
    required this.close,
    required this.apply,
  });
  final Plan plan;
  final VenueFilters initial;
  final String query;
  final VoidCallback close;
  final ValueChanged<VenueFilters> apply;

  @override
  State<_Filters> createState() => _FiltersState();
}

class _FiltersState extends State<_Filters> {
  late DateTime? date = widget.initial.date;
  late Capacity capacity = widget.initial.capacity;
  late int minimum = widget.initial.minimum;
  late int? maximum = widget.initial.maximum;

  Future<void> chooseDate() async {
    if (date != null) {
      final choice = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(dateLabel(date!)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('Use any date')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr('Choose date')),
            ),
          ],
        ),
      );
      if (!mounted || choice == null) return;
      if (!choice) {
        setState(() => date = null);
        return;
      }
    }
    if (widget.plan.preferences != null) {
      await widget.plan.refreshCatalog();
      if (!mounted) return;
    }
    final value = await selectDate(context, date);
    if (mounted && value != null) setState(() => date = value);
  }

  Future<void> editBudget({required bool min}) async {
    final value = await askForText(
      context,
      min ? 'Minimum budget' : 'Maximum budget',
      initial: min ? '$minimum' : (maximum?.toString() ?? ''),
      label: 'Amount in MAD',
      inputType: TextInputType.number,
      validate: (value) {
        if (!min && value.isEmpty) return null;
        final error = nonnegativeInteger(value);
        if (error != null) return error;
        final amount = int.parse(value);
        if (min && maximum != null && amount > maximum!) {
          return tr('Enter at most {0}.', [money(maximum!)]);
        }
        if (!min && amount < minimum) {
          return tr('Enter at least {0}.', [money(minimum)]);
        }
        return null;
      },
    );
    if (!mounted || value == null) return;
    setState(() {
      if (min) {
        minimum = int.parse(value);
      } else {
        maximum = int.tryParse(value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final draft = VenueFilters(
      date: date,
      capacity: capacity,
      minimum: minimum,
      maximum: maximum,
    );
    final count = draft.results(widget.query, widget.plan.localVenues).length;
    return Column(
      children: [
        screenHeader('Filters', widget.close, backIcon: 'CloseInk'),
        Expanded(
          child: screenScroll([
            heading('Narrow your search', size: 43),
            const SizedBox(height: 5),
            supporting('Start with what you know. Leave the rest open.'),
            const SizedBox(height: 30),
            section('Location & date', size: 20),
            gap,
            labeledControl(
              'CITY',
              widget.plan.city,
              icon: 'PinBerry',
              onTap: () => _showLocation(context, widget.plan),
            ),
            gap,
            labeledControl(
              'WEDDING DATE',
              date == null ? 'Any date' : dateLabel(date!),
              icon: 'CalendarBerry',
              onTap: chooseDate,
            ),
            const SizedBox(height: 24),
            section('Venue capacity', size: 20),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final controls = Capacity.values
                    .map(
                      (value) => pill(
                        value.label,
                        selected: capacity == value,
                        padding: 10,
                        onTap: () => setState(() => capacity = value),
                      ),
                    )
                    .toList();
                if (language != "en" ||
                    constraints.maxWidth < 315 ||
                    MediaQuery.textScalerOf(context).scale(13) > 15) {
                  return Wrap(spacing: 8, runSpacing: 8, children: controls);
                }
                return Row(
                  children: [
                    for (final (index, control) in controls.indexed) ...[
                      if (index > 0) const SizedBox(width: 8),
                      Expanded(
                        flex: index == 1
                            ? 13
                            : index == 2
                            ? 12
                            : 10,
                        child: control,
                      ),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 15),
            const Divider(color: border),
            const SizedBox(height: 16),
            section('Venue budget', size: 20),
            const SizedBox(height: 3),
            supporting('Starting price in MAD'),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: labeledControl(
                    'MINIMUM',
                    money(minimum),
                    onTap: () => editBudget(min: true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: labeledControl(
                    'MAXIMUM',
                    maximum == null ? 'Any price' : money(maximum!),
                    onTap: () => editBudget(min: false),
                  ),
                ),
              ],
            ),
          ], top: 11),
        ),
        stickyAction(
          tr(count == 1 ? 'Show 1 venue' : 'Show {0} venues', [count]),
          () => widget.apply(draft),
        ),
      ],
    );
  }
}
