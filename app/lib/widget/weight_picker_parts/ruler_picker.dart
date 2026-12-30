part of '../weight_picker.dart';

/// Callback invoked when the picker value changes.
typedef ValueChangedCallback = void Function(num value);

/// Sets a weight on a ruler, with step buttons or by typing.
class RulerPicker extends StatefulWidget {
  /// Creates a [RulerPicker].
  const RulerPicker({
    required this.onValueChange,
    required this.ticksPerStep,
    required this.value,
    super.key,
  });

  /// Callback invoked on value change.
  final ValueChangedCallback onValueChange;

  /// Number of ticks per integer step.
  final int ticksPerStep;

  /// The value the picker starts at.
  final double value;

  @override
  State<RulerPicker> createState() => _RulerPickerState();
}

class _RulerPickerState extends State<RulerPicker>
    with SingleTickerProviderStateMixin {
  /// Drives the collapse of the ruler while the weight is typed.
  ///
  /// 1 means fully expanded, 0 fully collapsed. The ruler stays in the tree
  /// while collapsed ([SizeTransition] only clips it) so that it can glide to
  /// the typed value.
  late final AnimationController _collapseController;
  late final CurvedAnimation _collapse;

  /// The value the ruler points at or is gliding to.
  late double _value;

  /// Whether the value is currently being typed instead of scrolled to.
  bool _editing = false;

  RulerGrid get _grid => RulerGrid(widget.ticksPerStep);

  @override
  void initState() {
    super.initState();
    _value = _grid.valueOf(_grid.indexOf(widget.value));
    _collapseController = AnimationController(
      vsync: this,
      duration: QPLayout.transitionNormal,
      value: 1,
    );
    _collapse = CurvedAnimation(
      parent: _collapseController,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _collapse.dispose();
    _collapseController.dispose();
    super.dispose();
  }

  void _setValue(double value) {
    setState(() => _value = value);
    widget.onValueChange(value);
  }

  void _startEditing() {
    setState(() => _editing = true);
    _collapseController.reverse();
  }

  void _commitEditing(double? value) {
    // Dismissing the dialog with the keyboard open releases the focus, which
    // commits — by then neither this state nor the dialog around it is still
    // there to be told about a new value.
    if (!mounted) {
      return;
    }
    setState(() => _editing = false);
    _collapseController.forward();
    // Invalid input: fall back to what the ruler still points at, so that
    // the dialog never keeps a draft the user cannot see any more.
    _setValue(value ?? _value);
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      QPWidgetGroup(
        // The bottom margin is dropped: the step buttons below supply the
        // whole gap themselves.
        padding: const EdgeInsets.only(top: QPLayout.smallPadding),
        children: <Widget>[
          AnimatedBuilder(
            animation: _collapse,
            builder: (BuildContext context, _) => _valueBar(context),
          ),
          SizeTransition(
            sizeFactor: _collapse,
            alignment: AlignmentDirectional.topStart,
            child: _ruler(context),
          ),
        ],
      ),
      // The steppers are part of the ruler and collapse along with it: while
      // typing, the keyboard offers the same fine adjustment.
      SizeTransition(
        sizeFactor: _collapse,
        alignment: AlignmentDirectional.topStart,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: QPLayout.smallPadding),
          child: RulerStepButtons(
            value: _value,
            grid: _grid,
            onStep: (int ticks) => _setValue(_grid.step(_value, ticks)),
          ),
        ),
      ),
    ],
  );

  Widget _valueBar(BuildContext context) {
    // With the ruler collapsed the bar is no longer a tile stacked on top of
    // it, so it morphs from the flush tile corners into the pill shape a
    // standalone element has in this design.
    final ShapeBorder shape = ShapeBorder.lerp(
      const StadiumBorder(),
      QPLayout.innerBorderShape,
      _collapse.value,
    )!;
    return QPGroupedWidget(
      color: Theme.of(context).colorScheme.secondary,
      shape: shape,
      child: _WeightValueField(
        value: _value,
        ticksPerStep: widget.ticksPerStep,
        shape: shape,
        editing: _editing,
        onEditingStarted: _startEditing,
        onDraftChanged: widget.onValueChange,
        onCommitted: _commitEditing,
      ),
    );
  }

  Widget _ruler(BuildContext context) {
    final TraleUnit unit = Provider.of<TraleNotifier>(
      context,
      listen: false,
    ).unit;
    return QPGroupedWidget(
      color: Theme.of(context).colorScheme.surfaceBright,
      child: Listener(
        onPointerDown: (_) => FocusScope.of(context).unfocus(),
        child: Container(
          // Dialogs ask for a width, which a scrollable cannot tell.
          width: MediaQuery.sizeOf(context).width,
          padding: const EdgeInsets.only(bottom: QPLayout.smallPadding),
          child: HorizontalRuler(
            value: _value,
            grid: _grid,
            semanticLabel: context.l10n.weight,
            formatValue: (double value) =>
                '${_grid.format(value)} ${unit.name}',
            onChanged: _setValue,
          ),
        ),
      ),
    );
  }
}
