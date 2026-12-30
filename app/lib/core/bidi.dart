import 'package:flutter/foundation.dart';

/// Keeps the parts of [number], its sign, digits and unit, in their order
/// inside right-to-left text.
String isolated(String number) => '${Unicode.LRI}$number${Unicode.PDI}';
