import 'package:material_ui/material_ui.dart';

/// What the user typed or tapped in the notification of the reminder.
@immutable
sealed class Reply {
  const Reply({required this.id});

  /// Reads a reply as the native side stores it.
  factory Reply.fromJson(Map<String, dynamic> json) {
    final String id = json['id'] as String;
    DateTime date(String key) =>
        DateTime.fromMillisecondsSinceEpoch(json[key] as int);
    return switch (json['kind']) {
      ConfirmedReply._kind => ConfirmedReply(
        id: id,
        weight: (json['weight'] as num).toDouble(),
        date: date('date'),
      ),
      UndoReply._kind => UndoReply(
        id: id,
        key: json['key'] as Object,
        weight: (json['weight'] as num).toDouble(),
        date: date('date'),
        milestones: (json['milestones'] as List<dynamic>).cast<String>(),
      ),
      _ => TypedReply(
        id: id,
        text: json['text'] as String,
        date: date(json.containsKey('date') ? 'date' : 'at'),
      ),
    };
  }

  /// Tells it apart from the others that wait.
  final String id;
}

/// A weight typed by the user.
class TypedReply extends Reply {
  /// Creates the reply.
  const TypedReply({required super.id, required this.text, required this.date});

  /// What the button that tries to store [text] again stands for.
  static Map<String, Object> json({
    required String text,
    required DateTime date,
  }) => <String, Object>{'text': text, 'date': date.millisecondsSinceEpoch};

  /// The text as it was typed.
  final String text;

  /// When it was sent.
  final DateTime date;
}

/// A weight the user decided for when asked.
class ConfirmedReply extends Reply {
  /// Creates the reply.
  const ConfirmedReply({
    required super.id,
    required this.weight,
    required this.date,
  });

  static const String _kind = 'confirmed';

  /// What the button that stores [weight] in kg stands for.
  static Map<String, Object> json({
    required double weight,
    required DateTime date,
  }) => <String, Object>{
    'kind': _kind,
    'weight': weight,
    'date': date.millisecondsSinceEpoch,
  };

  /// The weight in kg.
  final double weight;

  /// When the weight was typed.
  final DateTime date;
}

/// Taking back an entry.
class UndoReply extends Reply {
  /// Creates the reply.
  const UndoReply({
    required super.id,
    required this.key,
    required this.weight,
    required this.date,
    required this.milestones,
  });

  static const String _kind = 'undo';

  /// What the button that takes back an entry stands for.
  static Map<String, Object> json({
    required Object key,
    required double weight,
    required DateTime date,
    required List<String> milestones,
  }) => <String, Object>{
    'kind': _kind,
    'key': key,
    'weight': weight,
    'date': date.millisecondsSinceEpoch,
    'milestones': milestones,
  };

  /// The key of the entry.
  final Object key;

  /// The weight of the entry in kg.
  final double weight;

  /// When the entry is from.
  final DateTime date;

  /// The keys of the milestones that came with it.
  final List<String> milestones;
}

/// A button of an answer: its [label], and the [reply] it sends, null for one
/// to type another weight.
typedef AnswerButton = ({String label, Map<String, Object>? reply});

/// What the notification says after a reply.
@immutable
class ReplyAnswer {
  /// Creates the answer.
  const ReplyAnswer({
    required this.title,
    required this.body,
    required this.buttons,
    this.isQuestion = false,
  });

  /// The first line.
  final String title;

  /// What follows.
  final String body;

  /// What the user can do next.
  final List<AnswerButton> buttons;

  /// Whether nothing is stored yet, so that it has to stay in view.
  final bool isQuestion;

  /// As the native side shows it.
  Map<String, Object> toJson() => <String, Object>{
    'title': title,
    'body': body,
    'isQuestion': isQuestion,
    'actions': <Map<String, Object>>[
      for (final AnswerButton button in buttons)
        <String, Object>{
          'label': button.label,
          'reply': ?button.reply,
          'isInput': button.reply == null,
        },
    ],
  };
}
