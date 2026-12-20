import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Turns any thrown error into text a user can read: Supabase auth errors
/// carry a `message`, and plain `Exception('...')` gets its prefix removed.
String readableError(Object error) {
  if (error is AuthException) return error.message;
  if (error is PostgrestException) return error.message;
  return error.toString().replaceFirst('Exception: ', '');
}

void showErrorSnackBar(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(readableError(error)),
      backgroundColor: Theme.of(context).colorScheme.error,
    ),
  );
}

void showInfoSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
