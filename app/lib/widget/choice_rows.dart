import 'package:material_ui/material_ui.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/app_sheet.dart';
import 'package:trale/widget/list_rows.dart';

/// A row to choose one of several options.
class RadioRow extends StatelessWidget {
  /// Creates the row.
  const RadioRow({
    required this.title,
    required this.isSelected,
    required this.onTap,
    this.subtitle,
    this.value,
    super.key,
  });

  /// Name of the option.
  final String title;

  /// Explanation of the option.
  final String? subtitle;

  /// What the option stands for, such as a date.
  final String? value;

  /// Whether the option is in use.
  final bool isSelected;

  /// Called when the row is tapped.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      checked: isSelected,
      inMutuallyExclusiveGroup: true,
      child: AppListRow(
        leading: ExcludeSemantics(
          child: IgnorePointer(
            child: RadioGroup<bool>(
              groupValue: isSelected,
              onChanged: (_) {},
              child: const Radio<bool>(
                value: true,
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
        ),
        title: title,
        subtitle: subtitle,
        value: value,
        onTap: onTap,
      ),
    ),
  );
}

/// A row that turns something on and off; off and dimmed without [onChanged].
class SwitchRow extends StatelessWidget {
  /// Creates the row.
  const SwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    super.key,
  });

  /// What is turned on and off.
  final String title;

  /// Explanation of it.
  final String? subtitle;

  /// Whether it is on.
  final bool value;

  /// Called with the new state; null while it cannot be changed.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => AppListRow(
    title: title,
    subtitle: subtitle,
    enabled: onChanged != null,
    onTap: onChanged == null ? null : () => onChanged!(!value),
    trailing: Switch(value: value, onChanged: onChanged),
  );
}

/// A row to choose any of several options.
class CheckRow extends StatelessWidget {
  /// Creates the row.
  const CheckRow({
    required this.title,
    required this.value,
    required this.onChanged,
    super.key,
  });

  /// Name of the option.
  final String title;

  /// Whether the option is chosen.
  final bool value;

  /// Called when the row is tapped.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => AppListRow(
    title: title,
    onTap: onChanged,
    // As large as it is drawn, so that it ends at the margin.
    trailing: SizedBox.square(
      dimension: AppLayout.iconSize,
      child: Checkbox(value: value, onChanged: (_) => onChanged()),
    ),
  );
}

/// Lets the user choose one of [options] in a sheet called [title].
Future<T?> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<T> options,
  required T selected,
  required String Function(T option) labelOf,
  String? Function(T option)? subtitleOf,
}) => showAppSheet<T>(
  context: context,
  builder: (BuildContext context) => AppSheet(
    title: title,
    child: RowGroup(
      children: <Widget>[
        for (final T option in options)
          RadioRow(
            title: labelOf(option),
            subtitle: subtitleOf?.call(option),
            isSelected: option == selected,
            onTap: () => Navigator.of(context).pop(option),
          ),
      ],
    ),
  ),
);
