import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/commute.dart';

class CommuteService {
  SupabaseClient get _client => Supabase.instance.client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw Exception('You are not logged in.');
    return id;
  }

  Future<Commute> publish(Commute commute) async {
    try {
      final row = await _client
          .from('commutes')
          .insert(commute.toInsertMap())
          .select()
          .single();
      return Commute.fromMap(row);
    } on PostgrestException catch (e) {
      throw Exception('Could not publish commute: ${e.message}');
    }
  }

  /// The current user's commutes as a driver, newest departure first.
  Future<List<Commute>> myCommutes() async {
    try {
      final rows = await _client
          .from('commutes')
          .select()
          .eq('driver_id', _userId)
          .order('departure_time', ascending: false);
      return rows.map(Commute.fromMap).toList();
    } on PostgrestException catch (e) {
      throw Exception('Could not load your commutes: ${e.message}');
    }
  }

  Future<Commute> cancel(String id) async {
    try {
      // `.select()` returns the changed rows; an empty list means RLS
      // blocked the update (not the driver), which would otherwise be silent.
      final rows = await _client
          .from('commutes')
          .update({'status': 'cancelled'})
          .eq('id', id)
          .select();
      if (rows.isEmpty) throw Exception('Commute could not be cancelled.');
      return Commute.fromMap(rows.first);
    } on PostgrestException catch (e) {
      throw Exception('Could not cancel commute: ${e.message}');
    }
  }

  Future<Commute> getById(String id) async {
    try {
      final row = await _client
          .from('commutes')
          .select()
          .eq('id', id)
          .maybeSingle();
      if (row == null) throw Exception('Commute not found.');
      return Commute.fromMap(row);
    } on PostgrestException catch (e) {
      throw Exception('Could not load commute: ${e.message}');
    }
  }
}
