part of 'main.dart';

const _languages = {'en': 'English', 'fr': 'Français', 'ar': 'العربية'};

String? _emailError(String? text) {
  final value = text?.trim() ?? '';
  final format = RegExp(
    r"^(?!\.)(?!.*\.\.)([A-Za-z0-9_'+\-\.]*)[A-Za-z0-9_+\-]@([A-Za-z0-9][A-Za-z0-9\-]*\.)+[A-Za-z]{2,}$",
  );
  return value.length <= 320 && format.hasMatch(value)
      ? null
      : tr('Enter a valid email address.');
}

extension _Account on _ShellState {
  String get syncLabel {
    if (plan.expired) return 'Session expired. Sign in again.';
    if (plan.conflict) return 'Planner changed on another device';
    if (plan.cacheError) return 'Local save failed';
    if (plan.invalidPlan) return 'Check your wedding date and values';
    if (plan.pending) return 'Waiting to sync';
    return plan.signedIn ? 'Changes synced' : 'Stored on this device';
  }

  Future<void> chooseLanguage() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(tr('Language')),
        children: [
          for (final entry in _languages.entries)
            ListTile(
              title: Text(entry.value),
              selected: entry.key == plan.language,
              onTap: () => Navigator.pop(context, entry.key),
            ),
        ],
      ),
    );
    if (mounted && choice != null) plan.updateProfile(locale: choice);
  }

  Future<void> authenticate({
    bool register = false,
    bool portal = false,
  }) async {
    final result = await showDialog<Plan>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          _AuthDialog(plan: plan, register: register, portal: portal),
    );
    if (mounted && result != null) widget.replace(result);
  }

  Future<void> signOut() async {
    await plan.settled;
    try {
      await plan.api!.logout();
    } on ApiError catch (error) {
      if (error.code != 401 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Offline. Session closed on this device only.')),
          ),
        );
      }
    }
    final guest = await Plan.load();
    if (mounted) widget.replace(guest);
  }

  Future<void> resolveConflict() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Reload planner?')),
        content: Text(
          tr('Replace unsynced planning changes with the server copy?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Reload')),
          ),
        ],
      ),
    );
    if (discard != true || !mounted) return;
    try {
      await plan.settled;
      final next = await plan.reload();
      if (mounted) widget.replace(next);
    } catch (_) {
      if (mounted) await profileInfo('Sync', 'Could not connect. Try again.');
    }
  }

  Widget vendorStatus() => screenScroll([
    eyebrow(roleLabel(plan.role)),
    gap,
    heading('Vendor portal', size: 42),
    gap,
    Surface(
      color: plan.role == 'pending' ? peach : pink,
      outlined: false,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          section(plan.name, size: 22),
          gap,
          supporting(
            plan.role == 'pending'
                ? 'Your application is awaiting admin verification.'
                : 'Vendor access was declined or revoked.',
          ),
          gap,
          primary('Check status', () async {
            await sync();
            if (mounted && !plan.catalogOnline) {
              await profileInfo('Sync', 'Could not connect. Try again.');
            }
          }),
        ],
      ),
    ),
    gap,
    TextButton(
      onPressed: () => open(_Page.profile),
      child: Text(tr('Profile')),
    ),
    TextButton(onPressed: signOut, child: Text(tr('Sign out'))),
  ], top: 24);

  Widget profile() => screenScroll([
    heading('Profile', size: 50),
    gap,
    Surface(
      color: pink,
      radius: 22,
      outlined: false,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: white,
            radius: 26,
            child: artIcon('UserBerry'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                section(plan.signedIn ? plan.name : 'Guest', size: 20),
                if (plan.signedIn) eyebrow(roleLabel(plan.role)),
                supporting(
                  plan.signedIn
                      ? plan.email
                      : 'Sign in for cloud sync and vendor delivery.',
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    gap,
    if (!plan.signedIn || plan.expired) ...[
      Surface(
        radius: 22,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            eyebrow('ACCOUNT'),
            const SizedBox(height: 6),
            supporting('Guest plans and account plans are separate.'),
            const SizedBox(height: 14),
            primary('Sign in', authenticate),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => authenticate(register: true),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 50),
                  side: const BorderSide(color: border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  foregroundColor: ink,
                  textStyle: const TextStyle(
                    fontFamily: 'DM Sans',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(tr('Create account')),
              ),
            ),
          ],
        ),
      ),
    ] else ...[
      menuRow('Edit name', plan.name, 'UserBerry', pink, () async {
        final value = await askForText(
          context,
          'Edit name',
          initial: plan.name,
          label: 'Name',
          validate: (text) => text.isEmpty || text.length > 80
              ? tr('Enter a name of 1 to 80 characters.')
              : null,
        );
        if (mounted && value != null) plan.updateProfile(displayName: value);
      }),
      gap,
      if (plan.role == 'super_admin')
        menuRow(
          'Vendor verification',
          'Review applications and access',
          'UserBerry',
          sage,
          () => open(_Page.admin),
        ),
      if (plan.role == 'pending')
        Surface(
          color: peach,
          outlined: false,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              supporting('Your application is awaiting admin verification.'),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: sync,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(tr('Check status')),
              ),
            ],
          ),
        ),
      if (plan.role == 'rejected')
        Surface(
          color: pink,
          outlined: false,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              supporting('Vendor access was declined or revoked.'),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: sync,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(tr('Check status')),
              ),
            ],
          ),
        ),
      if (plan.role == 'vendor') ...[
        menuRow(
          'My listings',
          'Add, edit or delete what you sell',
          'StarBerry',
          pink,
          () => open(_Page.vendorListings),
        ),
        gap,
        menuRow(
          'Vendor inbox',
          'Manage dates and requests',
          'MailInk',
          sage,
          () => open(_Page.vendor),
        ),
      ],
    ],
    gap,
    section('Preferences', size: 22),
    gap,
    menuRow(
      'Language',
      _languages[plan.language]!,
      'GlobeInk',
      lilac,
      chooseLanguage,
    ),
    gap,
    menuRow(
      'Location',
      '${tr(plan.city)}, ${tr(plan.country)}',
      'PinInk',
      peach,
      () => _showLocation(context, plan),
    ),
    gap,
    menuRow(
      'Sync',
      syncLabel,
      'CalendarMuted',
      sage,
      plan.conflict
          ? resolveConflict
          : () async {
              await plan.retry();
              await sync();
              if (mounted) {
                await profileInfo(
                  'Sync',
                  plan.catalogOnline
                      ? syncLabel
                      : 'Could not connect. Try again.',
                );
              }
            },
    ),
    gap,
    menuRow(
      'Help',
      'Frequently asked questions',
      'HelpInk',
      sage,
      () => profileInfo(
        'Help',
        'Choose a city and date to find available venues. Sign in to send requests. A quote does not reserve a date.',
      ),
    ),
    if (plan.signedIn) ...[
      gap,
      TextButton(onPressed: signOut, child: Text(tr('Sign out'))),
    ],
    if (!plan.signedIn || plan.role == 'customer') ...[
      const Divider(color: border, height: 24),
      Center(
        child: TextButton(
          onPressed: () => open(_Page.portal),
          child: Text(
            tr('Vendor & admin portal'),
            style: const TextStyle(color: muted),
          ),
        ),
      ),
    ],
  ], top: 20);
}

