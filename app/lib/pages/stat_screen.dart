import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';

import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/empty_state.dart';
import 'package:trale/widget/stats_range_dialog.dart';
import 'package:trale/widget/stats_widgets_list.dart';

/// Stats screen widget.
class StatsScreen extends StatefulWidget {
  /// Constructor.
  const StatsScreen({super.key, required this.onLog});

  /// Opens the sheet to log a weight.
  final VoidCallback onLog;

  @override
  State<StatsScreen> createState() => _StatsScreen();
}

class _StatsScreen extends State<StatsScreen>
    with SingleTickerProviderStateMixin {
  late final Stream<List<Measurement>> _measurementStream;

  Timer? _bannerTimer;
  late final AnimationController _bannerController;

  @override
  void initState() {
    super.initState();
    _measurementStream = MeasurementDatabase().streamController.stream;

    _bannerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      final TraleNotifier notifier = Provider.of<TraleNotifier>(
        context,
        listen: false,
      );
      if (!notifier.showStatsHintBanner) {
        return;
      }
      _bannerTimer?.cancel();
      _bannerTimer = Timer(const Duration(seconds: 3), () {
        if (!mounted) {
          return;
        }
        _bannerController.forward();
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bannerController.duration = QPTheme.of(context)!.transitionDuration.normal;
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget statsScreen(BuildContext context) {
      final MeasurementStats stats = MeasurementStats();
      final TraleNotifier notifier = Provider.of<TraleNotifier>(
        context,
        listen: false,
      );
      final String fromStr = notifier
          .dateFormat(context)
          .format(stats.fromDate);
      final String toStr = notifier.dateFormat(context).format(stats.toDate);

      final DateTime dbFirstDate = MeasurementDatabase().firstDate;
      final DateTime today = DateTime.now();
      const double minVal = 0;
      final double maxVal = today
          .difference(dbFirstDate)
          .inDays
          .clamp(1, 1 << 30)
          .toDouble();
      final double fromVal = stats.fromDate
          .difference(dbFirstDate)
          .inDays
          .clamp(0, maxVal.toInt())
          .toDouble();
      final double toVal = stats.toDate
          .difference(dbFirstDate)
          .inDays
          .clamp(0, maxVal.toInt())
          .toDouble();

      final int animationDurationInMilliseconds = QPTheme.of(
        context,
      )!.transitionDuration.slow.inMilliseconds;
      final AppLocalizations l10n = context.l10n;

      return CustomScrollView(
        scrollCacheExtent: ScrollCacheExtent.pixels(
          MediaQuery.of(context).size.height,
        ),
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Consumer<TraleNotifier>(
              builder: (BuildContext ctx, TraleNotifier n, Widget? _) {
                final String sourceName = n.statsUseInterpolation
                    ? l10n.interpolation
                    : l10n.measurements;
                return SizeTransition(
                  sizeFactor: CurvedAnimation(
                    parent: _bannerController,
                    curve: Curves.easeOut,
                  ),
                  alignment: AlignmentDirectional.topStart,
                  child: !n.showStatsHintBanner
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: EdgeInsets.fromLTRB(
                            QPTheme.of(ctx)!.padding,
                            QPTheme.of(ctx)!.padding,
                            QPTheme.of(ctx)!.padding,
                            0,
                          ),
                          child: Dismissible(
                            key: const Key('stats_hint_banner'),
                            direction: DismissDirection.horizontal,
                            onDismissed: (DismissDirection direction) {
                              n.showStatsHintBanner = false;
                            },
                            child: Material(
                              elevation: 0,
                              borderRadius: BorderRadius.circular(4),
                              color: Theme.of(ctx).colorScheme.inverseSurface,
                              child: Padding(
                                padding: EdgeInsets.all(
                                  QPTheme.of(ctx)!.padding,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Icon(
                                      PhosphorIconsBold.info,
                                      color: Theme.of(
                                        ctx,
                                      ).colorScheme.onInverseSurface,
                                      size: 20,
                                    ),
                                    SizedBox(width: QPTheme.of(ctx)!.padding),
                                    Expanded(
                                      child: Text(
                                        l10n.statsBasisHint(
                                          sourceName: sourceName,
                                          page: l10n.trendAndChart,
                                        ),
                                        style: Theme.of(ctx)
                                            .textTheme
                                            .bodyMedium!
                                            .copyWith(
                                              color: Theme.of(
                                                ctx,
                                              ).colorScheme.onInverseSurface,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                );
              },
            ),
          ),
          SliverToBoxAdapter(
            child: QPAnimateInEffect(
              durationInMilliseconds: animationDurationInMilliseconds,
              child: Padding(
                padding: const EdgeInsets.all(QPLayout.padding),
                child: Center(
                  child: Text(
                    l10n.stats,
                    style: Theme.of(context).textTheme.sporty.headlineLarge,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: QPAnimateInEffect(
              durationInMilliseconds: animationDurationInMilliseconds,
              child: InkWell(
                onTap: () => showStatsRangeDialog(context: context),
                borderRadius: BorderRadius.circular(QPLayout.padding),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3 * QPLayout.padding,
                  ),
                  child:
                      MediaQuery.textScalerOf(context).scale(1) >=
                          AppLayout.stackedTextScale
                      ? Text(
                          '$fromStr – $toStr',
                          textAlign: TextAlign.center,
                          style: Theme.of(
                            context,
                          ).textTheme.emphasized.bodyLarge,
                        )
                      : Row(
                          children: <Widget>[
                            Text(
                              fromStr,
                              style: Theme.of(
                                context,
                              ).textTheme.emphasized.bodyLarge,
                            ),
                            Expanded(
                              child: IgnorePointer(
                                child: RangeSlider(
                                  values: RangeValues(fromVal, toVal),
                                  min: minVal,
                                  max: maxVal,
                                  divisions: maxVal.toInt(),
                                  onChanged: (_) {},
                                ),
                              ),
                            ),
                            Text(
                              toStr,
                              style: Theme.of(
                                context,
                              ).textTheme.emphasized.bodyLarge,
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            key: ValueKey<int>(stats.hashCode),
            child: const StatsWidgetsList(),
          ),
          SliverToBoxAdapter(
            child: QPAnimateInEffect(
              durationInMilliseconds: animationDurationInMilliseconds,
              child: Padding(
                padding: const EdgeInsets.all(QPLayout.padding),
                child: Center(
                  child: Text(
                    l10n.allTimeStats,
                    style: Theme.of(context).textTheme.sporty.headlineLarge,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            key: ValueKey<int>(stats.ip.hashCode),
            child: const GlobalStatsWidgetsList(),
          ),
        ],
      );
    }

    Widget statsScreenWrapper(BuildContext context) {
      return MeasurementDatabase().isEmpty
          ? SingleChildScrollView(
              child: EmptyState(
                title: context.l10n.emptyTrendsTitle,
                text: context.l10n.emptyTrendsText,
                buttonLabel: context.l10n.logFirstWeight,
                onPressed: widget.onLog,
              ),
            )
          : statsScreen(context);
    }

    return StreamBuilder<List<Measurement>>(
      stream: _measurementStream,
      builder: (BuildContext context, _) => statsScreenWrapper(context),
    );
  }
}
