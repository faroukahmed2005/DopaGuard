import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dopaguard/core/theme/dg_icons.dart';

import '../../../core/config/rules_config.dart';
import '../../../core/di/app_services.dart';
import '../../../core/router/app_router.dart';
import '../../../core/rules/focus_level.dart';
import '../../../core/rules/rules.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/dg_widgets.dart';
import '../../settings/cubit/settings_cubit.dart';
import '../../settings/data/device_repository.dart';
import '../cubit/dashboard_cubit.dart';
import '../data/dashboard_repository.dart';

/// Screen 6: Home / Dashboard.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => DashboardCubit(ctx.read<AppServices>())..load(),
      child: BlocListener<SettingsCubit, DeviceSettings>(
        listenWhen: (a, b) => a.limitedPackages.length != b.limitedPackages.length || a.focusMode != b.focusMode,
        listener: (ctx, _) => ctx.read<DashboardCubit>().load(),
        child: const _DashboardView(),
      ),
    );
  }
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  @override
  Widget build(BuildContext context) {
    final st = context.watch<DashboardCubit>().state;
    final plan = st.plan;
    final focus = plan?.focusMode ?? false;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: context.read<DashboardCubit>().load,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              TabHeader(title: 'Home', subtitle: longDate(DateTime.now()), trailing: focus ? const FocusModeTag() : null),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: st.loading && plan == null
                    ? const _LoadingCards()
                    : st.error != null && plan == null
                        ? _ErrorCard(message: st.error!)
                        : _Cards(st: st),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cards extends StatelessWidget {
  const _Cards({required this.st});

  final DashboardState st;

  @override
  Widget build(BuildContext context) {
    final plan = st.plan!;
    final data = st.data;
    final gap = const SizedBox(height: 12);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (plan.isBaseline) ...[_BaselineBanner(day: plan.baselineDay ?? 1), gap],
      _FocusScoreCard(score: plan.todayFocus, yesterday: data?.yesterday ?? plan.yesterdayFocus, threeDayAvg: data?.threeDayAvg, estimatedBy: plan.estimatedByLabel),
      if (!plan.isBaseline && plan.limitMin != null) ...[gap, _LimitCard(st: st)],
      gap,
      _ChartCard(days: data?.days ?? const []),
      gap,
      _TasksCard(done: st.tasksDone, total: st.tasks.length, baseline: plan.isBaseline),
      if (st.challenge != null) ...[gap, _ChallengeCard(title: st.challenge!.title, done: st.challenge!.done)],
    ]);
  }
}

class _BaselineBanner extends StatelessWidget {
  const _BaselineBanner({required this.day});

  final int day;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return StatusBanner(
      icon: PhosphorIconsRegular.binoculars,
      title: 'Learning your habits — day $day of 3',
      subtitle: 'No locks or limits until day 4. Use your phone as usual.',
      trailing: Padding(
        padding: const EdgeInsets.only(top: 7),
        child: Row(children: [
          for (var i = 1; i <= 3; i++)
            Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.only(left: 4),
              decoration: BoxDecoration(color: i <= day ? c.primary : c.lineStrong, shape: BoxShape.circle),
            ),
        ]),
      ),
    );
  }
}

class _FocusScoreCard extends StatelessWidget {
  const _FocusScoreCard({required this.score, this.yesterday, this.threeDayAvg, required this.estimatedBy});

  final int score;
  final int? yesterday;
  final int? threeDayAvg;
  final String estimatedBy;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final level = FocusLevel.fromScore(score);
    final pts = pointsToHealthy(score);
    final history = [
      'Yesterday: ${yesterday ?? '—'}',
      if (yesterday != null || threeDayAvg != null) '3-day average: ${threeDayAvg ?? '—'}',
    ].join('\n');
    return Semantics(
      label: 'Focus Score $score of 100, ${level.label}',
      child: DgCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('FOCUS SCORE', style: DgText.overline(color: c.muted))),
            Text('Today', style: DgText.caption(color: c.muted)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            ScoreRing(score: score),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ScoreBadge(level: level),
                const SizedBox(height: 8),
                Text(pts == 0 ? "You're in the healthy zone ✓" : '$pts points to the healthy zone', style: DgText.title(color: c.text)),
                const SizedBox(height: 8),
                Text(history, style: DgText.inter(13, 18, color: c.muted)),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          Divider(height: 1, color: c.line),
          const SizedBox(height: 12),
          Text('Estimated by: $estimatedBy', style: DgText.caption(color: c.muted)),
        ]),
      ),
    );
  }
}

class _LimitCard extends StatelessWidget {
  const _LimitCard({required this.st});

