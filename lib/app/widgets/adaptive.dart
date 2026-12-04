import 'package:avatar_generator/app/theme.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoDialogAction;
import 'package:material_ui/material_ui.dart';

/// Says [message] in a snack bar, in place of any before it: across the
/// bottom of a phone, and not too wide in a big window.
void showMessage(
  BuildContext context,
  String message, {
  SnackBarAction? action,
}) {
  showMessageWith(
    ScaffoldMessenger.of(context),
    MediaQuery.sizeOf(context).width,
    message,
    action: action,
  );
}

/// [showMessage] with [messenger], in a window [width] wide: for when the
/// page that asked may be gone.
void showMessageWith(
  ScaffoldMessengerState messenger,
  double width,
  String message, {
  SnackBarAction? action,
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: action,
        width: width >= 600 ? 440 : null,
      ),
    );
}

/// One button of a [showChoiceDialog].
final class DialogChoice<T> {
  const DialogChoice(
    this.label,
    this.value, {
    this.primary = false,
    this.destructive = false,
  });

  final String label;

  /// What the dialog returns when this is chosen.
  final T? value;

  /// Whether it is the one most likely wanted: filled on Android and the
  /// web, bold on Apple's systems.
  final bool primary;

  /// Whether it destroys something: red on Apple's systems.
  final bool destructive;
}

/// Asks [title] with a button for each of [choices], looking like the
/// platform's own dialogs. Returns the value of the one chosen, or null when
/// dismissed.
Future<T?> showChoiceDialog<T>(
  BuildContext context, {
  required String title,
  required String message,
  required List<DialogChoice<T>> choices,
}) {
  return showAdaptiveDialog<T>(
    context: context,
    barrierDismissible: true,
    builder: (context) => AlertDialog.adaptive(
      title: Text(title),
      content: Text(message),
      actions: [
        for (final choice in choices)
          if (isApple)
            CupertinoDialogAction(
              isDefaultAction: choice.primary,
              isDestructiveAction: choice.destructive,
              onPressed: () => Navigator.of(context).pop(choice.value),
              child: Text(choice.label),
            )
          else if (choice.primary)
            FilledButton(
              onPressed: () => Navigator.of(context).pop(choice.value),
              child: Text(choice.label),
            )
          else
            TextButton(
              onPressed: () => Navigator.of(context).pop(choice.value),
              child: Text(choice.label),
            ),
      ],
    ),
  );
}
