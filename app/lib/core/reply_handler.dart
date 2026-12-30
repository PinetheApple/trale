import 'dart:async';

import 'package:quantumphysique/quantumphysique.dart' show QPAppLogger;
import 'package:trale/core/app_system.dart';
import 'package:trale/core/app_texts.dart';
import 'package:trale/core/bidi.dart';
import 'package:trale/core/goal_milestones.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/milestone.dart';
import 'package:trale/core/milestone_database.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/reply.dart';
import 'package:trale/core/today_summary.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/typed_weight.dart';
import 'package:trale/core/typo.dart';
import 'package:trale/widget/log/typo_question.dart';
import 'package:trale/widget/today/sentence_text.dart';
import 'package:trale/widget/weight_texts.dart';

/// Stores the weights typed in the reminder, by the rules of the log sheet.
///
/// Only the engine that has the diary open may use it.
class ReplyHandler {
  /// Creates the handler; [onStored] runs after a change, before its answer.
  ReplyHandler(this._notifier, {required Future<void> Function() onStored})
    : _onStored = onStored;

  final TraleNotifier _notifier;
  final Future<void> Function() _onStored;

  Future<void> _work = Future<void>.value();

  /// Works through all replies that wait, one at a time.
  Future<void> handleAll() => _work = _work.then((_) => _handleWaiting());

  Future<void> _handleWaiting() async {
    final AppSystem system = AppSystem();
    for (
      List<Reply> replies = await system.replies();
      replies.isNotEmpty;
      replies = await system.replies()
    ) {
      final AppTexts texts = await AppTexts.load(_notifier);
      for (final Reply reply in replies) {
        final ReplyAnswer? answer = await _handleSafely(reply, texts);
        if (answer == null) {
          await system.remindAgain();
        } else {
          await system.showAnswer(answer);
        }
        // Last, as until then the reply is the only trace of what was typed.
        await system.removeReply(reply.id);
      }
    }
  }

  Future<ReplyAnswer?> _handleSafely(Reply reply, AppTexts texts) async {
    try {
      return await handle(reply, texts);
    } catch (e) {
      QPAppLogger.error('Failed to handle a reply', tag: 'Reply', error: e);
      return _failed(reply, texts.l10n);
    }
  }

  /// Does what [reply] says and returns what to tell the user, null if the
  /// reminder is to come back.
  Future<ReplyAnswer?> handle(Reply reply, AppTexts texts) async =>
      switch (reply) {
        TypedReply() => switch (_read(reply)) {
          UnreadableWeight() => _unreadable(reply, texts.l10n),
          UnlikelyWeight(:final double weight, :final Typo typo) => _question(
            weight,
            typo,
            reply.date,
            texts.l10n,
          ),
          LikelyWeight(:final double weight) => await _store(
            reply,
            Measurement(weight: weight, date: reply.date),
            texts,
          ),
        },
        ConfirmedReply() => await _store(
          reply,
          Measurement(weight: reply.weight, date: reply.date),
          texts,
        ),
        UndoReply() => await _undo(reply, texts.l10n),
      };

  TypedWeight _read(TypedReply reply) => TypedWeight.read(
    reply.text,
    unit: _notifier.unit,
    precision: _notifier.unitPrecision,
    reference: MeasurementDatabase().closestTo(reply.date)?.weight,
  );

  ReplyAnswer _unreadable(TypedReply reply, AppLocalizations l10n) =>
      ReplyAnswer(
        title: l10n.notSavedYet,
        body: l10n.replyNotRead(
          text: reply.text,
          example: _notifier.weightText(
            _notifier.onGrid(Preferences().defaultUserWeight),
            showUnit: false,
          ),
        ),
        buttons: <AnswerButton>[(label: l10n.logWeight, reply: null)],
        isQuestion: true,
      );

  ReplyAnswer _question(
    double weight,
    Typo typo,
    DateTime date,
    AppLocalizations l10n,
  ) {
    String short(double weight, {bool showUnit = false}) =>
        _notifier.weightText(weight, showUnit: showUnit, trailingZeros: false);
    final double? reference = _notifier.trendOnly
        ? null
        : MeasurementDatabase().closestTo(date)?.weight;
    return ReplyAnswer(
      title: l10n.notSavedYet,
      body: typoText(
        l10n,
        typo,
        shown: short(weight, showUnit: true),
        reference: reference == null ? null : short(reference, showUnit: true),
        format: short,
      ),
      buttons: <AnswerButton>[
        if (typo.suggestion case final double suggestion)
          (
            label: l10n.useWeight(weight: short(suggestion)),
            reply: ConfirmedReply.json(
              weight: _notifier.onGrid(suggestion),
              date: date,
            ),
          ),
        (
          label: l10n.keepWeight(weight: short(weight)),
          reply: ConfirmedReply.json(weight: weight, date: date),
        ),
        (label: l10n.changeIt, reply: null),
      ],
      isQuestion: true,
    );
  }

