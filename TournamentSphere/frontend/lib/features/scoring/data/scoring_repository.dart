import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/match_state.dart';

abstract class ScoringRepository {
  Future<List<ScorerMatch>> scorerMatches();
  Future<MatchState> state(String matchId);
  Future<MatchState> start(String matchId, Side firstServer);

  /// [expectedVersion] guards against two scorers tapping at once (STALE_STATE).
  Future<RallyResult> recordRally(String matchId, Side winner, {required int expectedVersion});
  Future<MatchState> undo(String matchId);
  Future<MatchState> walkover(String matchId, Side winner, String reason);

  /// Emits when this match or its games change (other scorers, spectators' view).
  Stream<void> matchChanges(String matchId);
}

class SupabaseScoringRepository implements ScoringRepository {
  SupabaseScoringRepository(this._client);
  final SupabaseClient _client;

  Map<String, dynamic> _map(Object? v) => v as Map<String, dynamic>;

  @override
  Future<List<ScorerMatch>> scorerMatches() async =>
      ((await _client.rpc('scorer_matches')) as List).map((r) => ScorerMatch.fromJson(r as Map<String, dynamic>)).toList();

  @override
  Future<MatchState> state(String matchId) async =>
      MatchState.fromJson(_map(await _client.rpc('match_state', params: {'p_match': matchId})));

  @override
  Future<MatchState> start(String matchId, Side firstServer) async => MatchState.fromJson(
      _map(await _client.rpc('start_match', params: {'p_match': matchId, 'p_first_server': firstServer.name})));

  @override
  Future<RallyResult> recordRally(String matchId, Side winner, {required int expectedVersion}) async =>
      RallyResult.fromJson(_map(await _client.rpc('record_rally',
          params: {'p_match': matchId, 'p_winner': winner.name, 'p_expected_version': expectedVersion})));

  @override
  Future<MatchState> undo(String matchId) async =>
      MatchState.fromJson(_map(await _client.rpc('undo_last_rally', params: {'p_match': matchId})));

  @override
  Future<MatchState> walkover(String matchId, Side winner, String reason) async => MatchState.fromJson(_map(
      await _client.rpc('record_walkover', params: {'p_match': matchId, 'p_winner': winner.name, 'p_reason': reason})));

  @override
  Stream<void> matchChanges(String matchId) {
    RealtimeChannel? channel;
    late final StreamController<void> controller;
    controller = StreamController<void>.broadcast(
      onListen: () {
        void notify(PostgresChangePayload _) => controller.add(null);
        channel = _client
            .channel('match-$matchId')
            .onPostgresChanges(
                event: PostgresChangeEvent.all, schema: 'public', table: 'matches', callback: notify,
                filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'id', value: matchId))
            .onPostgresChanges(
                event: PostgresChangeEvent.all, schema: 'public', table: 'match_games', callback: notify,
                filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'match_id', value: matchId))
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
