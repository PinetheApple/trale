import 'package:hive_ce/hive.dart';
import 'package:trale/core/iso_day.dart';

part 'milestone.g.dart';

/// A weight on the way to a goal that the trend has reached.
@HiveType(typeId: 3)
class Milestone {
  /// Creates a milestone; only the days of the dates count.
  Milestone({
    required this.weight,
    required DateTime day,
    required this.startWeight,
    required DateTime startDay,
    required this.isGoal,
  }) : day = storedDay(day),
       startDay = storedDay(startDay);

  /// Parses a [Milestone] from an entry written by [toJson].
  ///
  /// Throws a [FormatException] if anything is missing or invalid.
  factory Milestone.fromJson(Map<String, dynamic> json) {
    if (json case {
      'date': final String day,
      'weight_kg': final num weight,
      'start_date': final String startDay,
      'start_weight_kg': final num startWeight,
      'is_goal': final bool isGoal,
    } when weight > 0 && startWeight > 0) {
      if ((parseIsoDay(day), parseIsoDay(startDay)) case (
        final DateTime day,
        final DateTime startDay,
      )) {
        return Milestone(
          weight: weight.toDouble(),
          day: day,
          startWeight: startWeight.toDouble(),
          startDay: startDay,
          isGoal: isGoal,
        );
      }
    }
    throw FormatException('Invalid milestone in backup: $json');
  }

  /// The weight in kg.
  @HiveField(0)
  final double weight;

  /// The day the trend reached it.
  @HiveField(1)
  final DateTime day;

  /// The weight in kg the goal began with.
  @HiveField(2)
  final double startWeight;

  /// The day the goal began.
  @HiveField(3)
  final DateTime startDay;

  /// Whether it was the goal itself.
  @HiveField(4)
  final bool isGoal;

  /// Entry of the backup file.
  Map<String, Object> toJson() => <String, Object>{
    'date': isoDay(day),
    'weight_kg': weight,
    'start_date': isoDay(startDay),
    'start_weight_kg': startWeight,
    'is_goal': isGoal,
  };
}
