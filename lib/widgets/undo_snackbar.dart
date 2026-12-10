import 'dart:async';

import 'package:flutter/material.dart';

import '../gen/app_localizations.dart';

/// Shows a snackbar with an Undo action for a reversible removal.
///
/// [onUndo] runs when the user taps Undo. The caller captures everything
/// needed to restore before the removal, because the snackbar may outlive
/// the widget that created it.
void showUndoSnackBar(
  BuildContext context, {
  required String message,
  required FutureOr<void> Function() onUndo,
}) {
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: l?.undo ?? 'Undo',
          onPressed: () => unawaited(Future<void>.sync(onUndo)),
        ),
      ),
    );
}
