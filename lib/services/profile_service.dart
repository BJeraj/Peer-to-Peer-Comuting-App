import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import 'validators.dart';

class ProfileService {
  SupabaseClient get _client => Supabase.instance.client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw Exception('You are not logged in.');
    return id;
  }

  Future<Profile> getMyProfile() async {
    try {
      final row = await _client
          .from('profiles')
          .select('id, full_name, phone')
          .eq('id', _userId)
          .maybeSingle();
      // A missing row usually means the sign-up trigger failed or RLS hid it.
      if (row == null) throw Exception('Your profile could not be found.');
      return Profile.fromMap(row);
    } on PostgrestException catch (e) {
      throw Exception('Could not load profile: ${e.message}');
    }
  }

  Future<Profile> updateMyProfile({
    required String fullName,
    required String phone,
  }) async {
    try {
      // `.select()` returns the updated rows; an empty list means RLS
      // silently blocked the update, which we want to surface as an error.
      final rows = await _client
          .from('profiles')
          .update({
            'full_name': fullName.trim(),
            'phone': Validators.normalizePhone(phone),
          })
          .eq('id', _userId)
          .select('id, full_name, phone');
      if (rows.isEmpty) throw Exception('Profile was not updated.');
      return Profile.fromMap(rows.first);
    } on PostgrestException catch (e) {
      throw Exception('Could not save profile: ${e.message}');
    }
  }
}
