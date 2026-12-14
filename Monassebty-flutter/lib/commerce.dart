part of 'main.dart';

String roleLabel(String role) => tr(switch (role) {
  'super_admin' => 'Super admin',
  'vendor' => 'Verified vendor',
  'pending' => 'Pending verification',
  'rejected' => 'Vendor access denied',
  _ => 'Customer',
});

class _ChartEntry {
  const _ChartEntry(this.label, this.value, this.color, {this.filterKey});
  final String label;
  final int value;
  final Color color;
  final String? filterKey;
}

void _drawDashedLine(
  Canvas canvas,
  Offset start,
  Offset end,
  Paint paint, {
  double dash = 5,
  double gap = 4,
}) {
  final total = (end - start).distance;
  if (total <= 0) return;
  final dir = (end - start) / total;
  double pos = 0;
  while (pos < total) {
    final segEnd = math.min(pos + dash, total);
    canvas.drawLine(start + dir * pos, start + dir * segEnd, paint);
    pos += dash + gap;
  }
}

int _chartNiceMax(int peak) {
  if (peak <= 3) return math.max(3, peak);
  if (peak <= 8) return peak + (peak.isOdd ? 1 : 0);
  final step = math.pow(10, (math.log(peak) / math.ln10).floor()).toInt();
  final unit = math.max(1, step ~/ 2);
  return ((peak + unit - 1) ~/ unit) * unit;
}

class _ChartHeader extends StatelessWidget {
  const _ChartHeader({required this.title, required this.subtitle, this.badge});
  final String title;
  final String subtitle;
  final Widget? badge;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            section(title, size: 19),
            const SizedBox(height: 2),
            supporting(subtitle, size: 13),
          ],
        ),
      ),
      if (badge != null) ...[const SizedBox(width: 8), badge!],
    ],
  );
}

class _ChartInspectBar extends StatelessWidget {
  const _ChartInspectBar({
    required this.entries,
    required this.selectedIndex,
    required this.emptyHint,
    this.onTapEntry,
  });
  final List<_ChartEntry> entries;
  final int? selectedIndex;
  final String emptyHint;
  final ValueChanged<_ChartEntry>? onTapEntry;

  @override
  Widget build(BuildContext context) {
    final total = entries.fold<int>(0, (sum, e) => sum + e.value);
    final selected =
        selectedIndex != null &&
            selectedIndex! >= 0 &&
            selectedIndex! < entries.length
        ? entries[selectedIndex!]
        : null;
    if (selected == null) {
      return Row(
        children: [
          Icon(Icons.touch_app_rounded, size: 14, color: muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              tr(emptyHint),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: muted,
              ),
            ),
          ),
        ],
      );
    }
    final share = total == 0 ? 0 : ((selected.value / total) * 100).round();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: selected.color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: selected.color.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: selected.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${tr(selected.label)} · ${selected.value} ($share%)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
          ),
          if (onTapEntry != null)
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => onTapEntry!(selected),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: selected.color,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tr('Open filter'),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: white,
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 13,
                      color: white,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DonutChartCard extends StatefulWidget {
  const _DonutChartCard({
    required this.title,
    required this.subtitle,
    required this.entries,
    this.onTapEntry,
  });
  final String title;
  final String subtitle;
  final List<_ChartEntry> entries;
  final ValueChanged<_ChartEntry>? onTapEntry;

  @override
  State<_DonutChartCard> createState() => _DonutChartCardState();
}

class _DonutChartCardState extends State<_DonutChartCard> {
  int? _selected;

