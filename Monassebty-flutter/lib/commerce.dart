part of 'main.dart';

String roleLabel(String role) => tr(switch (role) {
  'super_admin' => 'Super admin',
  'vendor' => 'Verified vendor',
  'pending' => 'Pending verification',
  'rejected' => 'Vendor access denied',
  _ => 'Customer',
});

class _ReviewPage extends StatefulWidget {
  const _ReviewPage({required this.plan, required this.back});
  final Plan plan;
  final VoidCallback back;
  @override
  State<_ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<_ReviewPage> {
  late Future<Map<String, dynamic>> data = widget.plan.api!.vendorsForReview();
  void refresh() => setState(() => data = widget.plan.api!.vendorsForReview());
  bool busy = false;

  Future<void> decide(
    Map<String, dynamic> vendor,
    Map owners,
    bool approve,
  ) async {
    final id = vendor['id'] as String;
    final business = vendor['application']['business'] as String;
    final choices = widget.plan.venues.where((v) => !owners.containsKey(v.id));
    final venue = approve
        ? await showDialog<Venue>(
            context: context,
            builder: (context) => SimpleDialog(
              title: Text(tr('Assign a venue')),
              children: [
                if (choices.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: supporting('No unassigned venues'),
                  ),
                for (final v in choices)
                  ListTile(
                    title: Text(v.name),
                    subtitle: Text(tr(v.city)),
                    onTap: () => Navigator.pop(context, v),
                  ),
              ],
            ),
          )
        : null;
    if (!mounted || (approve && venue == null)) return;
    final action = approve
        ? 'Approve'
        : vendor['role'] == 'vendor'
        ? 'Revoke access'
        : 'Reject';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr(action)),
        content: Text(
          approve
              ? tr('I verified {0} and authorize access to {1}.', [
                  business,
                  venue!.name,
                ])
              : tr('Deny {0} access to all vendor tools?', [business]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(action)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.plan.api!.reviewVendor(id, venue: venue?.id);
      if (mounted) refresh();
      await widget.plan.refreshCatalog();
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

  @override
  Widget build(BuildContext context) => Column(
    children: [
      screenHeader(
        'Vendor verification',
        widget.back,
        action: IconButton(
          onPressed: refresh,
          tooltip: tr('Refresh'),
          icon: const Icon(Icons.refresh),
        ),
      ),
      Expanded(
        child: FutureBuilder<Map<String, dynamic>>(
          future: data,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: supporting('Could not connect. Try again.'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final owners = snapshot.data!['owners'] as Map;
            final vendors =
                (snapshot.data!['vendors'] as List)
                    .cast<Map<String, dynamic>>()
                    .toList()
                  ..sort(
                    (a, b) => (a['role'] == 'pending' ? 0 : 1).compareTo(
                      b['role'] == 'pending' ? 0 : 1,
                    ),
                  );
            return screenScroll([
              supporting(
                'Contact each business and verify venue ownership before approval.',
              ),
              gap,
              if (vendors.isEmpty) section('No vendor applications'),
              for (final vendor in vendors) ...[
                Surface(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      eyebrow(roleLabel(vendor['role'])),
                      gap,
                      section(vendor['application']['business']),
                      Text('${vendor['name']} · ${tr(vendor['city'])}'),
                      SelectableText(vendor['email']),
                      SelectableText(vendor['application']['phone']),
                      for (final venue in widget.plan.venues.where(
                        (v) => owners[v.id] == vendor['id'],
                      ))
                        supporting(venue.name),
                      gap,
                      Wrap(
                        spacing: 6,
                        children: [
                          FilledButton(
                            onPressed: busy
                                ? null
                                : () => decide(vendor, owners, true),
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
                                  : () => decide(vendor, owners, false),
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
            ]);
          },
        ),
      ),
    ],
  );
}
