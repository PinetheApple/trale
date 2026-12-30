import 'package:flutter_test/flutter_test.dart';
import 'package:trale/widget/ruler/vertical_ruler_layout.dart';

void main() {
  List<double?> place(double pointer, List<double> notes) => placeRulerNotes(
    pointer: pointer,
    notes: notes,
    pointerHeight: 20,
    noteHeight: 16,
    height: 200,
  );

  test('notes stay where they are while there is room', () {
    expect(place(100, <double>[60, 150]), <double>[60, 150]);
  });

  test('notes close to the pointer move away from it and each other', () {
    expect(place(100, <double>[98, 103]), <double>[82, 118]);
    expect(place(100, <double>[95, 98]), <double>[66, 82]);
  });

  test('notes without room at an end move to the other side', () {
    expect(place(12, <double>[10, 14]), <double>[30, 46]);
    expect(place(190, <double>[195, 188]), <double>[156, 172]);
  });

  test('the ticks get coarser as the ruler covers more', () {
    RulerScale scale(double unitExtent, {int ticksPerStep = 10}) =>
        RulerScale.fitting(
          unitExtent: unitExtent,
          ticksPerStep: ticksPerStep,
          minSpacing: 4,
        );
    expect(scale(62), RulerScale.tenths);
    expect(scale(100), RulerScale.tenths);
    expect(scale(100, ticksPerStep: 20), RulerScale.twentieths);
    expect(scale(21), RulerScale.fifths);
    expect(scale(5), RulerScale.ones);
  });
}
