import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../utils/format.dart';
import '../tokens.dart';
import 'common.dart';

/// Summary numbers for a sales series; pure so it can be unit tested.
class SalesSummary {
  SalesSummary(List<DailyValue> points)
      : total = points.fold<int>(0, (a, p) => a + p.value),
        days = points.length,
        activeDays = points.where((p) => p.value > 0).length,
        best = points.isEmpty ? null : points.reduce((a, b) => b.value > a.value ? b : a),
        trendPercent = _trend(points);
  final int total;
  final int days;
  final int activeDays;
  final DailyValue? best;

  /// Change of the second half of the period against the first half, or null when there is nothing to compare.
  final double? trendPercent;
  double get dailyAverage => days == 0 ? 0 : total / days;

  static double? _trend(List<DailyValue> p) {
    if (p.length < 4) return null;
    final half = p.length ~/ 2;
    final a = p.take(half).fold<int>(0, (s, x) => s + x.value);
    final b = p.skip(p.length - half).fold<int>(0, (s, x) => s + x.value);
    if (a == 0) return null;
    return (b - a) * 100 / a;
  }
}

/// Daily sales chart: tap a bar to see that day's exact amount; the best day is highlighted and a summary
/// (total, daily average, best day, days with sales, trend) sits under the chart.
class SalesChartCard extends StatefulWidget {
  const SalesChartCard({super.key, required this.title, required this.points, this.footer, this.emptyText = 'No sales in this period yet'});
  final String title;
  final List<DailyValue> points;
  final Widget? footer;
  final String emptyText;
  @override
  State<SalesChartCard> createState() => _SalesChartCardState();
}

class _SalesChartCardState extends State<SalesChartCard> {
  int? _selected;

  String _label(DateTime d) => widget.points.length <= 7 ? formatWeekday(d) : formatShortDate(d);

  @override
  void didUpdateWidget(SalesChartCard old) {
    super.didUpdateWidget(old);
    if (old.points.length != widget.points.length) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pts = widget.points;
    final sum = SalesSummary(pts);
    final empty = pts.isEmpty || sum.total == 0;
    final bestIndex = sum.best == null ? null : pts.indexOf(sum.best!);
    final sel = _selected ?? bestIndex;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.title, style: t.titleSmall),
        const SizedBox(height: 4),
        if (empty)
          Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(widget.emptyText, style: t.bodySmall)))
        else ...[
          if (sel != null)
            Text.rich(
              TextSpan(children: [
                TextSpan(text: formatPkr2(pts[sel].value), style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                TextSpan(text: '  ${formatDate(pts[sel].day)}${sel == bestIndex ? ' · best day' : ''}', style: t.bodySmall),
              ]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          const SizedBox(height: 12),
          SizedBox(height: 170, child: _Bars(points: pts, selected: sel, best: bestIndex, label: _label, onSelect: (i) => setState(() => _selected = i))),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth >= 520 ? 4 : 2;
            final w = (c.maxWidth - 10 * (cols - 1)) / cols;
            final tiles = [
              _Stat('Total', formatPkr2(sum.total), Icons.payments_outlined),
              _Stat('Daily average', formatPkr2(sum.dailyAverage), Icons.calendar_today_outlined),
              _Stat('Best day', sum.best == null ? '-' : '${formatPkr2(sum.best!.value)}\n${formatDate(sum.best!.day)}', Icons.emoji_events_outlined),
              _Stat(
                'Days with sales',
                '${sum.activeDays} of ${sum.days}${sum.trendPercent == null ? '' : '\n${sum.trendPercent! >= 0 ? '▲' : '▼'} ${sum.trendPercent!.abs().toStringAsFixed(0)}% vs first half'}',
                Icons.insights_outlined,
                tone: sum.trendPercent == null ? null : (sum.trendPercent! >= 0 ? AppColors.success : AppColors.error),
              ),
            ];
            return Wrap(spacing: 10, runSpacing: 10, children: [for (final s in tiles) SizedBox(width: w, child: s)]);
          }),
        ],
        if (widget.footer != null) ...[const SizedBox(height: 12), widget.footer!],
      ]),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.icon, {this.tone});
  final String label;
  final String value;
  final IconData icon;
  final Color? tone;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: AppColors.imageTile, borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: t.labelSmall),
            const SizedBox(height: 2),
            Text(value, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: tone)),
          ]),
        ),
      ]),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({required this.points, required this.selected, required this.best, required this.label, required this.onSelect});
  final List<DailyValue> points;
  final int? selected;
  final int? best;
  final String Function(DateTime) label;
  final ValueChanged<int> onSelect;

  static int _niceTop(int max) {
    if (max <= 0) return 1;
    final mag = math.pow(10, (math.log(max) / math.ln10).floor()).toInt();
    for (final m in [1, 2, 2.5, 5, 10]) {
      final top = (mag * m).ceil();
      if (top >= max) return top;
    }
    return mag * 10;
  }

  @override
  Widget build(BuildContext context) {
    final n = points.length;
    final top = _niceTop(points.map((p) => p.value).fold(0, math.max));
    const axis = TextStyle(fontSize: 10, color: AppColors.textSecondary);
    final every = n <= 8 ? 1 : (n / 6).ceil();
    return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [for (var k = 4; k >= 0; k--) Text(formatPkrCompact((top * k / 4).round()).replaceAll('Rs. ', ''), style: axis)],
        ),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: LayoutBuilder(builder: (context, c) {
          final h = c.maxHeight - 18;
          final slot = n == 0 ? 0.0 : c.maxWidth / n;
          final bw = (slot * (n > 14 ? 0.7 : 0.6)).clamp(2.0, 36.0);
          return Stack(children: [
            for (var k = 0; k <= 4; k++) Positioned(left: 0, right: 0, top: h * k / 4, child: Container(height: 1, color: AppColors.divider)),
            Row(children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    label: '${label(points[i].day)} ${formatPkr2(points[i].value)}',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelect(i),
                      child: Column(children: [
                        SizedBox(
                          height: h,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: bw,
                              height: points[i].value == 0 ? 2 : math.max(3, h * points[i].value / top),
                              decoration: BoxDecoration(
                                color: i == selected ? AppColors.primary : (i == best ? AppColors.primary.withValues(alpha: .55) : const Color(0xFFC9D7F6)),
                                borderRadius: BorderRadius.vertical(top: Radius.circular(math.min(6, bw / 2))),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 18,
                          child: (i % every == 0 || i == n - 1)
                              ? FittedBox(fit: BoxFit.scaleDown, child: Padding(padding: const EdgeInsets.only(top: 4), child: Text(label(points[i].day), style: axis.copyWith(fontWeight: i == selected ? FontWeight.w700 : null))))
                              : null,
                        ),
                      ]),
                    ),
                  ),
                ),
            ]),
          ]);
        }),
      ),
    ]);
  }
}
