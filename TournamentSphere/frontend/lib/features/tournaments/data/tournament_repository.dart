import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/match_card.dart';
import '../domain/tournament_details.dart';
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

  /// Emits whenever a match or game score changes (Supabase Realtime).
  /// Listeners re-query; the stream carries no data, so missed events are harmless.
  Stream<void> liveChanges();

  /// Tournament, venue, events with live availability, and the caller's entries.
  Future<TournamentDetails> details(String tournamentId);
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

  @override
  Future<TournamentDetails> details(String tournamentId) async => TournamentDetails.fromJson(
      await _client.rpc('tournament_details', params: {'p_tournament': tournamentId}) as Map<String, dynamic>);

  @override
  Stream<void> liveChanges() {
    RealtimeChannel? channel;
    late final StreamController<void> controller;
    controller = StreamController<void>.broadcast(
      onListen: () {
        void notify(PostgresChangePayload _) => controller.add(null);
        channel = _client
            .channel('home-live-scores')
            .onPostgresChanges(
                event: PostgresChangeEvent.all, schema: 'public', table: 'match_games', callback: notify)
            .onPostgresChanges(
                event: PostgresChangeEvent.all, schema: 'public', table: 'matches', callback: notify)
            .subscribe();
      },
      onCancel: () async {
        final c = channel;
        if (c != null) await _client.removeChannel(c);
      },
    );
    return controller.stream;
  }
}
