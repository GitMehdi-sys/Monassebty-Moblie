part of 'main.dart';

extension _Planner on _ShellState {
  String get progressLabel =>
      '${plan.tasksDone} of ${plan.tasks.length} tasks complete';

  Widget wedding() => screenScroll([
    heading('My wedding', size: 50),
    const SizedBox(height: 10),
    supporting('Track your plans and the venues you contact.', size: 16),
    const SizedBox(height: 30),
    Surface(
      color: plum,
      radius: 22,
      outlined: false,
      padding: const EdgeInsets.fromLTRB(17, 17, 17, 28),
      onTap: () async {
        final value = await selectDate(context, plan.date);
        if (mounted && value != null) plan.setDate(value);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    eyebrow('WEDDING DATE', color: peach),
                    const SizedBox(height: 6),
                    heading(dateLabel(plan.date), size: 40, color: white),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: artIcon('CalendarWhite', size: 25),
              ),
              const SizedBox(width: 5),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            progressLabel,
            style: const TextStyle(
              color: white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: plan.tasksDone / plan.tasks.length,
            minHeight: 7,
            semanticsLabel: 'Wedding checklist progress',
            backgroundColor: berry,
            color: peach,
            borderRadius: BorderRadius.circular(6),
          ),
        ],
      ),
    ),
    const SizedBox(height: 24),
    section('Planning tools'),
    const SizedBox(height: 12),
    menuRow(
      'Checklist',
      '${plan.tasks.length - plan.tasksDone} tasks left',
      'ListInk',
      lilac,
      () => open(_Page.checklist),
    ),
    const SizedBox(height: 10),
    menuRow(
      'Budget',
      'Track estimated costs',
      'WalletInk',
      peach,
      () => open(_Page.budget),
    ),
    const SizedBox(height: 10),
    menuRow(
      'Guest list',
      '${grouped(plan.guestCount)} guests planned',
      'PeopleInk',
      sage,
      () => open(_Page.guests),
    ),
    const SizedBox(height: 10),
    menuRow(
      'Venue requests',
      'Review your quote requests',
      'MailInk',
      pink,
      () => open(_Page.requests),
    ),
  ], top: 20);

  Widget plannerPage(String title, String subtitle, List<Widget> children) =>
      Column(
        children: [
          screenHeader('My wedding', back),
          Expanded(
            child: screenScroll([
              heading(title, size: 46),
              const SizedBox(height: 7),
              supporting(subtitle),
              const SizedBox(height: 37),
              ...children,
            ], top: 8),
          ),
        ],
      );

  Widget checklist() {
    return plannerPage('Checklist', progressLabel, [
      for (final (index, task) in plan.checklist.indexed) ...[
        Surface(
          child: Semantics(
            checked: plan.tasks[index],
            child: InkWell(
              onTap: () => plan.toggleTask(index),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 25,
                      height: 25,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: plan.tasks[index] ? sage : white,
                        border: plan.tasks[index]
                            ? null
                            : Border.all(color: border),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: plan.tasks[index]
                          ? artIcon('CheckForest', size: 17)
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          section(task['title'] as String, size: 16),
                          const SizedBox(height: 4),
                          supporting(
                            task['id'] == 'date'
                                ? dateLabel(plan.date)
                                : task['subtitle'] as String,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
      ],
      const SizedBox(height: 20),
      primary('Browse venues', () => browse(search: '')),
    ]);
  }

  Widget totalCard(
    String label,
    String total,
    String subtitle,
    Color color,
    Color accent,
  ) => Surface(
    color: color,
    radius: 22,
    outlined: false,
    padding: const EdgeInsets.all(17),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        eyebrow(label, color: accent),
        const SizedBox(height: 9),
        heading(total, size: 40),
        const SizedBox(height: 7),
        supporting(subtitle),
      ],
    ),
  );

  Widget editableRow(String title, String value, VoidCallback action) => Column(
    children: [
      InkWell(
        onTap: action,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 17),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const Divider(color: border, height: 1),
    ],
  );

  Future<void> editNumber(
    String label,
    int initial,
    String inputLabel,
    ValueChanged<int> save,
  ) async {
    final value = await askForText(
      context,
      label,
      initial: '$initial',
      label: inputLabel,
      inputType: TextInputType.number,
      validate: nonnegativeInteger,
    );
    if (mounted && value != null) save(int.parse(value));
  }

  Widget budget() => plannerPage('Budget', 'Keep track of estimates in MAD.', [
    totalCard(
      'TOTAL ESTIMATE',
      money(plan.estimatedBudget),
      'Across ${plan.budget.length} categories',
      lilac,
      berry,
    ),
    const SizedBox(height: 31),
    section('Estimates by category'),
    const SizedBox(height: 9),
    for (final estimate in plan.budget.entries)
      editableRow(
        estimate.key,
        money(estimate.value),
        () => editNumber(
          '${estimate.key} estimate',
          estimate.value,
          'Amount in MAD',
          (value) => plan.setEstimate(estimate.key, value),
        ),
      ),
  ]);

  Widget guests() =>
      plannerPage('Guest list', 'Plan how many people to invite.', [
        totalCard(
          'PLANNED GUESTS',
          '${grouped(plan.guestCount)} guests',
          'Across ${plan.groups.length} groups',
          sage,
          forest,
        ),
        const SizedBox(height: 31),
        section('Guest groups'),
        const SizedBox(height: 9),
        for (final group in plan.groups.entries)
          editableRow(
            group.key,
            '${grouped(group.value)} guests',
            () => editNumber(
              group.key,
              group.value,
              'Number of guests',
              (value) => plan.setGuestCount(group.key, value),
            ),
          ),
      ]);

  Widget requests() => plannerPage(
    'Venue requests',
    'Review your saved quote requests.',
    [
      if (plan.requests.isEmpty) ...[
        section('No requests yet'),
        supporting('Choose a venue to prepare a quote request.'),
      ],
      for (final request in plan.requests) ...[
        Surface(
          padding: const EdgeInsets.all(12),
          onTap: () => _requestDetails(request),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  photo(
                    plan.venueById(request.venueId)?.photo ?? 'dinner',
                    width: 77,
                    height: 67,
                    radius: 10,
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        section(
                          plan.venueById(request.venueId)?.name ??
                              request.venueId,
                          size: 17,
                        ),
                        const SizedBox(height: 5),
                        supporting(
                          '${dateLabel(request.date)} · ${request.guests} guests',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: peach,
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                child: const Text(
                  'Saved request',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        gap,
      ],
      const SizedBox(height: 22),
      primary('Browse venues', () => browse(search: '')),
    ],
  );

  Future<void> _requestDetails(QuoteRequest request) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(plan.venueById(request.venueId)?.name ?? request.venueId),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${dateLabel(request.date)} · ${request.guests} guests'),
            gap,
            Text(request.email),
            if (request.message.isNotEmpty) ...[gap, Text(request.message)],
            gap,
            supporting('Saved to your wedding plan.'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    ),
  );

  Widget profile() => screenScroll([
    heading('Profile', size: 50),
    const SizedBox(height: 34),
    Surface(
      color: pink,
      radius: 22,
      outlined: false,
      padding: const EdgeInsets.all(13),
      child: Row(
        children: [
          Container(
            width: 61,
            height: 61,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: white,
              shape: BoxShape.circle,
            ),
            child: artIcon('UserBerry', size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                section('Demo profile'),
                const SizedBox(height: 3),
                supporting('you@example.com'),
              ],
            ),
          ),
        ],
      ),
    ),
    const SizedBox(height: 32),
    section('Preferences', size: 22),
    const SizedBox(height: 12),
    menuRow(
      'Language',
      'English',
      'GlobeInk',
      lilac,
      () => profileInfo(
        'Language',
        'The Flutter concept is available in English.',
      ),
    ),
    const SizedBox(height: 10),
    menuRow(
      'Location',
      '${plan.city}, ${plan.country}',
      'PinInk',
      peach,
      () => _showLocation(context, plan),
    ),
    const SizedBox(height: 10),
    menuRow(
      'Help',
      'Frequently asked questions',
      'HelpInk',
      sage,
      () => profileInfo(
        'Help',
        'Browse sample venues in Explore and tap the heart to compare favourites. '
            'My wedding keeps your planning details and quote requests. They sync to the Monasebty service when it is available.',
      ),
    ),
  ], top: 20);

  Future<void> profileInfo(String title, String message) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}
