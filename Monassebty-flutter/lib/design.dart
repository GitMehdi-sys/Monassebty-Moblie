import 'calendar.dart';
import 'strings.dart';

import 'package:intl/intl.dart' show DateFormat;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

const paper = Color(0xfffff9f4);
const ink = Color(0xff2b1926);
const muted = Color(0xff695661);
const border = Color(0xffe9dcd9);
const berry = Color(0xffae234c);
const pink = Color(0xfffce5e8);
const peach = Color(0xfffbd8c4);
const lilac = Color(0xfff0e4fc);
const sage = Color(0xffdcece0);
const forest = Color(0xff265d47);
const plum = Color(0xff3f1832);
const white = Colors.white;
const gap = SizedBox(height: 12);

ThemeData appTheme() => ThemeData(
  useMaterial3: true,
  fontFamily: 'DM Sans',
  visualDensity: VisualDensity.standard,
  materialTapTargetSize: MaterialTapTargetSize.padded,
  colorScheme: ColorScheme.fromSeed(
    seedColor: berry,
  ).copyWith(primary: berry, onPrimary: white, surface: paper, onSurface: ink),
  scaffoldBackgroundColor: paper,
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
    hintStyle: const TextStyle(color: muted),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: border),
    ),
  ),
);

Text heading(String text, {double size = 46, Color color = ink}) => Text(
  tr(text),
  style: TextStyle(
    fontFamily: 'Instrument Serif',
    fontSize: size,
    letterSpacing: 0,
    height: 1.04,
    fontWeight: FontWeight.w400,
    color: color,
  ),
);
Text section(String text, {double size = 21}) => Text(
  tr(text),
  style: TextStyle(
    fontSize: size,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    color: ink,
  ),
);
Text supporting(String text, {double size = 14, TextAlign? align}) => Text(
  tr(text),
  textAlign: align,
  style: TextStyle(color: muted, fontSize: size, height: 1.4, letterSpacing: 0),
);
Text eyebrow(String text, {Color color = berry}) => Text(
  tr(text),
  style: TextStyle(
    color: color,
    fontWeight: FontWeight.w700,
    fontSize: 11,
    letterSpacing: 1.5,
  ),
);

Widget artIcon(String name, {double size = 22}) => SvgPicture.asset(
  'assets/icons/Icon$name.svg',
  matchTextDirection: const {
    'ArrowBerry',
    'BackInk',
    'ChevronMuted',
  }.contains(name),
  width: size,
  height: size,
  excludeFromSemantics: true,
);
Widget photo(String name, {double radius = 0, double? width, double? height}) =>
    ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        'assets/photos/$name.png',
        errorBuilder: (_, _, _) => SizedBox(
          width: width,
          height: height,
          child: const ColoredBox(color: peach),
        ),
        width: width,
        height: height,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    );

class Surface extends StatelessWidget {
  const Surface({
    super.key,
    required this.child,
    this.color = white,
    this.radius = 16,
    this.outlined = true,
    this.onTap,
    this.padding,
  });
  final Widget child;
  final Color color;
  final double radius;
  final bool outlined;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: outlined ? const BorderSide(color: border) : BorderSide.none,
    );
    return Material(
      color: color,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: padding == null
            ? child
            : Padding(padding: padding!, child: child),
      ),
    );
  }
}

Widget primary(String label, VoidCallback? action) => SizedBox(
  width: double.infinity,
  child: FilledButton(
    onPressed: action,
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 54),
      visualDensity: VisualDensity.standard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(
        fontFamily: 'DM Sans',
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
    ),
    child: Text(tr(label), textAlign: TextAlign.center),
  ),
);

Widget pill(
  String label, {
  bool selected = false,
  VoidCallback? onTap,
  double padding = 13,
}) => Surface(
  color: selected ? pink : white,
  outlined: !selected,
  radius: 50,
  onTap: onTap,
  padding: EdgeInsets.symmetric(horizontal: padding),
  child: ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 44),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          tr(label),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? berry : ink,
          ),
        ),
      ],
    ),
  ),
);

Widget roundButton(
  String label,
  String icon,
  VoidCallback action, {
  Color color = white,
  bool outlined = true,
  double size = 48,
}) => Tooltip(
  message: tr(label),
  child: Semantics(
    button: true,
    label: tr(label),
    child: Surface(
      color: color,
      radius: size / 2,
      outlined: outlined,
      onTap: action,
      child: SizedBox.square(
        dimension: size,
        child: Center(child: artIcon(icon)),
      ),
    ),
  ),
);

