import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/theme/app_layout.dart';
import 'package:trale/widget/ruler/horizontal_ruler_painter.dart';
import 'package:trale/widget/ruler/ruler_grid.dart';
import 'package:trale/widget/ruler/ruler_painting.dart';
import 'package:trale/widget/ruler/tick_snap_physics.dart';

/// A ruler with a pointer in its middle.
///
/// Dragging it sets a value on [grid]; without [onChanged] it only shows one.
/// Pair it with `RulerStepButtons`, which do the same with taps.
class HorizontalRuler extends StatefulWidget {
  /// Creates a ruler pointing at [value].
  const HorizontalRuler({
    required this.value,
    required this.grid,
    required this.semanticLabel,
    required this.formatValue,
    this.onChanged,
    this.trend,
    super.key,
  });

  /// The value the pointer is at.
  final double value;

  /// The values that can be set.
  final RulerGrid grid;

  /// What the ruler shows, for screen readers.
  final String semanticLabel;

  /// Writes a value with its unit, for screen readers.
  final String Function(double value) formatValue;

  /// Called for every tick a drag passes.
  final ValueChanged<double>? onChanged;

  /// Where to mark the trend, if it is known.
  final double? trend;

  @override
  State<HorizontalRuler> createState() => _HorizontalRulerState();
}

class _HorizontalRulerState extends State<HorizontalRuler> {
  /// Glides over more ticks than this would only blur.
  static const int _maxGlideTicks = 40;

  late final ScrollController _controller;

  /// The tick at the pointer.
  late int _index;

  /// The tick a glide is heading for, which reports nothing on its way.
  int? _glideTarget;

  int get _valueIndex => widget.grid.indexOf(widget.value);

  @override
  void initState() {
    super.initState();
    _index = _valueIndex;
    _controller = ScrollController(
      initialScrollOffset: _index * RulerLayout.tickSpacing,
    )..addListener(_onScroll);
  }

  @override
  void didUpdateWidget(HorizontalRuler oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.grid != widget.grid ||
        _valueIndex != (_glideTarget ?? _index)) {
      _glideTarget = _valueIndex;
      WidgetsBinding.instance.addPostFrameCallback((_) => _glide());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    final int index = (_controller.offset / RulerLayout.tickSpacing).round();
    if (index == _index) {
      return;
    }
    _index = index;
    HapticFeedback.selectionClick();
    if (_glideTarget == null) {
      widget.onChanged!(widget.grid.valueOf(index));
    }
  }

  Future<void> _glide() async {
    final int? target = _glideTarget;
    if (!mounted || target == null || !_controller.hasClients) {
      return;
    }
    final double offset = target * RulerLayout.tickSpacing;
    final Duration duration = motionDuration(context, AppMotion.glide);
    if (duration == Duration.zero || (target - _index).abs() > _maxGlideTicks) {
      _controller.jumpTo(offset);
    } else {
      await _controller.animateTo(
        offset,
        duration: duration,
        curve: Curves.easeOutCubic,
      );
    }
    if (_glideTarget == target) {
      _glideTarget = null;
    }
  }

  /// A finger on the ruler stops a glide where it is.
  void _stopGlide() {
    if (_glideTarget != null) {
      _glideTarget = null;
      widget.onChanged!(widget.grid.valueOf(_index));
    }
  }

  void _step(int ticks) =>
      widget.onChanged!(widget.grid.step(widget.value, ticks));

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.onChanged != null;
    final bool canDecrease = enabled && _valueIndex > 0;
    String valueAt(int ticks) =>
        widget.formatValue(widget.grid.step(widget.value, ticks));
    return Semantics(
      container: true,
      slider: enabled,
      label: widget.semanticLabel,
      value: widget.formatValue(widget.value),
      increasedValue: enabled ? valueAt(1) : null,
      decreasedValue: canDecrease ? valueAt(-1) : null,
      onIncrease: enabled ? () => _step(1) : null,
      onDecrease: canDecrease ? () => _step(-1) : null,
      child: ExcludeSemantics(
        child: enabled ? _draggable(context) : _readOnly(context),
      ),
    );
  }

  HorizontalRulerPainter _painter(
    BuildContext context,
    double Function() position, {
    Listenable? repaint,
  }) => HorizontalRulerPainter(
    grid: widget.grid,
    position: position,
    trend: widget.trend,
    trendLabel: context.l10n.rulerTrend,
    style: RulerStyle.of(
      context,
      label: Theme.of(context).textTheme.bodyLarge!,
    ),
    repaint: repaint,
  );

  Widget _readOnly(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(end: widget.value * widget.grid.ticksPerStep),
    duration: motionDuration(context, AppMotion.glide),
    curve: Curves.easeOutCubic,
    builder: (BuildContext context, double position, _) {
      final HorizontalRulerPainter painter = _painter(context, () => position);
      return CustomPaint(
        size: Size(double.infinity, painter.height),
        painter: painter,
      );
    },
  );

  Widget _draggable(BuildContext context) {
    final HorizontalRulerPainter painter = _painter(
      context,
      () =>
          (_controller.hasClients
              ? _controller.offset
              : _controller.initialScrollOffset) /
          RulerLayout.tickSpacing,
      repaint: _controller,
    );
    return SizedBox(
      height: painter.height,
      child: CustomPaint(painter: painter, child: _scrollable()),
    );
  }

  /// An empty list as long as the ruler, which has no upper end.
  Widget _scrollable() => Listener(
    onPointerDown: (_) => _stopGlide(),
    child: LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) =>
          ListView.builder(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            // One tick fits between the two halves, the pointer in its middle.
            padding: EdgeInsets.symmetric(
              horizontal: (constraints.maxWidth - RulerLayout.tickSpacing) / 2,
            ),
            physics: const TickSnapPhysics(
              snapSize: RulerLayout.tickSpacing,
              parent: ClampingScrollPhysics(),
            ),
            itemExtent: RulerLayout.tickSpacing,
            itemBuilder: (_, _) => const SizedBox.shrink(),
          ),
    ),
  );
}
