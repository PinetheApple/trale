import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart' show Locale;
import 'package:trale/core/app_system.dart';
import 'package:trale/core/app_texts.dart';
import 'package:trale/core/bidi.dart';
import 'package:trale/core/date_words.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/print_format.dart';
import 'package:trale/core/reply.dart';
import 'package:trale/core/reply_handler.dart';
import 'package:trale/core/trale_notifier.dart';

import '../helpers/widget_test_helper.dart';

/// Holds the replies and answers in place of the native side.
class _FakeSystem extends AppSystem {
  _FakeSystem() : super.forTesting();

  final List<Reply> waiting = <Reply>[];
  final List<ReplyAnswer?> answers = <ReplyAnswer?>[];

  @override
  Future<List<Reply>> replies() async => List<Reply>.of(waiting);

  @override
  Future<void> removeReply(String id) async =>
      waiting.removeWhere((Reply reply) => reply.id == id);

  @override
  Future<void> showAnswer(ReplyAnswer answer) async => answers.add(answer);

  @override
  Future<void> remindAgain() async => answers.add(null);

  @override
  Future<bool> is24Hour() async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Box<Measurement> box;
  late TraleNotifier notifier;
  late ReplyHandler handler;
  late _FakeSystem system;

  final DateTime typedAt = DateTime(2026, 12, 13, 7, 1, 5);
  late final AppTexts texts = AppTexts(
    l10n: lookupAppLocalizations(const Locale('en')),
    words: DateWords(
      locale: 'en',
      format: TraleDatePrintFormat.systemDefault,
      today: typedAt,
    ),
    is24Hour: true,
  );

  setUpAll(() async {
    await initializeDateFormatting();
    Hive.registerAdapter(MeasurementAdapter());
  });

  setUp(() async {
    notifier = await setUpWidgetTestDependencies();
    // Given its bytes, a box stays in memory.
    box = await Hive.openBox<Measurement>('reply_test', bytes: Uint8List(0));
    await box.add(Measurement(weight: 81.5, date: DateTime(2026, 12, 12, 7)));
    MeasurementDatabase.testInstance = MeasurementDatabase.forTesting(box);
    AppSystem.testInstance = system = _FakeSystem();
    handler = ReplyHandler(notifier, onStored: () async {});
  });

  tearDown(() async {
    AppSystem.resetInstance();
    resetWidgetTestDependencies();
    await box.close();
  });

  Reply typed(String text) => TypedReply(id: text, text: text, date: typedAt);

  Future<ReplyAnswer?> handle(Reply reply) => handler.handle(reply, texts);

  /// What the button at [index] of [answer] sends.
  Reply tapped(ReplyAnswer answer, int index) => Reply.fromJson(
    <String, dynamic>{'id': 'tap', 'at': 0, ...answer.buttons[index].reply!},
  );

  test('stores a weight at the time it was typed, and takes it back', () async {
    final ReplyAnswer saved = (await handle(typed('81,3')))!;

    expect(withoutIsolates(saved.title), 'Saved 81.3 kg');
    expect(box.values.last.weight, 81.3);
    expect(box.values.last.date, typedAt);

    expect(await handle(tapped(saved, 0)), isNull);
    expect(box.values.map((Measurement m) => m.weight), <double>[81.5]);
  });

  test('stores a likely typo only after an answer', () async {
    final ReplyAnswer question = (await handle(typed('813')))!;

    expect(question.isQuestion, isTrue);
    expect(withoutIsolates(question.body), contains('813 kg'));
    expect(box.length, 1);

    await handle(tapped(question, 0));
    expect(box.values.last.weight, 81.3);
    expect(box.values.last.date, typedAt);
  });

  test('shows a text it cannot read again', () async {
    final ReplyAnswer answer = (await handle(typed('eighty')))!;

    expect(answer.isQuestion, isTrue);
    expect(answer.body, contains('eighty'));
    expect(box.length, 1);
  });

  test('undo leaves an entry that was changed since', () async {
    final ReplyAnswer saved = (await handle(typed('81.3')))!;
    await MeasurementDatabase().replaceMeasurement(
      MeasurementDatabase().sortedMeasurements.first,
      Measurement(weight: 80.9, date: typedAt),
    );

    await handle(tapped(saved, 0));

    expect(box.values.last.weight, 80.9);
  });

  test('a reply left in the queue by a crash is stored once', () async {
    final Reply reply = typed('81.3');
    // Stored, but the process ended before the reply was removed.
    await handle(reply);
    system.waiting.add(reply);

    await Future.wait(<Future<void>>[handler.handleAll(), handler.handleAll()]);

    expect(box.length, 2);
    expect(system.waiting, isEmpty);
    expect(withoutIsolates(system.answers.single!.title), 'Saved 81.3 kg');
    expect(system.answers.single!.buttons, hasLength(1));
  });
}
