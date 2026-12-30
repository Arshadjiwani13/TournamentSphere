import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/organizer_models.dart';

abstract class OrganizerRepository {
  Future<void> becomeOrganizer();
  Future<List<OrganizedTournament>> myTournaments();
  Future<List<VenueOption>> myVenues();

  /// Creates the tournament (draft), its venue if new, and its events. Returns the id.
  Future<String> createTournament(TournamentDraft draft);
  Future<AdminView> admin(String tournamentId);
  Future<void> openRegistration(String tournamentId);
  Future<void> closeRegistration(String tournamentId);
  Future<void> cancelTournament(String tournamentId, String reason);
  Future<void> setSeed(String entryId, int? seed);
  Future<void> generateDraw(String eventId);
  Future<void> assignCourt(String matchId, String court);
  Future<StaffMember> addStaff(String tournamentId, String phone, {String role = 'scorer'});
  Future<void> removeStaff(String tournamentId, String userId);
  Future<PayoutAccount?> payoutAccount();
  Future<void> savePayout(PayoutDraft draft);
}

class SupabaseOrganizerRepository implements OrganizerRepository {
  SupabaseOrganizerRepository(this._client);
  final SupabaseClient _client;

  String get _uid => _client.auth.currentUser!.id;

  @override
  Future<void> becomeOrganizer() => _client.rpc('become_organizer');

  @override
  Future<List<OrganizedTournament>> myTournaments() async => ((await _client.rpc('my_organized_tournaments')) as List)
      .map((r) => OrganizedTournament.fromJson(r as Map<String, dynamic>))
      .toList();

  @override
  Future<List<VenueOption>> myVenues() async {
    final rows = await _client.from('venues').select('id, name, city, courts').eq('created_by', _uid).order('name');
    return rows.map(VenueOption.fromJson).toList();
  }

  @override
  Future<String> createTournament(TournamentDraft d) async {
    var venueId = d.venueId;
    if (venueId == null) {
      final v = await _client.from('venues').insert(d.newVenue!.toRow()).select('id').single();
      venueId = v['id'] as String;
    }
    final t = await _client.from('tournaments').insert({
      'name': d.name.trim(),
      'description': (d.description ?? '').trim().isEmpty ? null : d.description!.trim(),
      'venue_id': venueId,
      'start_date': dateOnly(d.startDate),
      'end_date': dateOnly(d.endDate),
      'registration_deadline': deadlineIso(d.deadline),
      'visibility': d.unlisted ? 'unlisted' : 'public',
    }).select('id').single();
    final id = t['id'] as String;
    try {
      await _client.from('tournament_events').insert([for (final e in d.events) e.toRow(id, d.startDate)]);
    } catch (_) {
      // Do not leave a half-made draft behind.
      await _client.from('tournaments').delete().eq('id', id);
      rethrow;
    }
    return id;
  }

  @override
  Future<AdminView> admin(String id) async =>
      AdminView.fromJson(await _client.rpc('tournament_admin', params: {'p_tournament': id}) as Map<String, dynamic>);

  @override
  Future<void> openRegistration(String id) => _client.rpc('open_registration', params: {'p_tournament': id});

  @override
  Future<void> closeRegistration(String id) => _client.rpc('close_registration', params: {'p_tournament': id});

  @override
  Future<void> cancelTournament(String id, String reason) =>
      _client.rpc('cancel_tournament', params: {'p_tournament': id, 'p_reason': reason});

  @override
  Future<void> setSeed(String entryId, int? seed) => _client.rpc('set_entry_seed', params: {'p_entry': entryId, 'p_seed': seed});

  @override
  Future<void> generateDraw(String eventId) => _client.rpc('generate_draw', params: {'p_event': eventId});

  @override
  Future<void> assignCourt(String matchId, String court) =>
      _client.rpc('assign_court', params: {'p_match': matchId, 'p_court': court});

  @override
  Future<StaffMember> addStaff(String tournamentId, String phone, {String role = 'scorer'}) async =>
      StaffMember.fromJson(await _client.rpc('add_staff_by_phone',
          params: {'p_tournament': tournamentId, 'p_phone': phone, 'p_role': role}) as Map<String, dynamic>);

  @override
  Future<void> removeStaff(String tournamentId, String userId) =>
      _client.from('tournament_staff').delete().eq('tournament_id', tournamentId).eq('user_id', userId);

  @override
  Future<PayoutAccount?> payoutAccount() async {
    final row = await _client.from('organizer_payout_accounts').select().eq('organizer_id', _uid).maybeSingle();
    return row == null ? null : PayoutAccount.fromJson(row);
  }

  @override
  Future<void> savePayout(PayoutDraft d) async {
    final existing = await payoutAccount();
    if (existing == null) {
      await _client.from('organizer_payout_accounts').insert({'organizer_id': _uid, ...d.toRow()});
    } else {
      await _client.from('organizer_payout_accounts').update(d.toRow()).eq('organizer_id', _uid);
    }
  }
}
