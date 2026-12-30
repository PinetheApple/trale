import 'package:material_ui/material_ui.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/theme/app_text_theme.dart';

/// The days of a month, with a dot at those with an entry.
class CalendarMonth extends StatelessWidget {
  /// Creates the days of the month [month] is in.
  const CalendarMonth({
    required this.month,
    required this.selected,
    required this.isEnabled,
    required this.hasEntry,
    required this.onSelected,
    super.key,
  });

  /// A day of the month.
  final DateTime month;

  /// The chosen day, which may be of another month.
  final DateTime selected;

  /// Whether a day can be chosen.
  final bool Function(DateTime day) isEnabled;

  /// Whether a day has an entry.
  final bool Function(DateTime day) hasEntry;

  /// Called with the day that was tapped.
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final MaterialLocalizations localizations = MaterialLocalizations.of(
      context,
    );
    final int first = localizations.firstDayOfWeekIndex;
    final int blanks = DateUtils.firstDayOffset(
      month.year,
      month.month,
      localizations,
    );
    final int days = DateUtils.getDaysInMonth(month.year, month.month);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppLayout.fieldPadding,
        0,
        AppLayout.fieldPadding,
        AppLayout.spaceSm,
      ),
      child: Column(
        children: <Widget>[
          _week(<Widget>[
            for (int i = 0; i < DateTime.daysPerWeek; i++)
              _weekday(
                context,
                localizations.narrowWeekdays[(first + i) %
                    DateTime.daysPerWeek],
              ),
          ]),
          for (int day = 1 - blanks; day <= days; day += DateTime.daysPerWeek)
            _week(<Widget>[
              for (int i = 0; i < DateTime.daysPerWeek; i++)
                day + i < 1 || day + i > days
                    ? const SizedBox.shrink()
                    : _Day(
                        date: DateTime(month.year, month.month, day + i),
                        calendar: this,
                      ),
            ]),
        ],
      ),
    );
  }

  Widget _week(List<Widget> children) => Row(
    children: <Widget>[
      for (final Widget child in children) Expanded(child: child),
    ],
  );

  Widget _weekday(BuildContext context, String name) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppLayout.rowPadding),
      child: Text(
        name,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall!.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}

class _Day extends StatelessWidget {
  const _Day({required this.date, required this.calendar});

  final DateTime date;
  final CalendarMonth calendar;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool isSelected = date.sameDay(calendar.selected);
    final bool isEnabled = calendar.isEnabled(date);
    final bool hasEntry = calendar.hasEntry(date);
    final String name = DateWords.of(context).day(date);
    return Semantics(
      button: true,
      enabled: isEnabled,
      selected: isSelected,
      label: hasEntry ? context.l10n.dayWithEntry(day: name) : name,
      excludeSemantics: true,
      onTap: isEnabled ? () => calendar.onSelected(date) : null,
      child: Material(
        color: isSelected ? colors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(AppLayout.innerRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isEnabled ? () => calendar.onSelected(date) : null,
          child: SizedBox(
            height: AppLayout.touchTarget,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${date.day}',
                    style: theme.textTheme.bodyLarge!.copyWith(
                      fontWeight: isSelected ? appStrongWeight : null,
                      color: isSelected
                          ? colors.onPrimary
                          : isEnabled
                          ? null
                          : colors.onSurfaceVariant.withValues(
                              alpha: AppLayout.disabledOpacity,
                            ),
                    ),
                  ),
                ),
                if (hasEntry)
                  Positioned(
                    bottom: AppLayout.calendarDotInset,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: const CircleBorder(),
                        color: isSelected ? colors.onPrimary : colors.primary,
                      ),
                      child: const SizedBox.square(
                        dimension: AppLayout.calendarDot,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
