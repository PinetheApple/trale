import 'package:material_ui/material_ui.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/theme/app_layout.dart';

/// Chooses days of the week, all visible beside each other.
class DayBoxes extends StatelessWidget {
  /// Creates the boxes.
  const DayBoxes({required this.selected, required this.onChanged, super.key});

  /// The chosen weekdays as [DateTime] counts them.
  final List<int> selected;

  /// Called with other weekdays, in order.
  final ValueChanged<List<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final int first = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceLg),
      child: Row(
        spacing: AppLayout.spaceXs,
        children: <Widget>[
          for (int i = 0; i < DateTime.daysPerWeek; i++)
            Expanded(
              child: _box(
                context,
                (first + i - 1) % DateTime.daysPerWeek + DateTime.monday,
              ),
            ),
        ],
      ),
    );
  }

  Widget _box(BuildContext context, int day) {
    final ThemeData theme = Theme.of(context);
    final bool isSelected = selected.contains(day);
    final RoundedRectangleBorder shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppLayout.controlRadius),
      side: isSelected
          ? BorderSide.none
          : BorderSide(color: theme.colorScheme.outline),
    );
    return Semantics(
      label: DateWords.of(context).weekdayName(day),
      checked: isSelected,
      excludeSemantics: true,
      onTap: () => _toggle(day),
      child: Material(
        color: isSelected ? theme.colorScheme.primary : Colors.transparent,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: () => _toggle(day),
          child: Container(
            height: AppLayout.touchTarget,
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                MaterialLocalizations.of(context).narrowWeekdays[day %
                    DateTime.daysPerWeek],
                style: theme.textTheme.titleMedium!.copyWith(
                  color: isSelected
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _toggle(int day) => onChanged(<int>[
    for (int other = DateTime.monday; other <= DateTime.sunday; other++)
      if (selected.contains(other) != (other == day)) other,
  ]);
}