  void _handleRingTap(Offset pos, double diameter) {
    final total = widget.entries.fold<int>(0, (s, e) => s + e.value);
    if (total <= 0) return;
    final center = Offset(diameter / 2, diameter / 2);
    final delta = pos - center;
    final dist = delta.distance;
    if (dist < diameter * 0.24 || dist > diameter * 0.52) return;
    var angle = math.atan2(delta.dy, delta.dx) + math.pi / 2;
    if (angle < 0) angle += math.pi * 2;
    double cursor = 0;
    for (int i = 0; i < widget.entries.length; i++) {
      final value = widget.entries[i].value;
      if (value <= 0) continue;
      final sweep = (value / total) * math.pi * 2;
      if (angle >= cursor && angle <= cursor + sweep) {
        setState(() => _selected = _selected == i ? null : i);
        return;
      }
      cursor += sweep;
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.entries.fold<int>(0, (s, e) => s + e.value);
    final selected =
        _selected != null &&
            _selected! >= 0 &&
            _selected! < widget.entries.length
        ? widget.entries[_selected!]
        : null;
    final centerCount = selected?.value ?? total;
    final centerLabel = selected == null ? tr('Total') : tr(selected.label);
    final centerShare = selected == null || total == 0
        ? null
        : '${((selected.value / total) * 100).round()}%';

    return Surface(
      radius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ChartHeader(
            title: widget.title,
            subtitle: widget.subtitle,
            badge: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: pink,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$total ${tr('Total').toLowerCase()}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: berry,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final sideBySide = constraints.maxWidth >= 330;
              final donut = TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 620),
                curve: Curves.easeOutCubic,
                builder: (context, progress, _) => GestureDetector(
                  onTapDown: (d) => _handleRingTap(d.localPosition, 160),
                  child: SizedBox(
                    width: 160,
                    height: 160,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(160, 160),
                          painter: _DonutPainter(
                            entries: widget.entries,
                            progress: progress,
                            selectedIndex: _selected,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 26),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${(centerCount * progress).round()}',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  height: 1,
                                  color: selected?.color ?? ink,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                centerShare == null
                                    ? centerLabel
                                    : '$centerLabel · $centerShare',
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );

              final legend = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, entry) in widget.entries.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          if (_selected == i && widget.onTapEntry != null) {
                            widget.onTapEntry!(entry);
                          } else {
                            setState(() => _selected = i);
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _selected == i
                                ? entry.color.withValues(alpha: 0.11)
                                : paper,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _selected == i
                                  ? entry.color.withValues(alpha: 0.55)
                                  : border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: entry.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  tr(entry.label),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: _selected == i
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: ink,
                                  ),
                                ),
                              ),
                              Text(
                                '${entry.value}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: ink,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                total == 0
                                    ? '0%'
                                    : '${((entry.value / total) * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );

              if (sideBySide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    donut,
                    const SizedBox(width: 16),
                    Expanded(child: legend),
                  ],
                );
              }
              return Column(
                children: [
                  Center(child: donut),
                  const SizedBox(height: 16),
                  legend,
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          _ChartInspectBar(
            entries: widget.entries,
            selectedIndex: _selected,
            emptyHint: 'Tap a segment to inspect',
            onTapEntry: widget.onTapEntry,
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.entries,
    required this.progress,
    this.selectedIndex,
  });
  final List<_ChartEntry> entries;
  final double progress;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseStroke = 21.0;
    final radius = (math.min(size.width, size.height) - baseStroke) / 2 - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = pink
        ..style = PaintingStyle.stroke
        ..strokeWidth = baseStroke,
    );

    final total = entries.fold<int>(0, (s, e) => s + e.value);
    if (total <= 0) return;

    final positiveCount = entries.where((e) => e.value > 0).length;
    final gap = positiveCount > 1 ? 0.065 : 0.0;
    final usable = (math.pi * 2 - gap * positiveCount) * progress;
    var startAngle = -math.pi / 2;

    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];
      if (entry.value <= 0) continue;
      final rawSweep = (entry.value / total) * usable;
      final sweep = math.max(0.02, rawSweep);
      final isSelected = selectedIndex == i;

      if (isSelected) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius + 1.5),
          startAngle,
          sweep,
          false,
          Paint()
            ..color = entry.color.withValues(alpha: 0.22)
            ..style = PaintingStyle.stroke
            ..strokeWidth = baseStroke + 9
            ..strokeCap = StrokeCap.round,
        );
      }

      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        Paint()
          ..color = entry.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? baseStroke + 3 : baseStroke
          ..strokeCap = positiveCount > 1 ? StrokeCap.round : StrokeCap.butt,
      );
      startAngle += sweep + gap * progress;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.entries != entries ||
      oldDelegate.progress != progress ||
      oldDelegate.selectedIndex != selectedIndex;
}

class _BarChartCard extends StatefulWidget {
  const _BarChartCard({
    required this.title,
    required this.subtitle,
    required this.entries,
    this.onTapEntry,
  });
  final String title;
  final String subtitle;
  final List<_ChartEntry> entries;
  final ValueChanged<_ChartEntry>? onTapEntry;