  final DashboardState st;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final plan = st.plan!;
    final limit = plan.limitMin!;
    final ratio = st.usedMin / limit;
    final warn = ratio >= RulesConfig.warnAt;
    final bars = <(String, String, double, Color)>[];
    String note;
    if (plan.gamingMode) {
      final split = GamingSplit.compute(limitMin: limit, gamesUsedMin: st.gamesMin, totalUsedMin: st.usedMin);
      final others = st.usedMin - st.gamesMin;
      bars.add(('Games', '${formatMinutes(st.gamesMin)} / ${formatMinutes(split.gamesCapMin)}', st.gamesMin / split.gamesCapMin, c.primary));
      bars.add(('Other apps', '${formatMinutes(others)} / ${formatMinutes(split.othersReservedMin)}', others / split.othersReservedMin, c.primary));
      note = 'Total ${formatMinutes(st.usedMin)} of your ${formatMinutes(limit)} limit.';
    } else {
      bars.add(('Used today', '${formatMinutes(st.usedMin)} of ${formatMinutes(limit)}', ratio, warn ? c.moderateInk : c.primary));
      note = ratio >= 1
          ? "You've reached today's limit."
          : warn
              ? "You've used 80% of today's time."
              : '${formatMinutes(limit - st.usedMin)} left today.';
    }
    final taper = plan.taperPct;
    final reason = taper == null || taper == 0
        ? null
        : "Today's limit: $limit min (−${taper.toStringAsFixed(1)}% · ${plan.taperReason?.replaceFirst('Based', 'based') ?? ''})";
    return DgCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(PhosphorIconsRegular.hourglass, size: 20, color: c.text),
          const SizedBox(width: 8),
          Expanded(child: Text("Today's limit", style: DgText.title(color: c.text))),
          if (plan.gamingMode)
            Container(
              height: 24,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(999)),
              child: Row(children: [
                Icon(PhosphorIconsRegular.gameController, size: 14, color: c.text),
                const SizedBox(width: 4),
                Text('Gaming Mode', style: DgText.caption(color: c.text).copyWith(fontWeight: FontWeight.w600)),
              ]),
            ),
        ]),
        for (final b in bars) ...[
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: Text(b.$1, style: DgText.body(color: c.muted))),
            Text(b.$2, style: DgText.body(color: c.text).copyWith(fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 6),
          DgProgressBar(value: b.$3, color: b.$4),
        ],
        const SizedBox(height: 10),
        Text(note, style: DgText.caption(color: c.muted)),
        if (reason != null) ...[const SizedBox(height: 4), Text(reason, style: DgText.caption(color: c.muted))],
      ]),
    );
  }
}

class _ChartCard extends StatefulWidget {
  const _ChartCard({required this.days});

  final List<DayScore> days;

  @override
  State<_ChartCard> createState() => _ChartCardState();
}

class _ChartCardState extends State<_ChartCard> {
  int? _selected; // tapped point (index in points): its tooltip stays until another tap

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final days = widget.days;
    final points = <FlSpot>[
      for (var i = 0; i < days.length; i++)
        if (days[i].focusScore != null) FlSpot(i.toDouble(), days[i].focusScore!.toDouble()),
    ];
    // Day 1: only today exists → empty state.
    final hasChart = points.length >= 2;
    final labels = chartDayLabels(days);
    final bar = LineChartBarData(
      spots: points,
      color: c.primary,
      barWidth: 2.5,
      isCurved: false,
      dotData: FlDotData(
        getDotPainter: (spot, _, _, index) => FlDotCirclePainter(
          radius: index == points.length - 1 ? 5 : 3,
          color: c.primary,
          strokeWidth: 2,
          strokeColor: c.surface,
        ),
      ),
    );
    return DgCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Last 7 days', style: DgText.title(color: c.text))),
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: c.soft, borderRadius: BorderRadius.circular(4), border: Border.all(color: c.lineStrong)),
          ),
          const SizedBox(width: 6),
          Text('Healthy zone 61+', style: DgText.caption(color: c.muted)),
        ]),
        const SizedBox(height: 12),
        if (hasChart) ...[
          Semantics(
            label: 'Focus Score for the last 7 days, today ${points.last.y.round()}',
            child: SizedBox(
              height: 120,
              child: LineChart(
                LineChartData(
                  minX: -0.5,
                  maxX: 6.5,
                  minY: 0,
                  maxY: 100,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: true, border: Border(bottom: BorderSide(color: c.line))),
                  titlesData: const FlTitlesData(show: false),
                  // Tap (or hold) a point → its day and Focus Score.
                  lineTouchData: LineTouchData(
                    handleBuiltInTouches: false,
                    touchCallback: (event, response) {
                      if (event is! FlTapUpEvent) return;
                      final i = response?.lineBarSpots?.firstOrNull?.spotIndex;
                      setState(() => _selected = (i == null || i == _selected) ? null : i);
                    },
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => c.raised,
                      tooltipBorder: BorderSide(color: c.lineStrong),
                      tooltipBorderRadius: BorderRadius.circular(10),
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItems: (spots) => [
                        for (final s in spots)
                          LineTooltipItem(
                            '${labels[s.x.toInt()]}\n',
                            DgText.caption(color: c.muted),
                            children: [TextSpan(text: '${s.y.round()}', style: DgText.label(color: c.text))],
                          ),
                      ],
                    ),
                  ),
                  rangeAnnotations: RangeAnnotations(horizontalRangeAnnotations: [
                    HorizontalRangeAnnotation(y1: 61, y2: 100, color: c.soft),
                  ]),
                  extraLinesData: ExtraLinesData(horizontalLines: [
                    HorizontalLine(y: 61, color: c.lineStrong, strokeWidth: 1, dashArray: [4, 4]),
                  ]),
                  showingTooltipIndicators: [
                    if (_selected != null && _selected! < points.length)
                      ShowingTooltipIndicators([LineBarSpot(bar, 0, points[_selected!])]),
                  ],
                  lineBarsData: [bar],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(children: [
            for (final l in labels) Expanded(child: Text(l, textAlign: TextAlign.center, style: DgText.caption(color: c.muted))),
          ]),
        ] else
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
            child: Center(
              child: Column(children: [
                IconTile(icon: PhosphorIconsRegular.chartLine, size: 56, radius: 999, iconSize: 28),
                const SizedBox(height: 8),
                Text("We're learning your rhythm", style: DgText.label(color: c.text)),
                const SizedBox(height: 4),
                Text('Your chart starts tomorrow. Each day adds one point.', textAlign: TextAlign.center, style: DgText.body(color: c.muted)),
              ]),
            ),
          ),
      ]),
    );
  }
}

