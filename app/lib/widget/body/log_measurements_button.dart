import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/widget/log/log_sheet.dart';

/// Opens the log sheet with the measurements.
class LogMeasurementsButton extends StatelessWidget {
  /// Creates the button.
  const LogMeasurementsButton({super.key});

  @override
  Widget build(BuildContext context) => ElevatedButton.icon(
    onPressed: () => showLogSheet(context, side: LogSide.measurements),
    icon: const Icon(PhosphorIconsBold.plus),
    label: Text(context.l10n.logMeasurements),
  );
}