  @override
  State<_BarChartCard> createState() => _BarChartCardState();
}

class _BarChartCardState extends State<_BarChartCard> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final peak = widget.entries.fold<int>(
      0,
      (best, item) => item.value > best ? item.value : best,
    );
    final niceMax = _chartNiceMax(peak);
    final total = widget.entries.fold<int>(0, (sum, e) => sum + e.value);

    return Surface(
      radius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ChartHeader(
            title: widget.title,
            subtitle: widget.subtitle,
            badge: widget.onTapEntry != null
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: pink,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$total',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: berry,
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 18),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 560),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) => SizedBox(
              height: 176,
              child: CustomPaint(
                painter: _BarChartPainter(
                  entries: widget.entries,
                  maxValue: niceMax,
                  progress: progress,
                  selectedIndex: _selected,
                  textDirection: Directionality.of(context),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(left: 34, top: 20, bottom: 2),
                  child: Row(
                    children: [
                      for (final (i, entry) in widget.entries.indexed)
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              if (_selected == i && widget.onTapEntry != null) {
                                widget.onTapEntry!(entry);
                              } else {
                                setState(() => _selected = i);
                              }
                            },
                            child: const SizedBox.expand(),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 34),
            child: Row(
              children: [
                for (final (i, entry) in widget.entries.indexed)
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        if (_selected == i && widget.onTapEntry != null) {
                          widget.onTapEntry!(entry);
                        } else {
                          setState(() => _selected = i);
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          vertical: 5,
                          horizontal: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _selected == i
                              ? entry.color.withValues(alpha: 0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: entry.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tr(entry.label),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: _selected == i
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: _selected == i ? ink : muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _ChartInspectBar(
            entries: widget.entries,
            selectedIndex: _selected,
            emptyHint: 'Tap a bar to inspect',
            onTapEntry: widget.onTapEntry,
          ),
        ],
      ),
    );
  }
}

class _BarChartPainter extends CustomPainter {
  const _BarChartPainter({
    required this.entries,
    required this.maxValue,
    required this.progress,
    required this.textDirection,
    this.selectedIndex,
  });
  final List<_ChartEntry> entries;
  final int maxValue;
  final double progress;
  final TextDirection textDirection;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.isEmpty) return;
    const leftGutter = 34.0;
    const topPad = 24.0;
    const bottomPad = 4.0;
    final chartWidth = math.max(1.0, size.width - leftGutter);
    final chartHeight = math.max(1.0, size.height - topPad - bottomPad);
    final baseY = topPad + chartHeight;

    final gridPaint = Paint()
      ..color = border
      ..strokeWidth = 1;
    final axisPaint = Paint()
      ..color = border.withValues(alpha: 0.9)
      ..strokeWidth = 1.2;

    const tickSteps = 3;
    for (int i = 0; i <= tickSteps; i++) {
      final frac = i / tickSteps;
      final y = baseY - chartHeight * frac;
      if (i == 0) {
        canvas.drawLine(
          Offset(leftGutter, y),
          Offset(size.width, y),
          axisPaint,
        );
      } else {
        _drawDashedLine(
          canvas,
          Offset(leftGutter, y),
          Offset(size.width, y),
          gridPaint,
        );
      }
      final tickVal = (maxValue * frac).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$tickVal',
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: muted,
          ),
        ),
        textDirection: textDirection,
      )..layout(maxWidth: leftGutter - 6);
      tp.paint(canvas, Offset(leftGutter - tp.width - 7, y - tp.height / 2));
    }

    final slotWidth = chartWidth / entries.length;
    final barWidth = (slotWidth * 0.5).clamp(18.0, 46.0);
    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final ratio = maxValue == 0 ? 0.0 : entry.value / maxValue;
      final rawHeight = chartHeight * ratio * progress;
      final barHeight = rawHeight < 5 && entry.value > 0
          ? 5.0 * progress
          : rawHeight;
      final left = leftGutter + i * slotWidth + (slotWidth - barWidth) / 2;
      final isSelected = selectedIndex == i;

      // Subtle track behind each bar.
      final trackRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(left, topPad, barWidth, chartHeight),
        topLeft: const Radius.circular(12),
        topRight: const Radius.circular(12),
      );
      canvas.drawRRect(
        trackRect,
        Paint()..color = entry.color.withValues(alpha: 0.06),
      );

      if (barHeight > 0) {
        final barRect = Rect.fromLTWH(
          left,
          baseY - barHeight,
          barWidth,
          barHeight,
        );
        final rrect = RRect.fromRectAndCorners(
          barRect,
          topLeft: const Radius.circular(12),
          topRight: const Radius.circular(12),
        );

        canvas.drawRRect(
          rrect.shift(const Offset(0, 3)),
          Paint()
            ..color = entry.color.withValues(alpha: isSelected ? 0.28 : 0.14)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );

        final shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            entry.color,
            Color.lerp(entry.color, white, 0.24) ?? entry.color,
          ],
        ).createShader(barRect);
        canvas.drawRRect(rrect, Paint()..shader = shader);

        if (isSelected) {
          canvas.drawRRect(
            rrect.inflate(2),
            Paint()
              ..color = entry.color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
        }
      }

      // Floating value badge directly above the bar top.
      final valueTp = TextPainter(
        text: TextSpan(
          text: '${(entry.value * progress).round()}',
          style: TextStyle(
            fontSize: isSelected ? 12 : 11,
            fontWeight: FontWeight.w800,
            color: isSelected ? entry.color : ink,
          ),
        ),
        textDirection: textDirection,
      )..layout();
      final labelY = math.max(2.0, baseY - barHeight - valueTp.height - 5);
      valueTp.paint(
        canvas,
        Offset(left + (barWidth - valueTp.width) / 2, labelY),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) =>
      oldDelegate.entries != entries ||
      oldDelegate.maxValue != maxValue ||
      oldDelegate.progress != progress ||
      oldDelegate.selectedIndex != selectedIndex;
}

