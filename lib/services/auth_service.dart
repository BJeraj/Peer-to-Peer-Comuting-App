import 'package:supabase_flutter/supabase_flutter.dart';

import 'validators.dart';

/// Thin wrapper around Supabase Auth so screens never talk to the SDK directly.
class AuthService {
  SupabaseClient get _client => Supabase.instance.client;

  String? get currentUserId => _client.auth.currentUser?.id;

  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  /// Returns `true` if the user is signed in straight away, `false` if
  /// Supabase requires email confirmation first (no session returned).
  ///
  /// Name and phone go into user metadata; the `on_auth_user_created`
  /// trigger copies them into `profiles`.
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'full_name': fullName.trim(),
        'phone': Validators.normalizePhone(phone),
      },
    );
    return response.session != null;
  }

  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() => _client.auth.signOut();
}
