part of 'main.dart';

String roleLabel(String role) => tr(switch (role) {
  'super_admin' => 'Super admin',
  'vendor' => 'Verified vendor',
  'pending' => 'Pending verification',
  'rejected' => 'Vendor access denied',
  _ => 'Customer',
});

class _ChartEntry {
  const _ChartEntry(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;
}

class _BarChartCard extends StatelessWidget {
  const _BarChartCard({
    required this.title,
    required this.subtitle,
    required this.entries,
  });
  final String title;
  final String subtitle;
  final List<_ChartEntry> entries;

  @override
  Widget build(BuildContext context) {
    final peak = entries.fold<int>(
      1,
      (best, item) => item.value > best ? item.value : best,
    );
    return Surface(
      radius: 22,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          section(title, size: 19),
          const SizedBox(height: 2),
          supporting(subtitle, size: 13),
          const SizedBox(height: 16),
          SizedBox(
            height: 150,
            child: CustomPaint(
              painter: _BarChartPainter(entries: entries, maxValue: peak),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final entry in entries)
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        '${entry.value}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tr(entry.label),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: muted),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  const _BarChartPainter({required this.entries, required this.maxValue});
  final List<_ChartEntry> entries;
  final int maxValue;

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.isEmpty) return;
    final gridPaint = Paint()
      ..color = border
      ..strokeWidth = 1;
    for (int i = 0; i <= 3; i++) {
      final y = size.height - (size.height * (i / 3));
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final slotWidth = size.width / entries.length;
    final barWidth = (slotWidth * 0.46).clamp(14.0, 44.0);
    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final ratio = maxValue == 0 ? 0.0 : entry.value / maxValue;
      final barHeight = (size.height - 10) * ratio;
      final left = i * slotWidth + (slotWidth - barWidth) / 2;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(
          left,
          size.height - barHeight,
          barWidth,
          barHeight < 4 && entry.value > 0 ? 4 : barHeight,
        ),
        topLeft: const Radius.circular(10),
        topRight: const Radius.circular(10),
      );
      canvas.drawRRect(rect, Paint()..color = entry.color);
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) =>
      oldDelegate.entries != entries || oldDelegate.maxValue != maxValue;
}

class _HorizontalGraphCard extends StatelessWidget {
  const _HorizontalGraphCard({required this.title, required this.entries});
  final String title;
  final List<_ChartEntry> entries;