Widget screenHeader(
  String label,
  VoidCallback back, {
  String backIcon = 'BackInk',
  String? backLabel,
  Widget? action,
}) => Padding(
  padding: const EdgeInsets.fromLTRB(18, 6, 18, 7),
  child: Row(
    children: [
      roundButton(
        backLabel ?? (backIcon == 'CloseInk' ? 'Close' : 'Back'),
        backIcon,
        back,
      ),
      const SizedBox(width: 7),
      Expanded(child: section(label, size: 17)),
      ?action,
    ],
  ),
);

Widget screenScroll(List<Widget> children, {double top = 10}) =>
    ListView(padding: EdgeInsets.fromLTRB(24, top, 24, 24), children: children);

Widget stickyAction(String label, VoidCallback? action, {String? note}) =>
    Material(
      color: white,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: border)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              primary(label, action),
              if (note != null) ...[
                const SizedBox(height: 8),
                supporting(note, align: TextAlign.center),
              ],
            ],
          ),
        ),
      ),
    );

Widget menuRow(
  String label,
  String subtitle,
  String icon,
  Color color,
  VoidCallback action,
) => Surface(
  onTap: action,
  padding: const EdgeInsets.all(11),
  child: Row(
    children: [
      Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.center,
        child: artIcon(icon, size: 20),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            section(label, size: 17),
            const SizedBox(height: 2),
            supporting(subtitle),
          ],
        ),
      ),
      const SizedBox(width: 8),
      artIcon('ChevronMuted', size: 20),
      const SizedBox(width: 4),
    ],
  ),
);

Widget labeledControl(
  String label,
  String value, {
  String? icon,
  VoidCallback? onTap,
}) => Surface(
  onTap: onTap,
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  child: Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            eyebrow(label, color: muted),
            const SizedBox(height: 4),
            section(value, size: 16),
          ],
        ),
      ),
      if (icon != null) artIcon(icon, size: 20),
    ],
  ),
);

Future<String?> askForText(
  BuildContext context,
  String title, {
  String initial = '',
  String? label,
  TextInputType? inputType,
  String? Function(String)? validate,
  String action = 'Save',
}) => showDialog<String>(
  context: context,
  builder: (_) => _TextDialog(
    title: tr(title),
    initial: initial,
    label: label == null ? null : tr(label),
    inputType: inputType,
    validate: validate,
    action: tr(action),
  ),
);

class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.initial,
    required this.action,
    this.label,
    this.inputType,
    this.validate,
  });
  final String title, initial, action;
  final String? label;
  final TextInputType? inputType;
  final String? Function(String)? validate;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final controller = TextEditingController(text: widget.initial);
  String? error;

  void submit() {
    final value = controller.text.trim();
    final message = widget.validate?.call(value);
    if (message != null) {
      setState(() => error = message);
    } else {
      Navigator.pop(context, value);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.title),
    content: TextField(
      controller: controller,
      autofocus: true,
      keyboardType: widget.inputType,
      decoration: InputDecoration(
        labelText: widget.label,
        errorText: error,
        errorMaxLines: 3,
      ),
      onSubmitted: (_) => submit(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('Cancel')),
      ),
      FilledButton(onPressed: submit, child: Text(widget.action)),
    ],
  );
}

Future<DateTime?> selectDate(
  BuildContext context,
  DateTime? initial, {
  Set<String>? available,
}) {
  final current = today;
  final lastDate = DateTime(current.year + 20, 12, 31);
  var selected =
      initial != null &&
          !initial.isBefore(current) &&
          !initial.isAfter(lastDate)
      ? initial
      : current;
  if (available != null && !available.contains(dayKey(selected))) {
    final valid =
        available
            .where(
              (value) =>
                  value.compareTo(dayKey(current)) >= 0 &&
                  value.compareTo(dayKey(lastDate)) <= 0,
            )
            .toList()
          ..sort();
    if (valid.isEmpty) return Future.value();
    selected = DateTime.parse(valid.first);
  }
  return showDatePicker(
    selectableDayPredicate: available == null
        ? null
        : (day) => available.contains(dayKey(day)),
    context: context,
    currentDate: current,
    firstDate: current,
    initialDate: selected,
    lastDate: lastDate,
  );
}

String dateLabel(DateTime date) =>
    DateFormat('d MMMM yyyy', language).format(date);

String grouped(int number) => number.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ',',
);
String money(int amount) => '${grouped(amount)} MAD';
String? nonnegativeInteger(String value, {int maximum = 999999999}) {
  final number = int.tryParse(value, radix: 10);
  return number == null || number < 0 || number > maximum
      ? tr('Enter a whole number from 0 to {0}.', [grouped(maximum)])
      : null;
}