class _TasksCard extends StatelessWidget {
  const _TasksCard({required this.done, required this.total, required this.baseline});

  final int done;
  final int total;
  final bool baseline;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    final left = total - done;
    final note = baseline
        ? 'Tasks are optional until day 4.'
        : total == 0
            ? 'Add 3 tasks to unlock your apps in the morning.'
            : left == 0
                ? 'All done for today.'
                : '$left task${left == 1 ? '' : 's'} left for today.';
    return DgCard(
      onTap: () => context.go(Routes.tasks),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(PhosphorIconsRegular.listChecks, size: 20, color: c.secondary),
          const SizedBox(width: 8),
          Expanded(child: Text('Tasks done', style: DgText.title(color: c.text))),
          Text(total == 0 ? 'No tasks yet' : '$done of $total', style: DgText.body(color: c.text).copyWith(fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 10),
        DgProgressBar(value: total == 0 ? 0 : done / total, height: 4),
        const SizedBox(height: 10),
        Text(note, style: DgText.caption(color: c.muted)),
      ]),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.title, required this.done});

  final String title;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return DgCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const IconTile(icon: PhosphorIconsRegular.sneakerMove),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text("TODAY'S CHALLENGE", style: DgText.overline(color: c.muted)),
              const SizedBox(height: 2),
              Text(title, style: DgText.title(color: c.text)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        done
            ? Row(children: [
                Icon(PhosphorIconsFill.checkCircle, size: 20, color: c.healthyInk),
                const SizedBox(width: 6),
                Text('Done today', style: DgText.label(color: c.healthyInk)),
              ])
            : DgButton(label: 'Mark as done', expand: false, onPressed: context.read<DashboardCubit>().toggleChallenge),
      ]),
    );
  }
}

class _LoadingCards extends StatelessWidget {
  const _LoadingCards();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: const Column(children: [
        DgCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Skeleton(width: 80, height: 10),
            SizedBox(height: 12),
            Row(children: [
              Skeleton(width: 132, height: 132, radius: 999),
              SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Skeleton(width: 92, height: 28, radius: 999),
                  SizedBox(height: 10),
                  Skeleton(height: 14),
                  SizedBox(height: 10),
                  Skeleton(width: 100, height: 14),
                ]),
              ),
            ]),
          ]),
        ),
        SizedBox(height: 12),
        DgCard(child: Column(children: [Skeleton(height: 14), SizedBox(height: 12), Skeleton(height: 8, radius: 999)])),
        SizedBox(height: 12),
        DgCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Skeleton(width: 100, height: 14), SizedBox(height: 12), Skeleton(height: 120)])),
      ]),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return DgCard(
      child: Column(children: [
        Text(message, style: DgText.body(color: context.dg.text)),
        const SizedBox(height: 12),
        DgButton(label: 'Try again', expand: false, onPressed: context.read<DashboardCubit>().load),
      ]),
    );
  }
}