  Future<ReplyAnswer> _store(
    Reply reply,
    Measurement measurement,
    AppTexts texts,
  ) async {
    final AppLocalizations l10n = texts.l10n;
    final SaveResult result = await MeasurementDatabase().insertMeasurement(
      measurement,
    );
    if (result.status == SaveStatus.failed) {
      return _failed(reply, l10n);
    }
    final SortedMeasurement entry = result.entry!;
    await _onStored();
    final String? weight = _notifier.trendOnly
        ? null
        : _notifier.weightText(entry.measurement.weight);
    // The same reply again, as the app ended before it was taken off the list.
    final bool isRepeated = entry.measurement.date.isAtSameMomentAs(
      measurement.date,
    );
    if (result.status == SaveStatus.duplicate && !isRepeated) {
      final String time = texts.time(entry.measurement.date);
      return ReplyAnswer(
        title: weight == null
            ? l10n.alreadyLoggedEntry(time: time)
            : l10n.alreadyLogged(weight: weight, time: time),
        body: _trend(l10n),
        buttons: const <AnswerButton>[],
      );
    }
    return ReplyAnswer(
      title: weight == null
          ? l10n.savedEntry
          : l10n.savedWeight(weight: weight),
      body: _trend(l10n),
      buttons: <AnswerButton>[
        (label: l10n.undo, reply: _undoOf(entry, MilestoneDatabase().latest)),
      ],
    );
  }

  Map<String, Object> _undoOf(
    SortedMeasurement entry,
    List<Milestone> reached,
  ) => UndoReply.json(
    key: entry.key as Object,
    weight: entry.measurement.weight,
    date: entry.measurement.date,
    milestones: reached.map(MilestoneDatabase().keyOf).toList(),
  );

  String _trend(AppLocalizations l10n) {
    final TodaySummary summary = TodaySummary.of(
      _notifier,
      today: DateTime.now(),
    );
    return summary.state == TodayState.current
        ? l10n.trendIsNow(weight: _notifier.weightText(summary.weight!))
        : summary.sentence!.text(l10n, _notifier);
  }

  /// Takes back the entry, unless it was changed or deleted since.
  Future<ReplyAnswer?> _undo(UndoReply reply, AppLocalizations l10n) async {
    final SortedMeasurement? entry = MeasurementDatabase().sortedMeasurements
        .where(
          (SortedMeasurement entry) =>
              entry.key == reply.key &&
              entry.measurement.weight == reply.weight &&
              entry.measurement.date.isAtSameMomentAs(reply.date),
        )
        .firstOrNull;
    if (entry == null) {
      return null;
    }
    if (!await MeasurementDatabase().deleteMeasurement(entry)) {
      return _failed(reply, l10n);
    }
    await takeBackMilestones(<Milestone>[
      for (final Milestone milestone in MilestoneDatabase().records)
        if (reply.milestones.contains(MilestoneDatabase().keyOf(milestone)))
          milestone,
    ]);
    await _onStored();
    return null;
  }

  /// Says that nothing changed, with a button to try the same again.
  ReplyAnswer _failed(Reply reply, AppLocalizations l10n) => ReplyAnswer(
    title: reply is UndoReply ? l10n.undo : l10n.notSavedYet,
    body: l10n.actionFailed,
    buttons: <AnswerButton>[
      switch (reply) {
        TypedReply(:final String text, :final DateTime date) => (
          label: l10n.saveWeight(weight: isolated(text)),
          reply: TypedReply.json(text: text, date: date),
        ),
        ConfirmedReply(:final double weight, :final DateTime date) => (
          label: l10n.saveWeight(weight: _notifier.weightText(weight)),
          reply: ConfirmedReply.json(weight: weight, date: date),
        ),
        UndoReply() => (
          label: l10n.undo,
          reply: UndoReply.json(
            key: reply.key,
            weight: reply.weight,
            date: reply.date,
            milestones: reply.milestones,
          ),
        ),
      },
    ],
    isQuestion: true,
  );
}
