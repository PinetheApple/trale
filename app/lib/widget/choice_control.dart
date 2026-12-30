import 'package:material_ui/material_ui.dart';
import 'package:trale/theme/app_layout.dart';

/// One of a few options, all visible on a filled bar.
class SegmentedControl<T> extends StatelessWidget {
  /// Creates the control.
  const SegmentedControl({
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    super.key,
  });

  /// The options from start to end.
  final List<T> options;

  /// The option in use.
  final T selected;

  /// Name of an option.
  final String Function(T option) labelOf;

  /// Called with the option that was tapped; null while none can be chosen.
  final ValueChanged<T>? onSelected;

  @override
  Widget build(BuildContext context) => onSelected == null
      ? Opacity(opacity: AppLayout.disabledOpacity, child: _bar(context))
      : _bar(context);

  Widget _bar(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppLayout.controlRadius),
      child: Padding(
        padding: const EdgeInsets.all(AppLayout.segmentInset),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (final T option in options)
                Expanded(child: _segment(context, option)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _segment(BuildContext context, T option) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool active = option == selected;
    return _Choice(
      active: active,
      label: labelOf(option),
      color: colors.onSurface,
      onTap: onSelected == null ? null : () => onSelected!(option),
      decoration: ShapeDecoration(
        color: active ? colors.surfaceContainerLow : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppLayout.innerRadius),
          side: active
              ? BorderSide(color: colors.primary, width: AppLayout.outline)
              : BorderSide.none,
        ),
      ),
    );
  }
}

/// The period of a chart, the one in use underlined.
class PeriodTabs<T> extends StatelessWidget {
  /// Creates the tabs.
  const PeriodTabs({
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.semanticsLabelOf,
    required this.onSelected,
    super.key,
  });

  /// The periods from start to end.
  final List<T> options;

  /// The period in use.
  final T selected;

  /// Name of a period, as short as possible.
  final String Function(T option) labelOf;

  /// Name of a period for screen readers.
  final String Function(T option) semanticsLabelOf;

  /// Called with the period that was tapped.
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      for (final T option in options) Expanded(child: _tab(context, option)),
    ],
  );

  Widget _tab(BuildContext context, T option) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool active = option == selected;
    return Stack(
      alignment: Alignment.bottomCenter,
      children: <Widget>[
        _Choice(
          active: active,
          label: labelOf(option),
          semanticsLabel: semanticsLabelOf(option),
          color: active ? colors.onSurface : colors.onSurfaceVariant,
          onTap: () => onSelected(option),
          decoration: const ShapeDecoration(shape: StadiumBorder()),
        ),
        if (active)
          Positioned(
            bottom: AppLayout.spaceSm,
            child: ColoredBox(
              color: colors.primary,
              child: SizedBox.fromSize(size: AppLayout.tabUnderline),
            ),
          ),
      ],
    );
  }
}

/// A tappable option that tells screen readers whether it is in use.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.active,
    required this.label,
    required this.color,
    required this.decoration,
    required this.onTap,
    this.semanticsLabel,
  });

  final bool active;
  final String label;
  final String? semanticsLabel;
  final Color color;
  final ShapeDecoration decoration;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: active,
      inMutuallyExclusiveGroup: true,
      child: Ink(
        decoration: decoration,
        child: InkWell(
          onTap: onTap,
          customBorder: decoration.shape,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppLayout.touchTarget),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: AppLayout.spaceXs),
            // Shrinks a label that is too wide instead of breaking its word.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                semanticsLabel: semanticsLabel,
                style: (active ? text.titleSmall : text.bodyMedium)!.copyWith(
                  color: color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
