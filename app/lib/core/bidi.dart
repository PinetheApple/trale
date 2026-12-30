import 'package:flutter/foundation.dart';

/// Keeps the parts of [number], its sign, digits and unit, in their order
/// inside right-to-left text.
String isolated(String number) => '${Unicode.LRI}$number${Unicode.PDI}';

/// [text] as it is typed, without what [isolated] adds.
String withoutIsolates(String text) =>
    text.replaceAll(Unicode.LRI, '').replaceAll(Unicode.PDI, '');
