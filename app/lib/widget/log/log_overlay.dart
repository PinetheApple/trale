import 'package:material_ui/material_ui.dart';
import 'package:trale/widget/log/log_sheet.dart';

/// Route content that opens the log sheet and pops once it closes.
///
/// Pushed by a tapped reminder. It draws nothing itself so the screen
/// the user was last on stays visible behind the sheet.
class LogOverlay extends StatefulWidget {
  /// Constructor.
  const LogOverlay({required this.side, super.key});

  /// What the sheet starts with.
  final LogSide side;

  @override
  State<LogOverlay> createState() => _LogOverlayState();
}

class _LogOverlayState extends State<LogOverlay> {
  @override
  void initState() {
    super.initState();
    // The route's own overlay entry is not mounted before the first frame,
    // so the sheet would have nothing to push itself onto.
    WidgetsBinding.instance.addPostFrameCallback((_) => _openSheet());
  }

  Future<void> _openSheet() async {
    await showLogSheet(context, side: widget.side);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
