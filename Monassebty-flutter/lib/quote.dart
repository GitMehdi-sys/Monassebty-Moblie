part of 'main.dart';

class _QuoteForm extends StatefulWidget {
  const _QuoteForm({
    required this.venue,
    required this.plan,
    required this.back,
    required this.initialDate,
    required this.onSubmit,
  });

  final Venue venue;
  final Plan plan;
  final DateTime initialDate;
  final VoidCallback back;
  final ValueChanged<QuoteRequest> onSubmit;

  @override
  State<_QuoteForm> createState() => _QuoteFormState();
}

class _QuoteFormState extends State<_QuoteForm> {
  final form = GlobalKey<FormState>();
  late DateTime date = widget.initialDate;
  late final guests = TextEditingController(text: '${widget.plan.guestCount}');
  late final email = TextEditingController(text: widget.plan.email);
  bool get sending => widget.plan.signedIn && widget.venue.connected;
  final message = TextEditingController();
  bool saving = false;

  @override
  void dispose() {
    guests.dispose();
    email.dispose();
    message.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    final request = QuoteRequest(
      venueId: widget.venue.id,
      date: date,
      guests: int.parse(guests.text.trim()),
      email: email.text.trim(),
      message: message.text.trim(),
    );
    final saved = await widget.plan.addRequest(request, send: sending);
    if (!mounted) return;
    if (saved) {
      widget.onSubmit(request);
    } else {
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              request.status == 'rejected'
                  ? 'Request rejected. Check the date and details.'
                  : 'Could not save the request on this device. Try again.',
            ),
          ),
        ),
      );
    }
  }

  Widget field(
    String label,
    TextEditingController controller, {
    required String hint,
    String? icon,
    TextInputType? keyboard,
    int lines = 1,
    String? Function(String?)? validator,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        tr(label),
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
      const SizedBox(height: 6),
      Semantics(
        label: tr(label),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboard,
          maxLines: lines,
          validator: validator,
          textInputAction: lines == 1
              ? TextInputAction.next
              : TextInputAction.newline,
          decoration: InputDecoration(
            hintText: tr(hint),
            errorMaxLines: 3,
            suffixIcon: icon == null
                ? null
                : Padding(
                    padding: const EdgeInsets.all(15),
                    child: artIcon(icon, size: 20),
                  ),
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final venue = widget.venue;
    return Column(
      children: [
        screenHeader('Quote request', widget.back),
        Expanded(
          child: Form(
            key: form,
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                heading('Request a quote', size: 47),
                const SizedBox(height: 8),
                supporting(
                  sending
                      ? 'Choose a published date to send a request to the vendor inbox.'
                      : 'Prepare a quote request. Drafts stay on this device.',
                  size: 16,
                ),
                const SizedBox(height: 19),
                Surface(
                  color: pink,
                  outlined: false,
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      photo(venue.photo, width: 62, height: 49, radius: 10),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            section(venue.name, size: 17),
                            const SizedBox(height: 3),
                            Text(
                              tr('From {0}', [money(venue.price)]),
                              style: const TextStyle(color: berry),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Text(
                  tr('Wedding date'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                FormField<DateTime>(
                  initialValue: date,
                  validator: (_) => date.isBefore(today)
                      ? tr('Choose a date today or later.')
                      : sending && !venue.availableDates.contains(dayKey(date))
                      ? tr('Choose an available date.')
                      : null,
                  builder: (field) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Surface(
                        onTap: () async {
                          final value = await selectDate(
                            context,
                            date,
                            available: sending ? venue.availableDates : null,
                          );
                          if (value == null || !mounted) return;
                          setState(() => date = value);
                          if (field.mounted) field.didChange(value);
                        },
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 15,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: supporting(dateLabel(date), size: 15),
                            ),
                            artIcon('CalendarBerry', size: 20),
                            const SizedBox(width: 3),
                          ],
                        ),
                      ),
                      if (sending) ...[
                        if (venue.availableDates.isEmpty)
                          supporting('No dates published yet.'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final day in venue.availableDates.take(6))
                              ChoiceChip(
                                label: Text(dateLabel(DateTime.parse(day))),
                                selected: dayKey(date) == day,
                                onSelected: (_) {
                                  setState(() => date = DateTime.parse(day));
                                  field.didChange(date);
                                },
                              ),
                          ],
                        ),
                      ],
                      if (field.hasError)
                        Padding(
                          padding: const EdgeInsets.only(left: 12, top: 4),
                          child: Text(
                            field.errorText!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                gap,
                field(
                  'Estimated guests',
                  guests,
                  hint: '150',
                  icon: 'PeopleBerry',
                  keyboard: TextInputType.number,
                  validator: (value) {
                    final count = int.tryParse(value?.trim() ?? '', radix: 10);
                    return count == null ||
                            count < 1 ||
                            count > venue.capacity ||
                            count > 100000
                        ? tr('Enter 1 to {0} guests.', [
                            venue.capacity.clamp(1, 100000),
                          ])
                        : null;
                  },
                ),
                gap,
                field(
                  'Your email',
                  email,
                  hint: 'you@example.com',
                  icon: 'MailBerry',
                  keyboard: TextInputType.emailAddress,
                  validator: _emailError,
                ),
                gap,
                field(
                  'Message to the venue · optional',
                  message,
                  hint: 'Tell us what you have in mind',
                  lines: 2,
                  validator: (value) => (value?.trim().length ?? 0) > 2000
                      ? tr('Use at most 2,000 characters.')
                      : null,
                ),
              ],
            ),
          ),
        ),
        if (MediaQuery.viewInsetsOf(context).bottom == 0)
          stickyAction(
            saving
                ? 'Saving…'
                : sending
                ? 'Send quote request'
                : 'Save quote request',
            saving || (sending && venue.availableDates.isEmpty) ? null : save,
            note: sending
                ? 'A quote does not reserve a date.'
                : widget.plan.signedIn
                ? 'Save a quote draft in your wedding plan.'
                : 'Sign in from Profile to send requests.',
          ),
      ],
    );
  }
}

extension _QuoteConfirmation on _ShellState {
  Widget confirmation(QuoteRequest request) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
        child: Align(
          alignment: Alignment.centerRight,
          child: roundButton('Close', 'CloseInk', () => tab(0)),
        ),
      ),
      Expanded(
        child: screenScroll([
          Center(
            child: Container(
              width: 98,
              height: 98,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: sage,
                shape: BoxShape.circle,
              ),
              child: artIcon('CheckForest', size: 38),
            ),
          ),
          const SizedBox(height: 23),
          Center(
            child: heading(
              request.status == 'draft'
                  ? 'Request saved'
                  : statusLabel(request),
              size: 44,
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: supporting(
              switch (request.status) {
                'delivered' => tr('Your request reached the inbox of {0}.', [
                  plan.venueById(request.venueId)?.name ?? request.venueId,
                ]),
                'pending' =>
                  'Waiting for confirmation. We will retry automatically.',
                'rejected' => 'Request rejected. Check the date and details.',
                _ => 'Draft saved on this device. No message was sent.',
              },
              size: 17,
              align: TextAlign.center,
            ),
          ),
          const SizedBox(height: 38),
          Surface(
            padding: const EdgeInsets.all(17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                eyebrow('WHAT HAPPENS NEXT'),
                const SizedBox(height: 13),
                Text(
                  tr(
                    'You can review the request and its details in My wedding.',
                  ),
                  style: const TextStyle(height: 1.5, color: ink, fontSize: 15),
                ),
              ],
            ),
          ),
          const SizedBox(height: 57),
          primary('Back to Explore', () => tab(0)),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: viewRequests,
              child: Text(tr('Go to My wedding')),
            ),
          ),
        ], top: 72),
      ),
    ],
  );
}

String statusLabel(QuoteRequest request) => tr(switch (request.status) {
  'delivered' => 'Delivered to vendor',
  'pending' => 'Pending delivery',
  'rejected' => 'Request rejected',
  _ => 'Local draft',
});
