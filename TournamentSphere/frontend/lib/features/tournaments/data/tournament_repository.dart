import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/match_card.dart';
import '../domain/tournament_summary.dart';

/// Read access to tournaments for discovery screens.
abstract class TournamentRepository {
  Future<List<TournamentSummary>> nearby({
    required double latitude,
    required double longitude,
    int radiusKm = 25,
  });

  Future<List<TournamentSummary>> upcoming({int limit = 10});

  Future<List<MatchCard>> liveMatches({int limit = 10});
}

class SupabaseTournamentRepository implements TournamentRepository {
  SupabaseTournamentRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<TournamentSummary>> nearby({
    required double latitude,
    required double longitude,
    int radiusKm = 25,
  }) async {
    final rows = await _client.rpc('nearby_tournaments', params: {
      'p_lat': latitude,
      'p_lng': longitude,
      'p_radius_km': radiusKm,
    }) as List<dynamic>;
    return rows.map((r) => TournamentSummary.fromJson(r as Map<String, dynamic>)).toList();
  }

  @override
  Future<List<TournamentSummary>> upcoming({int limit = 10}) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final rows = await _client
        .from('tournament_cards')
        .select('id, name, status, start_date, end_date, venue_name, city, min_fee_paise, confirmed_entries')
        .eq('visibility', 'public')
        .inFilter('status', ['registration_open', 'registration_closed', 'in_progress'])
        .gte('end_date', today)
        .order('start_date', ascending: true)
        .limit(limit);
    return rows.map(TournamentSummary.fromJson).toList();
  }

  @override
  Future<List<MatchCard>> liveMatches({int limit = 10}) async {
    final rows = await _client
        .from('match_cards')
        .select()
        .eq('status', 'live')
        .order('updated_at', ascending: false)
        .limit(limit);
    return rows.map(MatchCard.fromJson).toList();
  }
}
