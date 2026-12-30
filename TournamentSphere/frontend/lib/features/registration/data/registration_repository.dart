import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/registration.dart';

abstract class RegistrationRepository {
  Future<EntryResult> register(String eventId, {String? partnerId});
  Future<PartnerCandidate?> findPartner(String phone);
  Future<List<MyEntry>> myEntries();
  Future<void> withdraw(String entryId);
}

class SupabaseRegistrationRepository implements RegistrationRepository {
  SupabaseRegistrationRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<EntryResult> register(String eventId, {String? partnerId}) async => EntryResult.fromJson(
      await _client.rpc('register_entry', params: {'p_event': eventId, 'p_partner': partnerId}) as Map<String, dynamic>);

  @override
  Future<PartnerCandidate?> findPartner(String phone) async {
    final rows = await _client.rpc('find_player_by_phone', params: {'p_phone': phone}) as List<dynamic>;
    return rows.isEmpty ? null : PartnerCandidate.fromJson(rows.first as Map<String, dynamic>);
  }

  @override
  Future<List<MyEntry>> myEntries() async {
    final rows = await _client.rpc('my_entries') as List<dynamic>;
    return rows.map((r) => MyEntry.fromJson(r as Map<String, dynamic>)).toList();
  }

  @override
  Future<void> withdraw(String entryId) =>
      _client.rpc('withdraw_entry', params: {'p_entry': entryId, 'p_reason': 'withdrawn by player in app'});
}