class _CityTrendChartCard extends StatefulWidget {
  const _CityTrendChartCard({
    required this.title,
    required this.entries,
    this.onTapEntry,
  });
  final String title;
  final List<_ChartEntry> entries;
  final ValueChanged<_ChartEntry>? onTapEntry;

  @override
  State<_CityTrendChartCard> createState() => _CityTrendChartCardState();
}

class _CityTrendChartCardState extends State<_CityTrendChartCard> {
  int? _selected;

  @override
  void initState() {
    super.initState();
    if (widget.entries.isNotEmpty) _selected = 0;
  }

  @override
  void didUpdateWidget(covariant _CityTrendChartCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.entries.isEmpty) {
      _selected = null;
    } else if (_selected == null || _selected! >= widget.entries.length) {
      _selected = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.entries.fold<int>(0, (s, e) => s + e.value);
    final peak = widget.entries.fold<int>(
      0,
      (best, item) => item.value > best ? item.value : best,
    );
    final niceMax = _chartNiceMax(peak);

    return Surface(
      radius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ChartHeader(
            title: widget.title,
            subtitle: 'Distribution of active city listings',
            badge: widget.entries.isEmpty
                ? null
                : Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: pink,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$total',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: berry,
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 16),
          if (widget.entries.isEmpty)
            supporting('No data yet.')
          else ...[
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 620),
              curve: Curves.easeOutCubic,
              builder: (context, progress, _) => SizedBox(
                height: 170,
                child: CustomPaint(
                  painter: _CityTrendPainter(
                    entries: widget.entries,
                    maxValue: niceMax,
                    progress: progress,
                    selectedIndex: _selected,
                    textDirection: Directionality.of(context),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 34, top: 20),
                    child: Row(
                      children: [
                        for (final (i, entry) in widget.entries.indexed)
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                if (_selected == i &&
                                    widget.onTapEntry != null) {
                                  widget.onTapEntry!(entry);
                                } else {
                                  setState(() => _selected = i);
                                }
                              },
                              child: const SizedBox.expand(),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, entry) in widget.entries.indexed)
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () {
                      if (_selected == i && widget.onTapEntry != null) {
                        widget.onTapEntry!(entry);
                      } else {
                        setState(() => _selected = i);
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _selected == i ? berry : paper,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _selected == i ? berry : border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tr(entry.label),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _selected == i ? white : ink,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: _selected == i
                                  ? white.withValues(alpha: 0.22)
                                  : pink,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${entry.value}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: _selected == i ? white : berry,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _ChartInspectBar(
              entries: widget.entries,
              selectedIndex: _selected,
              emptyHint: 'Tap a bar to inspect',
              onTapEntry: widget.onTapEntry,
            ),
          ],
        ],
      ),
    );
  }
}