class _AuthDialog extends StatefulWidget {
  const _AuthDialog({
    required this.plan,
    required this.register,
    this.portal = false,
  });
  final bool register;
  final bool portal;
  final Plan plan;
  @override
  State<_AuthDialog> createState() => _AuthDialogState();
}

class _AuthDialogState extends State<_AuthDialog> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final name = TextEditingController();
  final password = TextEditingController();
  final business = TextEditingController();
  final phone = TextEditingController();
  bool obscurePassword = true;
  late bool register = widget.register;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    email.dispose();
    name.dispose();
    password.dispose();
    phone.dispose();
    business.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final account = await widget.plan.signIn({
        'email': email.text.trim(),
        'password': password.text,
        if (register) 'name': name.text.trim(),
        if (register && widget.portal) ...{
          'accountType': 'vendor',
          'business': business.text.trim(),
          'phone': phone.text.trim(),
        },
      }, register);
      if (mounted) Navigator.pop(context, account);
      return;
    } on ApiError catch (e) {
      error = switch (e.code) {
        409 => 'Email already registered.',
        401 => 'Incorrect email or password.',
        429 => 'Please wait and try again.',
        400 => 'Check your details.',
        _ => 'Could not connect. Try again.',
      };
    } catch (_) {
      error = 'Could not connect. Try again.';
    }
    if (mounted) setState(() => busy = false);
  }

  Widget _modeTab(String label, bool active, VoidCallback onTap) => Expanded(
    child: Surface(
      color: active ? pink : Colors.transparent,
      outlined: false,
      radius: 50,
      onTap: busy ? null : onTap,
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
      child: Text(
        tr(label),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: active ? berry : muted,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Dialog(
      backgroundColor: paper,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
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
                        widget.portal ? 'VENDOR PORTAL' : 'ACCOUNT',
                      ),
                    ),
                    roundButton('Close', 'CloseInk', () {
                      if (!busy) Navigator.pop(context);
                    }, size: 40),
                  ],
                ),
                const SizedBox(height: 6),
                heading(
                  widget.portal
                      ? (register ? 'Apply as a vendor' : 'Vendor sign in')
                      : (register ? 'Create account' : 'Sign in'),
                  size: 34,
                ),
                const SizedBox(height: 6),
                supporting(
                  widget.portal
                      ? (register
                            ? 'Apply to manage your venue calendar and quote inbox.'
                            : 'Sign in to manage your venue dates and requests.')
                      : (register
                            ? 'Save your wedding plan and send requests to venues.'
                            : 'Sign in to sync your plan and messages.'),
                ),
                const SizedBox(height: 16),
                Surface(
                  radius: 50,
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      _modeTab('Sign in', !register, () {
                        if (!register) return;
                        setState(() {
                          register = false;
                          error = null;
                        });
                      }),
                      _modeTab(
                        widget.portal ? 'Apply as a vendor' : 'Create account',
                        register,
                        () {
                          if (register) return;
                          setState(() {
                            register = true;
                            error = null;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (register) ...[
                  if (widget.portal) ...[
                    Surface(
                      color: pink,
                      outlined: false,
                      radius: 14,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: supporting(
                        'An admin must verify your business first.',
                        size: 13,
                      ),
                    ),
                    gap,
                    TextFormField(
                      controller: business,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.organizationName],
                      decoration: InputDecoration(
                        labelText: tr('Business name'),
                      ),
                      validator: (s) =>
                          s!.trim().length < 2 || s.trim().length > 100
                          ? tr('Check your details.')
                          : null,
                    ),
                    gap,
                    TextFormField(
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      decoration: InputDecoration(
                        labelText: tr('Business phone'),
                      ),
                      validator: (s) =>
                          RegExp(r'^\+?[0-9](?:[ -]?[0-9]){7,14}$')
                              .hasMatch(s!.trim())
                          ? null
                          : tr('Check your details.'),
                    ),
                    gap,
                  ],
                  TextFormField(
                    controller: name,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    decoration: InputDecoration(labelText: tr('Name')),
                    validator: (v) => v!.trim().isEmpty || v.trim().length > 80
                        ? tr('Enter a name of 1 to 80 characters.')
                        : null,
                  ),
                  gap,
                ],
                TextFormField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(labelText: tr('Your email')),
                  validator: _emailError,
                ),
                gap,
                TextFormField(
                  controller: password,
                  obscureText: obscurePassword,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  autofillHints: [
                    register
                        ? AutofillHints.newPassword
                        : AutofillHints.password,
                  ],
                  decoration: InputDecoration(
                    labelText: tr('Password'),
                    errorMaxLines: 3,
                    suffixIcon: IconButton(
                      tooltip: tr(
                        obscurePassword ? 'Show password' : 'Hide password',
                      ),
                      onPressed: () =>
                          setState(() => obscurePassword = !obscurePassword),
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: muted,
                      ),
                    ),
                  ),
                  onFieldSubmitted: (_) => submit(),
                  validator: (v) => v!.length < 10 || v.length > 128
                      ? tr('Use 10 to 128 characters.')
                      : null,
                ),
                if (error != null) ...[
                  gap,
                  Surface(
                    color: pink,
                    outlined: false,
                    radius: 14,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: berry,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            tr(error!),
                            style: const TextStyle(
                              color: berry,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                primary(
                  busy
                      ? 'Please wait…'
                      : register
                      ? (widget.portal ? 'Apply as a vendor' : 'Create account')
                      : 'Sign in',
                  busy ? null : submit,
                ),
                const SizedBox(height: 4),
                Center(
                  child: TextButton(
                    onPressed: busy ? null : () => Navigator.pop(context),
                    child: Text(tr('Cancel')),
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

class _VendorPage extends StatefulWidget {
  const _VendorPage({
    required this.plan,
    required this.back,
    this.onProfile,
    this.syncVersion = 0,
    this.initialTab = 0,
  });
  final Plan plan;
  final VoidCallback back;
  final VoidCallback? onProfile;
  final int syncVersion;
  final int initialTab;
  @override
  State<_VendorPage> createState() => _VendorPageState();
}

class _VendorPageState extends State<_VendorPage> {
  late int activeTab = widget.initialTab;
  String categoryFilter = 'all';
  late Future<Map<String, dynamic>> data = widget.plan.api!.vendor();
  bool busy = false;
  Future<void> refresh() async {
    final next = widget.plan.api!.vendor();
    setState(() {
      data = next;
    });
    try {
      await next;
    } catch (_) {
      // The FutureBuilder displays the error and provides a refresh action.
    }
  }

  @override
  void didUpdateWidget(_VendorPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab) {
      activeTab = widget.initialTab;
    }
    if (widget.syncVersion != oldWidget.syncVersion && !busy) refresh();
  }

  Future<void> _openEditor({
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
            await widget.plan.api!.createVendorListing(payload);
          } else {
            await widget.plan.api!.updateVendorListing(id, payload);
          }
        },
      ),
    );
    if (saved == true && mounted) {
      refresh();
      await widget.plan.refreshCatalog();
    }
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
      await widget.plan.api!.deleteVendorListing(id);
      if (mounted) refresh();
      await widget.plan.refreshCatalog();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('Could not save listing.'))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> change(Venue venue, [String? remove]) async {
    if (busy) return;
    final date = remove == null
        ? await selectDate(context, null)
        : DateTime.parse(remove);
    if (date == null || !mounted) return;
    setState(() => busy = true);
    try {
      await widget.plan.api!.setAvailable(venue.id, date, remove == null);
      if (mounted) refresh();
      await widget.plan.refreshCatalog();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('Could not update availability.'))),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _tabPill(String label, int index) {
    final active = activeTab == index;
    return Expanded(
      child: Surface(
        color: active ? pink : Colors.transparent,
        outlined: false,
        radius: 50,
        onTap: () => setState(() => activeTab = index),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        child: Text(
          tr(label),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: active ? berry : muted,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      screenHeader(
        'Vendor dashboard',
        widget.onProfile ?? widget.back,
        backIcon: widget.onProfile == null ? 'BackInk' : 'UserBerry',
        backLabel: widget.onProfile == null ? null : 'Profile',
        action: IconButton(
          tooltip: tr('Refresh'),
          onPressed: refresh,
          icon: const Icon(Icons.refresh),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(24, 2, 24, 10),
        child: Surface(
          radius: 50,
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              _tabPill('Overview', 2),
              _tabPill('My listings', 1),
              _tabPill('Dates & inbox', 0),
            ],
          ),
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
            final venues = (snapshot.data!['venues'] as List)
                .cast<Map<String, dynamic>>()
                .map(Venue.fromJson)
                .toList();
            final services = (snapshot.data!['services'] as List? ?? [])
                .cast<Map<String, dynamic>>();
            final requests = (snapshot.data!['requests'] as List)
                .cast<Map<String, dynamic>>()
                .map(QuoteRequest.fromJson)
                .toList();
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: activeTab == 2
                  ? RefreshIndicator(
                      key: const ValueKey('vendor-overview'),
                      onRefresh: refresh,
                      child: screenScroll([
                        Surface(
                          color: plum,
                          outlined: false,
                          radius: 22,
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              eyebrow('VENDOR PORTAL', color: peach),
                              const SizedBox(height: 6),
                              heading(widget.plan.name, size: 38, color: white),
                              const SizedBox(height: 6),
                              Text(
                                tr('Today · {0}', [dateLabel(today)]),
                                style: const TextStyle(color: white),
                              ),
                            ],
                          ),
                        ),
                        gap,
                        menuRow(
                          'Manage listings',
                          tr('{0} active listings', [
                            venues.length + services.length,
                          ]),
                          'StarBerry',
                          pink,
                          () => setState(() => activeTab = 1),
                        ),
                        gap,
                        menuRow(
                          'Vendor inbox',
                          tr('{0} venue requests', [requests.length]),
                          'MailInk',
                          sage,
                          () => setState(() => activeTab = 0),
                        ),
                        gap,
                        primary('Add listing', () => _openEditor()),
                      ], top: 4),
                    )
                  : activeTab == 1
                  ? RefreshIndicator(
                      key: const ValueKey('vendor-listings'),
                      onRefresh: refresh,
                      child: screenScroll([
                        Surface(
                          color: plum,
                          outlined: false,
                          radius: 20,
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    eyebrow('MY LISTINGS', color: peach),
                                    const SizedBox(height: 4),
                                    Text(
                                      tr('{0} active listings', [
                                        venues.length + services.length,
                                      ]),
                                      style: const TextStyle(
                                        color: white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      tr(
                                        'Choose a category and add, edit, or delete what you offer.',
                                      ),
                                      style: const TextStyle(
                                        color: peach,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        gap,
                        primary('Add listing', () => _openEditor()),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            pill(
                              'All',
                              selected: categoryFilter == 'all',
                              onTap: () =>
                                  setState(() => categoryFilter = 'all'),
                            ),
                            pill(
                              'Venues',
                              selected: categoryFilter == 'venues',
                              onTap: () =>
                                  setState(() => categoryFilter = 'venues'),
                            ),
                            for (final cat in widget.plan.categories)
                              pill(
                                cat['name'] as String,
                                selected: categoryFilter == cat['id'],
                                onTap: () => setState(
                                  () => categoryFilter = cat['id'] as String,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (venues.isEmpty && services.isEmpty)
                          Surface(
                            padding: const EdgeInsets.all(16),
                            child: supporting(
                              'No listings yet. Tap Add listing to publish your venue or service.',
                            ),
                          ),
                        if (categoryFilter == 'all' ||
                            categoryFilter == 'venues')
                          for (final v in venues) ...[
                            Surface(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      photo(
                                        v.photo,
                                        width: 64,
                                        height: 64,
                                        radius: 14,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            eyebrow(tr('Venues').toUpperCase()),
                                            const SizedBox(height: 2),
                                            section(v.name, size: 18),
                                            supporting(
                                              '${tr(v.city)} · ${money(v.price)} · ${tr('Up to {0} guests', [v.capacity])}',
                                              size: 13,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  gap,
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      OutlinedButton(
                                        onPressed: busy
                                            ? null
                                            : () => _openEditor(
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
                                            : () => change(v),
                                        child: Text(tr('Publish date')),
                                      ),
                                      TextButton(
                                        onPressed: busy
                                            ? null
                                            : () =>
                                                  _deleteListing(v.id, v.name),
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
                        for (final entry in services)
                          if (categoryFilter == 'all' ||
                              categoryFilter == entry['category']) ...[
                            () {
                              final listing =
                                  entry['listing'] as Map<String, dynamic>;
                              final catId = entry['category'] as String;
                              final catName = entry['categoryName'] as String;
                              final id = listing['id'] as String;
                              final priceVal = (listing['price'] as num?)
                                  ?.toInt();
                              final thumb =
                                  (listing['photo'] as String?) ?? 'florals';
                              return Surface(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        photo(
                                          thumb,
                                          width: 64,
                                          height: 64,
                                          radius: 14,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              eyebrow(
                                                tr(catName).toUpperCase(),
                                              ),
                                              const SizedBox(height: 2),
                                              section(
                                                listing['name'] as String,
                                                size: 18,
                                              ),
                                              supporting(
                                                '${tr((listing['city'] as String?) ?? widget.plan.city)}${priceVal != null ? ' · ${money(priceVal)}' : ''}',
                                                size: 13,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    gap,
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        OutlinedButton(
                                          onPressed: busy
                                              ? null
                                              : () => _openEditor(
                                                  id: id,
                                                  initialCategory: catId,
                                                  initial: {
                                                    'name': listing['name'],
                                                    'city':
                                                        listing['city'] ??
                                                        widget.plan.city,
                                                    'price': priceVal ?? 0,
                                                    'specialty':
                                                        listing['specialty'] ??
                                                        '',
                                                    'description':
                                                        listing['description'],
                                                    'photo': thumb,
                                                  },
                                                ),
                                          child: Text(tr('Edit')),
                                        ),
                                        TextButton(
                                          onPressed: busy
                                              ? null
                                              : () => _deleteListing(
                                                  id,
                                                  listing['name'] as String,
                                                ),
                                          child: Text(
                                            tr('Delete'),
                                            style: const TextStyle(
                                              color: berry,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }(),
                            gap,
                          ],
                      ], top: 4),
                    )
                  : RefreshIndicator(
                      key: const ValueKey('vendor-inbox'),
                      onRefresh: refresh,
                      child: screenScroll([
                        if (venues.isEmpty) ...[
                          section('No assigned venues'),
                          supporting(
                            'Add a venue under My listings to publish dates and receive quote requests.',
                          ),
                          gap,
                          primary(
                            'My listings',
                            () => setState(() => activeTab = 1),
                          ),
                        ] else ...[
                          Row(
                            children: [
                              Expanded(
                                child: Surface(
                                  color: sage,
                                  outlined: false,
                                  radius: 18,
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      eyebrow('VENUES', color: forest),
                                      const SizedBox(height: 4),
                                      heading('${venues.length}', size: 28),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Surface(
                                  color: pink,
                                  outlined: false,
                                  radius: 18,
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      eyebrow('REQUESTS', color: berry),
                                      const SizedBox(height: 4),
                                      heading('${requests.length}', size: 28),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          section('Available dates'),
                          gap,
                          supporting(
                            'Publish available dates. Remove a date when it is booked.',
                          ),
                          gap,
                          for (final venue in venues) ...[
                            Surface(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  section(venue.name, size: 19),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      for (final day in venue.availableDates)
                                        InputChip(
                                          label: Text(
                                            dateLabel(DateTime.parse(day)),
                                          ),
                                          onDeleted: busy
                                              ? null
                                              : () => change(venue, day),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  OutlinedButton.icon(
                                    onPressed: busy
                                        ? null
                                        : () => change(venue),
                                    icon: const Icon(Icons.add, size: 18),
                                    label: Text(tr('Publish date')),
                                  ),
                                ],
                              ),
                            ),
                            gap,
                          ],
                          section('Venue requests'),
                          gap,
                          if (requests.isEmpty)
                            Surface(
                              padding: const EdgeInsets.all(16),
                              child: supporting('No requests yet'),
                            ),
                          for (final q in requests) ...[
                            Surface(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  section(
                                    widget.plan.venueById(q.venueId)?.name ??
                                        q.venueId,
                                    size: 18,
                                  ),
                                  supporting(
                                    '${dateLabel(q.date)} · ${tr("{0} guests", [q.guests])}',
                                  ),
                                  gap,
                                  Row(
                                    children: [
                                      Expanded(child: SelectableText(q.email)),
                                      TextButton.icon(
                                        onPressed: () {
                                          Clipboard.setData(
                                            ClipboardData(text: q.email),
                                          );
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    tr('Email copied.'),
                                                  ),
                                                ),
                                              );
                                        },
                                        icon: const Icon(Icons.copy, size: 16),
                                        label: Text(tr('Copy')),
                                      ),
                                    ],
                                  ),
                                  if (q.message.isNotEmpty)
                                    SelectableText(q.message),
                                ],
                              ),
                            ),
                            gap,
                          ],
                        ],
                      ], top: 4),
                    ),
            );
          },
        ),
      ),
    ],
  );
}

class _VendorPortalPage extends StatelessWidget {
  const _VendorPortalPage({
    required this.plan,
    required this.back,
    required this.openPage,
    required this.onAuth,
    required this.onSignOut,
  });
  final Plan plan;
  final VoidCallback back;
  final void Function(_Page page) openPage;
  final Future<void> Function({bool register}) onAuth;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      screenHeader('Vendor & admin portal', back),
      Expanded(
        child: screenScroll([
          heading('Vendor portal', size: 42),
          const SizedBox(height: 6),
          supporting(
            'Separate workspace for venue partners and administrators.',
          ),
          const SizedBox(height: 20),
          if (!plan.signedIn || plan.expired) ...[
            Surface(
              radius: 22,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  eyebrow('VENDOR PORTAL'),
                  const SizedBox(height: 6),
                  supporting(
                    'Sign in to manage your venue dates and requests.',
                  ),
                  const SizedBox(height: 14),
                  primary('Vendor sign in', () => onAuth(register: false)),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => onAuth(register: true),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 50),
                        side: const BorderSide(color: border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        foregroundColor: ink,
                        textStyle: const TextStyle(
                          fontFamily: 'DM Sans',
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: Text(tr('Apply as a vendor')),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (plan.role == 'customer') ...[
            Surface(
              color: pink,
              outlined: false,
              radius: 20,
              padding: const EdgeInsets.all(16),
              child: supporting(
                'You are currently signed in with a wedding planning account. Sign out to use a vendor or admin account.',
              ),
            ),
            gap,
            primary('Sign out', onSignOut),
          ] else if (plan.role == 'pending') ...[
            Surface(
              color: peach,
              outlined: false,
              radius: 20,
              padding: const EdgeInsets.all(16),
              child: supporting(
                'Your application is awaiting admin verification.',
              ),
            ),
          ] else if (plan.role == 'rejected') ...[
            Surface(
              color: pink,
              outlined: false,
              radius: 20,
              padding: const EdgeInsets.all(16),
              child: supporting('Vendor access was declined or revoked.'),
            ),
          ] else if (plan.role == 'vendor') ...[
            menuRow(
              'Vendor inbox',
              'Manage dates and requests',
              'MailInk',
              sage,
              () => openPage(_Page.vendor),
            ),
          ] else if (plan.role == 'super_admin') ...[
            menuRow(
              'Vendor verification',
              'Review applications and access',
              'UserBerry',
              sage,
              () => openPage(_Page.admin),
            ),
          ],
        ], top: 8),
      ),
    ],
  );
}
