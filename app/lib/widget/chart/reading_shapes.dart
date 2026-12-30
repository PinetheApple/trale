import 'dart:math';
import 'dart:ui' show PathMetric;

import 'package:material_ui/material_ui.dart';

/// Shapes the readings can take: the rounded Material shapes whose rotational
/// symmetry is at most sixfold, so that their spin stays visible, and whose
/// outline is plain enough to read at the size of a dot.
final List<RoundedPolygon> _shapes = <RoundedPolygon>[
  MaterialShapes.square,
  MaterialShapes.slanted,
  MaterialShapes.arch,
  MaterialShapes.semiCircle,
  MaterialShapes.oval,
  MaterialShapes.pill,
  MaterialShapes.triangle,
  MaterialShapes.arrow,
  MaterialShapes.fan,
  MaterialShapes.diamond,
  MaterialShapes.clamShell,
  MaterialShapes.pentagon,
  MaterialShapes.gem,
  MaterialShapes.cookie4Sided,
  MaterialShapes.cookie6Sided,
  MaterialShapes.clover4Leaf,
  MaterialShapes.ghostish,
  MaterialShapes.bun,
];

/// Slowest and fastest spin of a shape, in rotations per minute.
const ({double min, double max}) _rotations = (min: 2, max: 10);

/// Shortest and longest time in seconds between two waves.
const ({double min, double max}) _rest = (min: 5, max: 10);

/// Time in seconds the wave takes to cross the chart.
const double _sweepSeconds = 1.5;

/// Longest random lag in seconds of a reading behind the wave.
const double _jitterSeconds = 0.3;

/// Time in seconds the wave takes to pass one reading.
const double _passSeconds = 0.4;

/// Steps a change of shape is drawn in, each shared by all readings.
const int _morphSteps = 24;

/// Extra angle a shape spins while it changes, as Material's indicators do.
const double _extraAngle = pi;

/// Size of a reading halfway through the wave, relative to its resting size.
const double _peakScale = 1.35;

/// Points sampled along an outline to find its area and centre.
const int _outlineSamples = 64;

/// Square the shapes are drawn in, then moved and scaled onto their dot.
const Rect _unitSquare = Rect.fromLTWH(0, 0, 1, 1);

double _between(Random random, ({double min, double max}) range) =>
    range.min + random.nextDouble() * (range.max - range.min);

/// Size of a reading [progress] through the wave, relative to its resting
/// size.
double waveScale(double progress) => 1 + (_peakScale - 1) * sin(pi * progress);

/// The outline of a shape, with the centre it spins around and the scale that
/// gives it the area of a plain dot.
class ReadingOutline {
  /// Measures the outline of [shape].
  factory ReadingOutline(ShapeBorder shape) {
    final Path path = shape.getOuterPath(_unitSquare);
    double cross = 0;
    Offset sums = Offset.zero;
    for (final PathMetric metric in path.computeMetrics()) {
      Offset previous = metric.getTangentForOffset(0)!.position;
      for (int i = 1; i <= _outlineSamples; i++) {
        final Offset point = metric
            .getTangentForOffset(metric.length * i / _outlineSamples)!
            .position;
        final double c = previous.dx * point.dy - point.dx * previous.dy;
        cross += c;
        sums += (previous + point) * c;
        previous = point;
      }
    }
    // The shoelace formula: the area is half of the cross products, the
    // centroid the sums over three times them; a dot's area is pi / 4.
    return ReadingOutline._(
      path,
      sums / (3 * cross),
      sqrt(pi / (2 * cross.abs())),
    );
  }

  const ReadingOutline._(this.path, this.centroid, this.scale);

  /// Outline in a square with sides of one.
  final Path path;

  /// Centroid of the outline; lopsided shapes would wobble around the centre
  /// of their square.
  final Offset centroid;

  /// Scale that gives the outline the area of a dot's circle.
  final double scale;
}

/// The shape all readings share, and when the wave that changes it starts.
class ReadingWave {
  /// Creates the first wave.
  ReadingWave(this._random)
    : _shape = _pick(_random),
      _start = _between(_random, _rest) {
    _next = _pick(_random, _shape);
  }

  final Random _random;

  /// Counts the waves, so that a reading sees when the next one began.
  int index = 0;

  MaterialShapeBorder _shape;
  late MaterialShapeBorder _next;
  double _start;
  List<ReadingOutline?> _steps = List<ReadingOutline?>.filled(
    _morphSteps + 1,
    null,
  );

  double get _end => _start + _sweepSeconds + _jitterSeconds + _passSeconds;

  /// Whether the wave passes over the chart at [time] in seconds.
  bool isPassing(double time) => time >= _start && time < _end;

  static MaterialShapeBorder _pick(
    Random random, [
    MaterialShapeBorder? other,
  ]) {
    final MaterialShapeBorder shape = MaterialShapeBorder(
      shape: _shapes[random.nextInt(_shapes.length)],
    );
    return shape == other ? _pick(random, other) : shape;
  }

  /// Moves on to the next shape once the wave has passed every reading.
  void advance(double time) {
    if (time < _end) {
      return;
    }
    index++;
    _shape = _next;
    _next = _pick(_random, _shape);
    _steps = List<ReadingOutline?>.filled(_morphSteps + 1, null);
    _start = time + _between(_random, _rest);
  }

  /// The outline [progress] of the way to the next shape.
  ReadingOutline outlineAt(double progress) {
    final int step = (progress * _morphSteps).round();
    return _steps[step] ??= ReadingOutline(
      ShapeBorder.lerp(_shape, _next, step / _morphSteps)!,
    );
  }
}

/// The spin of one reading and when the wave reaches it.
class ReadingMotion {
  /// Creates a motion with a random spin.
  ReadingMotion(this._random)
    : _velocity = _between(_random, _rotations) * 2 * pi / 60,
      _angle = _random.nextDouble() * 2 * pi;

  final Random _random;
  final double _velocity;
  double _angle;
  int _wave = 0;
  double? _lag;

  /// How far [wave] has passed the reading at [time] in seconds, from 0 to 1;
  /// [position] is the place on the way of the wave, from 0 to 1.
  double progressAt(double time, ReadingWave wave, double position) {
    if (_wave != wave.index) {
      _angle += _extraAngle;
      _wave = wave.index;
      _lag = null;
    }
    if (time < wave._start) {
      return 0;
    }
    final double lag = _lag ??=
        _sweepSeconds * position + _random.nextDouble() * _jitterSeconds;
    return ((time - wave._start - lag) / _passSeconds).clamp(0, 1);
  }

  /// The angle at [time], with the wave [progress] past the reading.
  double angleAt(double time, double progress) =>
      _angle + _velocity * time + _extraAngle * easedMorph(progress);

  /// How far the shape has changed, with the wave [progress] past it.
  static double easedMorph(double progress) =>
      Curves.easeInOutCubic.transform(progress);
}