class _CityTrendPainter extends CustomPainter {
  const _CityTrendPainter({
    required this.entries,
    required this.maxValue,
    required this.progress,
    required this.textDirection,
    this.selectedIndex,
  });
  final List<_ChartEntry> entries;
  final int maxValue;
  final double progress;
  final TextDirection textDirection;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.isEmpty) return;
    const leftGutter = 34.0;
    const topPad = 24.0;
    const bottomPad = 26.0;
    final chartWidth = math.max(1.0, size.width - leftGutter - 10);
    final chartHeight = math.max(1.0, size.height - topPad - bottomPad);
    final baseY = topPad + chartHeight;

    final gridPaint = Paint()
      ..color = border
      ..strokeWidth = 1;
    for (int i = 0; i <= 2; i++) {
      final frac = i / 2;
      final y = baseY - chartHeight * frac;
      if (i == 0) {
        canvas.drawLine(
          Offset(leftGutter, y),
          Offset(size.width - 4, y),
          Paint()
            ..color = border.withValues(alpha: 0.9)
            ..strokeWidth = 1.2,
        );
      } else {
        _drawDashedLine(
          canvas,
          Offset(leftGutter, y),
          Offset(size.width - 4, y),
          gridPaint,
        );
      }
      final tickVal = (maxValue * frac).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$tickVal',
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: muted,
          ),
        ),
        textDirection: textDirection,
      )..layout(maxWidth: leftGutter - 6);
      tp.paint(canvas, Offset(leftGutter - tp.width - 7, y - tp.height / 2));
    }

    final slotWidth = chartWidth / entries.length;
    final points = <Offset>[
      for (int i = 0; i < entries.length; i++)
        Offset(
          leftGutter + slotWidth * (i + 0.5),
          baseY -
              (maxValue == 0 ? 0.0 : (entries[i].value / maxValue)) *
                  chartHeight *
                  progress,
        ),
    ];

    if (points.length >= 2) {
      final linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 0; i < points.length - 1; i++) {
        final p0 = points[i];
        final p1 = points[i + 1];
        final midX = (p0.dx + p1.dx) / 2;
        linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }

      final areaPath = Path.from(linePath)
        ..lineTo(points.last.dx, baseY)
        ..lineTo(points.first.dx, baseY)
        ..close();

      final areaShader =
          LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              berry.withValues(alpha: 0.26),
              berry.withValues(alpha: 0.02),
            ],
          ).createShader(
            Rect.fromLTWH(leftGutter, topPad, chartWidth, chartHeight),
          );
      canvas.drawPath(areaPath, Paint()..shader = areaShader);

      canvas.drawPath(
        linePath,
        Paint()
          ..color = berry
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    for (int i = 0; i < points.length; i++) {
      final pt = points[i];
      final isSelected = selectedIndex == i;
      if (isSelected) {
        _drawDashedLine(
          canvas,
          Offset(pt.dx, pt.dy + 6),
          Offset(pt.dx, baseY),
          Paint()
            ..color = berry.withValues(alpha: 0.45)
            ..strokeWidth = 1.2,
          dash: 3,
          gap: 3,
        );
        canvas.drawCircle(
          pt,
          10,
          Paint()..color = berry.withValues(alpha: 0.16),
        );
      }
      canvas.drawCircle(pt, isSelected ? 6 : 4.5, Paint()..color = white);
      canvas.drawCircle(
        pt,
        isSelected ? 6 : 4.5,
        Paint()
          ..color = berry
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 3 : 2.2,
      );

      final valTp = TextPainter(
        text: TextSpan(
          text: '${entries[i].value}',
          style: TextStyle(
            fontSize: isSelected ? 12 : 10,
            fontWeight: FontWeight.w800,
            color: isSelected ? berry : ink,
          ),
        ),
        textDirection: textDirection,
      )..layout();
      valTp.paint(
        canvas,
        Offset(
          pt.dx - valTp.width / 2,
          math.max(2.0, pt.dy - valTp.height - 8),
        ),
      );

      final cityLabel = tr(entries[i].label);
      final shortCity = cityLabel.length > 7
          ? '${cityLabel.substring(0, 6)}…'
          : cityLabel;
      final cityTp = TextPainter(
        text: TextSpan(
          text: shortCity,
          style: TextStyle(
            fontSize: 10,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? berry : muted,
          ),
        ),
        textDirection: textDirection,
      )..layout(maxWidth: slotWidth + 6);
      cityTp.paint(canvas, Offset(pt.dx - cityTp.width / 2, baseY + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _CityTrendPainter oldDelegate) =>
      oldDelegate.entries != entries ||
      oldDelegate.maxValue != maxValue ||
      oldDelegate.progress != progress ||
      oldDelegate.selectedIndex != selectedIndex;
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
                                : () => setState(() {
                                    category = id;
                                    if (!editing) {
                                      selectedPhoto = id == 'catering'
                                          ? 'dinner'
                                          : id == 'flowers'
                                          ? 'florals'
                                          : 'garden';
                                    }
                                  }),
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
  int pendingCount = 0;
  String userFilter = 'all';
  String requestFilter = 'all';
  String manageCategory = 'all';
  String? manageCity;
  String userSearch = '';
  String manageSearch = '';
  bool busy = false;
  late Future<Map<String, dynamic>> _dashboard = _loadDashboard();
  late Future<Map<String, dynamic>> _users = widget.plan.api!.adminUsers();

  Future<Map<String, dynamic>> _loadDashboard() async {
    final data = await widget.plan.api!.adminDashboard();
    final nextPending = (data['users']?['pending'] as num?)?.toInt() ?? 0;
    if (mounted && nextPending != pendingCount) {
      setState(() => pendingCount = nextPending);
    } else {
      pendingCount = nextPending;
    }
    return data;
  }

  Future<void> refresh() async {
    setState(() {
      _dashboard = _loadDashboard();
      _users = widget.plan.api!.adminUsers();
    });
    await widget.plan.refreshCatalog();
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
              leading: const Icon(Icons.verified_outlined, color: forest),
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
      if (mounted) {
        await refresh();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr(approve ? 'Approved' : 'Updated'))),
          );
        }
      }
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
      if (mounted) await refresh();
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
      if (mounted) await refresh();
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
    if (saved == true && mounted) await refresh();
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
      if (mounted) await refresh();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _kpiCard(
    String label,
    int value,
    Color color,
    Color accent,
    IconData icon,
    VoidCallback? onTap,
  ) => Surface(
    color: color,
    outlined: false,
    radius: 18,
    onTap: onTap,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: eyebrow(label, color: accent)),
            Icon(icon, size: 18, color: accent),
          ],
        ),
        const SizedBox(height: 6),
        TweenAnimationBuilder<int>(
          tween: IntTween(begin: 0, end: value),
          duration: const Duration(milliseconds: 450),
          builder: (context, current, _) => heading('$current', size: 32),
        ),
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
      final totalUsers = (users['total'] as num?)?.toInt() ?? 0;
      final pending = (users['pending'] as num?)?.toInt() ?? 0;
      final totalListings =
          ((catalog['venues'] as num?)?.toInt() ?? 0) +
          categories.fold<int>(
            0,
            (sum, c) => sum + ((c['count'] as num?)?.toInt() ?? 0),
          );
      return RefreshIndicator(
        onRefresh: refresh,
        child: screenScroll([
          heading('Admin dashboard', size: 42),
          const SizedBox(height: 4),
          supporting(
            'Platform analytics, vendor requests, users, and catalog.',
          ),
          const SizedBox(height: 16),
          Surface(
            color: plum,
            outlined: false,
            radius: 22,
            onTap: () => setState(() => tabIndex = pending > 0 ? 1 : 3),
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      eyebrow('LIVE OVERVIEW', color: peach),
                      const SizedBox(height: 4),
                      Text(
                        pending > 0
                            ? tr('{0} vendor requests waiting', [pending])
                            : tr('{0} active listings', [totalListings]),
                        style: const TextStyle(
                          color: white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr('Tap to review requests or manage catalog'),
                        style: const TextStyle(color: peach, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: berry,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    tr(pending > 0 ? 'Review' : 'Manage'),
                    style: const TextStyle(
                      color: white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _kpiCard(
                  'USERS',
                  totalUsers,
                  pink,
                  berry,
                  Icons.people_outline_rounded,
                  () => setState(() {
                    userFilter = 'all';
                    tabIndex = 2;
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _kpiCard(
                  'PENDING',
                  pending,
                  peach,
                  ink,
                  Icons.verified_user_outlined,
                  () => setState(() => tabIndex = 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _kpiCard(
                  'LISTINGS',
                  totalListings,
                  sage,
                  forest,
                  Icons.storefront_outlined,
                  () => setState(() {
                    manageCategory = 'all';
                    tabIndex = 3;
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _kpiCard(
                  'QUOTES',
                  quotesTotal,
                  lilac,
                  plum,
                  Icons.mail_outline_rounded,
                  null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _DonutChartCard(
            title: 'Users by role',
            subtitle: 'Distribution of registered accounts',
            onTapEntry: (entry) => setState(() {
              userFilter = entry.filterKey ?? 'all';
              tabIndex = 2;
            }),
            entries: [
              _ChartEntry(
                'Customer',
                (users['customer'] as num?)?.toInt() ?? 0,
                berry,
                filterKey: 'customer',
              ),
              _ChartEntry(
                'Verified vendor',
                (users['vendor'] as num?)?.toInt() ?? 0,
                forest,
                filterKey: 'vendor',
              ),
              _ChartEntry('Pending', pending, plum, filterKey: 'pending'),
              _ChartEntry(
                'Rejected',
                (users['rejected'] as num?)?.toInt() ?? 0,
                muted,
                filterKey: 'rejected',
              ),
            ],
          ),
          const SizedBox(height: 16),
          _BarChartCard(
            title: 'Catalog by category',
            subtitle: 'Active venues and vendor services',
            onTapEntry: (entry) => setState(() {
              manageCategory = entry.filterKey ?? 'all';
              tabIndex = 3;
            }),
            entries: [
              _ChartEntry(
                'Venues',
                (catalog['venues'] as num?)?.toInt() ?? 0,
                berry,
                filterKey: 'venues',
              ),
              for (final (i, c) in categories.indexed)
                _ChartEntry(
                  c['name'] as String,
                  (c['count'] as num?)?.toInt() ?? 0,
                  [forest, plum, const Color(0xFFC26A46)][i % 3],
                  filterKey: c['id'] as String,
                ),
            ],
          ),
          const SizedBox(height: 16),
          _CityTrendChartCard(
            title: 'Listings by city',
            onTapEntry: (entry) => setState(() {
              manageCity = entry.label;
              manageCategory = 'all';
              tabIndex = 3;
            }),
            entries: [
              for (final entry in byCity)
                _ChartEntry(
                  entry['city'] as String,
                  (entry['count'] as num?)?.toInt() ?? 0,
                  berry,
                ),
            ],
          ),
        ], top: 8),
      );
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
      final all =
          (snapshot.data!['vendorRequests'] as List? ?? [])
              .cast<Map<String, dynamic>>()
              .toList()
            ..sort(
              (a, b) => (a['role'] == 'pending' ? 0 : 1).compareTo(
                b['role'] == 'pending' ? 0 : 1,
              ),
            );
      final vendors = requestFilter == 'all'
          ? all
          : all.where((v) => v['role'] == requestFilter).toList();
      return RefreshIndicator(
        onRefresh: refresh,
        child: screenScroll([
          heading('Vendor requests', size: 40),
          const SizedBox(height: 4),
          supporting('Accept vendor account requests or revoke access.'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (key, label) in [
                ('all', 'All'),
                ('pending', 'Pending'),
                ('vendor', 'Verified vendor'),
                ('rejected', 'Rejected'),
              ])
                pill(
                  label,
                  selected: requestFilter == key,
                  onTap: () => setState(() => requestFilter = key),
                ),
            ],
          ),
          const SizedBox(height: 16),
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
        ], top: 8),
      );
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
      final needle = userSearch.trim().toLowerCase();
      final filtered = all.where((u) {
        if (userFilter != 'all' && u['role'] != userFilter) return false;
        if (needle.isEmpty) return true;
        final text =
            '${u['name']} ${u['email']} ${u['city']} ${tr(u['city'] as String)}'
                .toLowerCase();
        return text.contains(needle);
      }).toList();
      return RefreshIndicator(
        onRefresh: refresh,
        child: screenScroll([
          heading('Manage users', size: 40),
          const SizedBox(height: 4),
          supporting('Manage user roles, vendor access, and accounts.'),
          const SizedBox(height: 12),
          TextField(
            decoration: InputDecoration(
              hintText: tr('Search users'),
              prefixIcon: const Icon(Icons.search, color: berry),
            ),
            onChanged: (value) => setState(() => userSearch = value),
          ),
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
                  supporting(
                    '${user['email']} · ${tr(user['city'] as String)}',
                  ),
                  gap,
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (user['role'] != 'vendor')
                        OutlinedButton(
                          onPressed: busy
                              ? null
                              : () => _setUserRole(
                                  user['id'] as String,
                                  'vendor',
                                ),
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
        ], top: 8),
      );
    },
  );

  Widget _manageTab() {
    final needle = manageSearch.trim().toLowerCase();
    final venues = widget.plan.venues.where((v) {
      if (manageCategory != 'all' && manageCategory != 'venues') return false;
      if (manageCity != null && v.city != manageCity) return false;
      if (needle.isEmpty) return true;
      return '${v.name} ${v.city} ${tr(v.city)}'.toLowerCase().contains(needle);
    }).toList();
    final services = widget.plan.services.where((s) {
      if (manageCategory != 'all' && manageCategory != s.categoryId) {
        return false;
      }
      if (manageCity != null && s.city != manageCity) return false;
      if (needle.isEmpty) return true;
      return '${s.name} ${s.city ?? ''} ${s.categoryName}'
          .toLowerCase()
          .contains(needle);
    }).toList();
    return RefreshIndicator(
      onRefresh: refresh,
      child: screenScroll([
        heading('Manage catalog', size: 40),
        const SizedBox(height: 4),
        supporting(
          'Add, edit, or delete venues and services across categories.',
        ),
        const SizedBox(height: 14),
        primary('Add listing', () => _openListingEditor()),
        const SizedBox(height: 12),
        TextField(
          decoration: InputDecoration(
            hintText: tr('Search listings'),
            prefixIcon: const Icon(Icons.search, color: berry),
          ),
          onChanged: (value) => setState(() => manageSearch = value),
        ),
        const SizedBox(height: 12),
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
                onTap: () =>
                    setState(() => manageCategory = cat['id'] as String),
              ),
            if (manageCity != null)
              pill(
                '${tr(manageCity!)} ×',
                selected: true,
                onTap: () => setState(() => manageCity = null),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (venues.isEmpty && services.isEmpty)
          Surface(
            padding: const EdgeInsets.all(16),
            child: supporting('No matching listings'),
          ),
        for (final v in venues) ...[
          Surface(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    photo(v.photo, width: 64, height: 64, radius: 14),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
        for (final s in services) ...[
          Surface(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    photo(
                      s.photo ?? 'florals',
                      width: 64,
                      height: 64,
                      radius: 14,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          eyebrow(tr(s.categoryName).toUpperCase()),
                          const SizedBox(height: 2),
                          section(s.name, size: 18),
                          supporting(
                            '${tr(s.city ?? widget.plan.city)}${s.price != null ? ' · ${money(s.price!)}' : ''}',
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
      ], top: 8),
    );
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
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: KeyedSubtree(
                        key: ValueKey(tabIndex),
                        child: switch (tabIndex) {
                          0 => _dashboardTab(),
                          1 => _requestsTab(),
                          2 => _usersTab(),
                          _ => _manageTab(),
                        },
                      ),
                    ),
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
                                      Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 180,
                                            ),
                                            width: 58,
                                            height: 29,
                                            decoration: BoxDecoration(
                                              color: active
                                                  ? pink
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(15),
                                            ),
                                            child: Icon(
                                              icon,
                                              size: 20,
                                              color: active ? berry : muted,
                                            ),
                                          ),
                                          if (i == 1 && pendingCount > 0)
                                            PositionedDirectional(
                                              end: 6,
                                              top: -2,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 5,
                                                      vertical: 1,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: berry,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  '$pendingCount',
                                                  style: const TextStyle(
                                                    color: white,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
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