  @override
  Widget build(BuildContext context) {
    final peak = entries.fold<int>(
      1,
      (best, item) => item.value > best ? item.value : best,
    );
    return Surface(
      radius: 22,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          section(title, size: 19),
          const SizedBox(height: 14),
          if (entries.isEmpty)
            supporting('No data yet.')
          else
            for (final entry in entries) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tr(entry.label),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                  ),
                  Text(
                    '${entry.value}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: berry,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: peak == 0 ? 0 : entry.value / peak,
                  minHeight: 9,
                  backgroundColor: pink,
                  color: entry.color,
                ),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _ListingEditorDialog extends StatefulWidget {
  const _ListingEditorDialog({
    required this.plan,
    required this.onSave,
    this.initialCategory = 'venues',
    this.lockCategory = false,
    this.initial,
  });
  final Plan plan;
  final String initialCategory;
  final bool lockCategory;
  final Map<String, dynamic>? initial;
  final Future<void> Function(Map<String, Object?> payload) onSave;

  @override
  State<_ListingEditorDialog> createState() => _ListingEditorDialogState();
}

class _ListingEditorDialogState extends State<_ListingEditorDialog> {
  final form = GlobalKey<FormState>();
  late String category = widget.initialCategory;
  late String city = widget.initial?['city'] as String? ?? widget.plan.city;
  late String selectedPhoto =
      widget.initial?['photo'] as String? ??
      (widget.initialCategory == 'catering'
          ? 'dinner'
          : widget.initialCategory == 'flowers'
          ? 'florals'
          : 'garden');
  late final name = TextEditingController(
    text: widget.initial?['name'] as String? ?? '',
  );
  late final price = TextEditingController(
    text: widget.initial?['price']?.toString() ?? '',
  );
  late final capacity = TextEditingController(
    text: widget.initial?['capacity']?.toString() ?? '150',
  );
  late final typeOrSpecialty = TextEditingController(
    text:
        (widget.initial?['type'] ?? widget.initial?['specialty'] ?? '')
            as String,
  );
  late final description = TextEditingController(
    text: widget.initial?['description'] as String? ?? '',
  );
  bool busy = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    price.dispose();
    capacity.dispose();
    typeOrSpecialty.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> _pickCity() async {
    var filter = '';
    final chosen = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          final matches = cityMatches(widget.plan.cities, filter);
          return AlertDialog(
            title: Text(tr('Choose a city')),
            content: SizedBox(
              width: 320,
              height: 320,
              child: Column(
                children: [
                  TextField(
                    decoration: InputDecoration(hintText: tr('Search cities')),
                    onChanged: (v) => update(() => filter = v.trim()),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: matches.length,
                      itemBuilder: (context, i) => ListTile(
                        title: Text(tr(matches[i])),
                        selected: matches[i] == city,
                        onTap: () => Navigator.pop(context, matches[i]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (chosen != null && mounted) setState(() => city = chosen);
  }

  Future<void> _submit() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    final payload = <String, Object?>{
      'category': category,
      'name': name.text.trim(),
      'city': city,
      'price': int.parse(price.text.trim()),
      'description': description.text.trim(),
      'photo': selectedPhoto,
      if (category == 'venues') ...{
        'capacity': int.parse(capacity.text.trim()),
        if (typeOrSpecialty.text.trim().isNotEmpty)
          'type': typeOrSpecialty.text.trim(),
      } else if (typeOrSpecialty.text.trim().isNotEmpty)
        'specialty': typeOrSpecialty.text.trim(),
    };
    try {
      await widget.onSave(payload);
      if (mounted) Navigator.pop(context, true);
    } on ApiError catch (e) {
      if (mounted) {
        setState(() {
          error = e.code == 403
              ? 'Permission denied.'
              : e.code == 400
              ? 'Check your details.'
              : 'Could not save listing.';
          busy = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'Could not save listing.';
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = [
      ('venues', 'Venues'),
      for (final c in widget.plan.categories)
        (c['id'] as String, c['name'] as String),
    ];
    final isVenue = category == 'venues';
    final editing = widget.initial != null;
    return PopScope(
      canPop: !busy,
      child: Dialog(
        backgroundColor: paper,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: const BorderSide(color: border),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: eyebrow(
                          editing ? 'EDIT LISTING' : 'NEW LISTING',
                        ),
                      ),
                      roundButton('Close', 'CloseInk', () {
                        if (!busy) Navigator.pop(context);
                      }, size: 38),
                    ],
                  ),
                  const SizedBox(height: 6),
                  heading(editing ? 'Update listing' : 'Add listing', size: 32),
                  const SizedBox(height: 12),
                  eyebrow('CATEGORY', color: muted),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (id, label) in categories)
                        if (!widget.lockCategory || id == category)
                          pill(
                            label,
                            selected: category == id,
                            onTap: busy || widget.lockCategory
                                ? null
                                : () => setState(() => category = id),
                          ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: name,
                    decoration: InputDecoration(labelText: tr('Name')),
                    validator: (v) => v!.trim().isEmpty || v.trim().length > 100
                        ? tr('Check your details.')
                        : null,
                  ),
                  gap,
                  labeledControl(
                    'CITY',
                    tr(city),
                    icon: 'PinBerry',
                    onTap: busy ? null : _pickCity,
                  ),
                  gap,
                  TextFormField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: tr('Starting price in MAD'),
                    ),
                    validator: (v) => nonnegativeInteger(
                      v?.trim() ?? '',
                      maximum: 2000000000,
                    ),
                  ),
                  gap,
                  if (isVenue) ...[
                    TextFormField(
                      controller: capacity,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: tr('Maximum guests'),
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        return n == null || n < 1 || n > 50000
                            ? tr('Check your details.')
                            : null;
                      },
                    ),
                    gap,
                  ],
                  TextFormField(
                    controller: typeOrSpecialty,
                    decoration: InputDecoration(
                      labelText: tr(isVenue ? 'Venue type' : 'Specialty'),
                    ),
                  ),
                  gap,
                  eyebrow('PHOTO', color: muted),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in [
                        'garden',
                        'terrace',
                        'dinner',
                        'florals',
                      ])
                        pill(
                          p,
                          selected: selectedPhoto == p,
                          onTap: busy
                              ? null
                              : () => setState(() => selectedPhoto = p),
                        ),
                    ],
                  ),
                  gap,
                  TextFormField(
                    controller: description,
                    maxLines: 3,
                    decoration: InputDecoration(labelText: tr('Description')),
                    validator: (v) =>
                        v!.trim().isEmpty || v.trim().length > 2000
                        ? tr('Check your details.')
                        : null,
                  ),
                  if (error != null) ...[
                    gap,
                    Surface(
                      color: pink,
                      outlined: false,
                      radius: 14,
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        tr(error!),
                        style: const TextStyle(
                          color: berry,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  primary(
                    busy ? 'Please wait…' : (editing ? 'Save' : 'Add listing'),
                    busy ? null : _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminConsole extends StatefulWidget {
  const _AdminConsole({
    required this.plan,
    required this.onSignOut,
    required this.onLanguage,
  });
  final Plan plan;
  final Future<void> Function() onSignOut;
  final Future<void> Function() onLanguage;

  @override
  State<_AdminConsole> createState() => _AdminConsoleState();
}

class _AdminConsoleState extends State<_AdminConsole> {
  int tabIndex = 0;
  String userFilter = 'all';
  String manageCategory = 'all';
  bool busy = false;
  late Future<Map<String, dynamic>> _dashboard = widget.plan.api!
      .adminDashboard();
  late Future<Map<String, dynamic>> _users = widget.plan.api!.adminUsers();

  void refresh() {
    setState(() {
      _dashboard = widget.plan.api!.adminDashboard();
      _users = widget.plan.api!.adminUsers();
    });
    widget.plan.refreshCatalog();
  }

  Future<void> _decideVendor(
    Map<String, dynamic> vendor,
    Map owners,
    bool approve,
  ) async {
    final id = vendor['id'] as String;
    final business =
        vendor['application']?['business'] as String? ?? vendor['name'];
    String? venueId;
    if (approve) {
      final choices = widget.plan.venues
          .where((v) => !owners.containsKey(v.id))
          .toList();
      final result = await showDialog<String>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(tr('Approve')),
          children: [
            ListTile(
              title: Text(tr('Approve vendor account')),
              subtitle: Text(
                tr('Vendor can add their own venues and services.'),
              ),
              onTap: () => Navigator.pop(context, ''),
            ),
            if (choices.isNotEmpty) const Divider(color: border),
            for (final v in choices)
              ListTile(
                title: Text(v.name),
                subtitle: Text(tr(v.city)),
                onTap: () => Navigator.pop(context, v.id),
              ),
          ],
        ),
      );
      if (result == null || !mounted) return;
      venueId = result.isEmpty ? null : result;
    } else {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            tr(vendor['role'] == 'vendor' ? 'Revoke access' : 'Reject'),
          ),
          content: Text(tr('Deny {0} access to all vendor tools?', [business])),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                tr(vendor['role'] == 'vendor' ? 'Revoke access' : 'Reject'),
              ),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() => busy = true);
    try {
      await widget.plan.api!.reviewVendor(id, approve: approve, venue: venueId);
      if (mounted) refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not update access. Refresh and try again.'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _setUserRole(String id, String role) async {
    setState(() => busy = true);
    try {
      await widget.plan.api!.updateAdminUser(id, role: role);
      if (mounted) refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Could not update access. Refresh and try again.'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _deleteUser(Map<String, dynamic> user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete user')),
        content: Text(tr('Remove {0} permanently?', [user['name'] as String])),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.plan.api!.deleteAdminUser(user['id'] as String);
      if (mounted) refresh();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _openListingEditor({
    String initialCategory = 'venues',
    Map<String, dynamic>? initial,
    String? id,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ListingEditorDialog(
        plan: widget.plan,
        initialCategory: initialCategory,
        lockCategory: id != null && initialCategory == 'venues',
        initial: initial,
        onSave: (payload) async {
          if (id == null) {
            await widget.plan.api!.createAdminListing(payload);
          } else {
            await widget.plan.api!.updateAdminListing(id, payload);
          }
        },
      ),
    );
    if (saved == true && mounted) refresh();
  }

  Future<void> _deleteListing(String id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete listing')),
        content: Text(tr('Delete {0} from the catalog?', [name])),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.plan.api!.deleteAdminListing(id);
      if (mounted) refresh();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _kpiCard(String label, int value, Color color, Color accent) =>
      Surface(
        color: color,
        outlined: false,
        radius: 18,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            eyebrow(label, color: accent),
            const SizedBox(height: 6),
            heading('$value', size: 32),
          ],
        ),
      );

  Widget _dashboardTab() => FutureBuilder<Map<String, dynamic>>(
    key: const ValueKey('admin-dashboard'),
    future: _dashboard,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: supporting('Could not connect. Try again.'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final data = snapshot.data!;
      final users = data['users'] as Map<String, dynamic>;
      final catalog = data['catalog'] as Map<String, dynamic>;
      final categories = (catalog['categories'] as List)
          .cast<Map<String, dynamic>>();
      final byCity = (catalog['byCity'] as List).cast<Map<String, dynamic>>();
      final quotesTotal = (data['quotes']?['total'] as num?)?.toInt() ?? 0;
      final totalListings =
          ((catalog['venues'] as num?)?.toInt() ?? 0) +
          categories.fold<int>(
            0,
            (sum, c) => sum + ((c['count'] as num?)?.toInt() ?? 0),
          );
      return screenScroll([
        heading('Admin dashboard', size: 42),
        const SizedBox(height: 4),
        supporting('Platform analytics, vendor requests, users, and catalog.'),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _kpiCard(
                'USERS',
                (users['total'] as num?)?.toInt() ?? 0,
                pink,
                berry,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _kpiCard(
                'PENDING',
                (users['pending'] as num?)?.toInt() ?? 0,
                peach,
                ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _kpiCard('LISTINGS', totalListings, sage, forest)),
            const SizedBox(width: 10),
            Expanded(child: _kpiCard('QUOTES', quotesTotal, lilac, plum)),
          ],
        ),
        const SizedBox(height: 16),
        _BarChartCard(
          title: 'Users by role',
          subtitle: 'Distribution of registered accounts',
          entries: [
            _ChartEntry(
              'Customer',
              (users['customer'] as num?)?.toInt() ?? 0,
              berry,
            ),
            _ChartEntry(
              'Verified vendor',
              (users['vendor'] as num?)?.toInt() ?? 0,
              forest,
            ),
            _ChartEntry(
              'Pending',
              (users['pending'] as num?)?.toInt() ?? 0,
              plum,
            ),
            _ChartEntry(
              'Rejected',
              (users['rejected'] as num?)?.toInt() ?? 0,
              muted,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _BarChartCard(
          title: 'Catalog by category',
          subtitle: 'Active venues and vendor services',
          entries: [
            _ChartEntry(
              'Venues',
              (catalog['venues'] as num?)?.toInt() ?? 0,
              berry,
            ),
            for (final (i, c) in categories.indexed)
              _ChartEntry(
                c['name'] as String,
                (c['count'] as num?)?.toInt() ?? 0,
                [forest, plum, muted][i % 3],
              ),
          ],
        ),
        const SizedBox(height: 16),
        _HorizontalGraphCard(
          title: 'Listings by city',
          entries: [
            for (final entry in byCity)
              _ChartEntry(
                entry['city'] as String,
                (entry['count'] as num?)?.toInt() ?? 0,
                berry,
              ),
          ],
        ),
      ], top: 8);
    },
  );

  Widget _requestsTab() => FutureBuilder<Map<String, dynamic>>(
    key: const ValueKey('admin-requests'),
    future: _dashboard,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: supporting('Could not connect. Try again.'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final owners = snapshot.data!['owners'] as Map? ?? {};
      final vendors =
          (snapshot.data!['vendorRequests'] as List? ?? [])
              .cast<Map<String, dynamic>>()
              .toList()
            ..sort(
              (a, b) => (a['role'] == 'pending' ? 0 : 1).compareTo(
                b['role'] == 'pending' ? 0 : 1,
              ),
            );
      return screenScroll([
        heading('Vendor requests', size: 40),
        const SizedBox(height: 4),
        supporting('Accept vendor account requests or revoke access.'),
        gap,
        if (vendors.isEmpty)
          Surface(
            padding: const EdgeInsets.all(16),
            child: section('No vendor applications'),
          ),
        for (final vendor in vendors) ...[
          Surface(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                eyebrow(roleLabel(vendor['role'] as String)),
                gap,
                section(
                  vendor['application']?['business'] as String? ??
                      vendor['name'] as String,
                ),
                Text('${vendor['name']} · ${tr(vendor['city'] as String)}'),
                SelectableText(vendor['email'] as String),
                if (vendor['application']?['phone'] != null)
                  SelectableText(vendor['application']['phone'] as String),
                for (final venue in widget.plan.venues.where(
                  (v) => owners[v.id] == vendor['id'],
                ))
                  supporting(venue.name),
                gap,
                Wrap(
                  spacing: 8,
                  children: [
                    FilledButton(
                      onPressed: busy
                          ? null
                          : () => _decideVendor(vendor, owners, true),
                      child: Text(
                        tr(
                          vendor['role'] == 'vendor'
                              ? 'Assign a venue'
                              : 'Approve',
                        ),
                      ),
                    ),
                    if (vendor['role'] != 'rejected')
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => _decideVendor(vendor, owners, false),
                        child: Text(
                          tr(
                            vendor['role'] == 'vendor'
                                ? 'Revoke access'
                                : 'Reject',
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          gap,
        ],
      ], top: 8);
    },
  );

  Widget _usersTab() => FutureBuilder<Map<String, dynamic>>(
    key: const ValueKey('admin-users'),
    future: _users,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: supporting('Could not connect. Try again.'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final all = (snapshot.data!['users'] as List)
          .cast<Map<String, dynamic>>();
      final filtered = userFilter == 'all'
          ? all
          : all.where((u) => u['role'] == userFilter).toList();
      return screenScroll([
        heading('Manage users', size: 40),
        const SizedBox(height: 4),
        supporting('Manage user roles, vendor access, and accounts.'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (key, label) in [
              ('all', 'All'),
              ('customer', 'Customer'),
              ('vendor', 'Verified vendor'),
              ('pending', 'Pending'),
              ('rejected', 'Rejected'),
            ])
              pill(
                label,
                selected: userFilter == key,
                onTap: () => setState(() => userFilter = key),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          Surface(
            padding: const EdgeInsets.all(16),
            child: supporting('No users in this group.'),
          ),
        for (final user in filtered) ...[
          Surface(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                eyebrow(roleLabel(user['role'] as String)),
                const SizedBox(height: 4),
                section(user['name'] as String, size: 18),
                supporting('${user['email']} · ${tr(user['city'] as String)}'),
                gap,
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (user['role'] != 'vendor')
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () =>
                                  _setUserRole(user['id'] as String, 'vendor'),
                        child: Text(tr('Make vendor')),
                      ),
                    if (user['role'] != 'customer')
                      OutlinedButton(
                        onPressed: busy
                            ? null
                            : () => _setUserRole(
                                user['id'] as String,
                                'customer',
                              ),
                        child: Text(tr('Make customer')),
                      ),
                    if (user['role'] != 'rejected')
                      TextButton(
                        onPressed: busy
                            ? null
                            : () => _setUserRole(
                                user['id'] as String,
                                'rejected',
                              ),
                        child: Text(tr('Suspend')),
                      ),
                    TextButton(
                      onPressed: busy ? null : () => _deleteUser(user),
                      child: Text(
                        tr('Delete'),
                        style: const TextStyle(color: berry),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          gap,
        ],
      ], top: 8);
    },
  );

  Widget _manageTab() {
    final venues = widget.plan.venues;
    final services = widget.plan.services;
    return screenScroll([
      heading('Manage catalog', size: 40),
      const SizedBox(height: 4),
      supporting('Add, edit, or delete venues and services across categories.'),
      const SizedBox(height: 14),
      primary('Add listing', () => _openListingEditor()),
      const SizedBox(height: 14),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          pill(
            'All',
            selected: manageCategory == 'all',
            onTap: () => setState(() => manageCategory = 'all'),
          ),
          pill(
            'Venues',
            selected: manageCategory == 'venues',
            onTap: () => setState(() => manageCategory = 'venues'),
          ),
          for (final cat in widget.plan.categories)
            pill(
              cat['name'] as String,
              selected: manageCategory == cat['id'],
              onTap: () => setState(() => manageCategory = cat['id'] as String),
            ),
        ],
      ),
      const SizedBox(height: 16),
      if (manageCategory == 'all' || manageCategory == 'venues')
        for (final v in venues) ...[
          Surface(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                eyebrow(tr('Venues').toUpperCase()),
                const SizedBox(height: 4),
                section(v.name, size: 18),
                supporting(
                  '${tr(v.city)} · ${money(v.price)} · ${tr('Up to {0} guests', [v.capacity])}',
                ),
                gap,
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: busy
                          ? null
                          : () => _openListingEditor(
                              id: v.id,
                              initialCategory: 'venues',
                              initial: {
                                'name': v.name,
                                'city': v.city,
                                'price': v.price,
                                'capacity': v.capacity,
                                'type': v.type,
                                'description': v.description,
                                'photo': v.photo,
                              },
                            ),
                      child: Text(tr('Edit')),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => _deleteListing(v.id, v.name),
                      child: Text(
                        tr('Delete'),
                        style: const TextStyle(color: berry),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          gap,
        ],
      for (final s in services)
        if (manageCategory == 'all' || manageCategory == s.categoryId) ...[
          Surface(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                eyebrow(tr(s.categoryName).toUpperCase()),
                const SizedBox(height: 4),
                section(s.name, size: 18),
                supporting(
                  '${tr(s.city ?? widget.plan.city)}${s.price != null ? ' · ${money(s.price!)}' : ''}',
                ),
                gap,
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: busy
                          ? null
                          : () => _openListingEditor(
                              id: s.id,
                              initialCategory: s.categoryId,
                              initial: {
                                'name': s.name,
                                'city': s.city ?? widget.plan.city,
                                'price': s.price ?? 0,
                                'specialty': s.specialty ?? '',
                                'description': s.description,
                                'photo': s.photo ?? 'florals',
                              },
                            ),
                      child: Text(tr('Edit')),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => _deleteListing(s.id, s.name),
                      child: Text(
                        tr('Delete'),
                        style: const TextStyle(color: berry),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          gap,
        ],
    ], top: 8);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    const tabs = [
      ('Dashboard', Icons.bar_chart_rounded),
      ('Requests', Icons.verified_user_outlined),
      ('Users', Icons.people_outline_rounded),
      ('Manage', Icons.storefront_outlined),
    ];
    return Scaffold(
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 12, 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              eyebrow('SUPER ADMIN'),
                              heading('Monasebty', size: 28),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: tr('Refresh'),
                          onPressed: refresh,
                          icon: const Icon(Icons.refresh),
                        ),
                        IconButton(
                          tooltip: tr('Language'),
                          onPressed: widget.onLanguage,
                          icon: artIcon('GlobeInk', size: 20),
                        ),
                        TextButton(
                          onPressed: widget.onSignOut,
                          child: Text(tr('Sign out')),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: switch (tabIndex) {
                      0 => _dashboardTab(),
                      1 => _requestsTab(),
                      2 => _usersTab(),
                      _ => _manageTab(),
                    },
                  ),
                  Material(
                    color: white,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: border)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 7,
                        ),
                        child: Row(
                          children: List.generate(tabs.length, (i) {
                            final active = i == tabIndex;
                            final (label, icon) = tabs[i];
                            return Expanded(
                              child: InkWell(
                                onTap: () => setState(() => tabIndex = i),
                                borderRadius: BorderRadius.circular(16),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 2,
                                  ),
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 58,
                                        height: 29,
                                        decoration: BoxDecoration(
                                          color: active
                                              ? pink
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                        ),
                                        child: Icon(
                                          icon,
                                          size: 20,
                                          color: active ? berry : muted,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        tr(label),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: active
                                              ? FontWeight.w700
                                              : FontWeight.w400,
                                          color: active ? berry : muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
                  ColoredBox(
                    color: white,
                    child: SizedBox(
                      width: double.infinity,
                      height: bottomInset < 8 ? 8 : bottomInset,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
