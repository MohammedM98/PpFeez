import 'package:material_ui/material_ui.dart';

import '../../l10n/strings_ar.dart';

/// Content of a bottom sheet that ends with one confirm button.
class BottomSheetConfirm extends StatelessWidget {
  const BottomSheetConfirm({
    super.key,
    required this.title,
    required this.child,
    required this.confirmLabel,
    required this.onConfirm,
    this.busy = false,
  });
  final String title;
  final Widget child;
  final String confirmLabel;

  /// Null disables the button.
  final VoidCallback? onConfirm;
  final bool busy;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          child,
          const SizedBox(height: 20),
          FilledButton(
            onPressed: busy ? null : onConfirm,
            child: busy
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Text(confirmLabel),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: const Text(S.cancel),
          ),
        ],
      ),
    ),
  );
}

/// Shows a sheet sized to its content, scrollable when the text is enlarged.
Future<T?> showAppSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: builder,
    );
