import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tournament_sphere/features/scoring/data/scoring_repository.dart';
import 'package:tournament_sphere/features/scoring/domain/match_state.dart';

/// Minimal BWF rally-scoring engine for tests (mirrors the SQL rules).
class FakeScoring implements ScoringRepository {
  FakeScoring({this.canScore = true, this.status = 'scheduled', this.rules = const ScoringRules(pointsToWin: 15, winBy: 2, cap: 21, gamesToWin: 2, intervalAt: 8, label: 'Best of 3 games to 15')});

  bool canScore;
  String status;
  final ScoringRules rules;
  int version = 0;
  Side? first;
  final log = <Side>[];
  int staleNext = 0;
  final changes = StreamController<void>.broadcast();
  final calls = <String>[];

  // derived by replay
  late List<List<int>> _pts;
  late List<Side?> _winners;
  late int _game, _ga, _gb;
  Side? _serving;
  String? _winnerEntry;
  String? _note;

  void _replay() {
    _pts = [[0, 0]];
    _winners = [null];
    _game = 1; _ga = 0; _gb = 0; _serving = first; _winnerEntry = null;
    if (status != 'walkover' && status != 'retired') {
      if (status == 'completed') status = 'live';
      for (final s in log) {
        _apply(s);
      }
    }
  }

  Map<String, bool> _apply(Side s) {
    final p = _pts[_game - 1];
    p[s == Side.a ? 0 : 1]++;
    final w = p[s == Side.a ? 0 : 1], l = p[s == Side.a ? 1 : 0];
    _serving = s;
    final interval = w == rules.intervalAt && l < rules.intervalAt;
    final gameOver = (w >= rules.pointsToWin && w - l >= rules.winBy) || w >= rules.cap;
    var matchOver = false;
    if (gameOver) {
      _winners[_game - 1] = s;
      if (s == Side.a) { _ga++; } else { _gb++; }
      if ((_ga > _gb ? _ga : _gb) >= rules.gamesToWin) {
        matchOver = true;
        status = 'completed';
        _winnerEntry = _ga > _gb ? 'ea' : 'eb';
      } else {
        _game++;
        _pts.add([0, 0]);
        _winners.add(null);
      }
    }
    return {
      'interval': interval && !gameOver,
      'change_ends': interval && !gameOver && _game == 2 * rules.gamesToWin - 1,
      'game_over': gameOver,
      'match_over': matchOver,
    };
  }

  MatchState snapshot() {
    _replayIfNeeded();
    return MatchState(
      id: 'm1', status: status, version: version, rules: rules, sideA: 'Arjun Mehta', sideB: 'Neel Joshi',
      entryA: 'ea', entryB: 'eb', winnerEntry: _winnerEntry, serving: status == 'live' ? _serving : null,
      currentGame: _game, gamesA: _ga, gamesB: _gb,
      games: [for (var i = 0; i < _pts.length; i++) GameScore(i + 1, _pts[i][0], _pts[i][1], _winners[i])],
      court: '3', eventName: "Men's Singles Open", tournamentName: 'Pune Winter Open 2027', roundLabel: 'Semi-final',
      resultNote: _note, canScore: canScore,
    );
  }

  bool _replayed = false;
  void _replayIfNeeded() {
    if (!_replayed) { _replay(); _replayed = true; }
  }

  /// Simulates points recorded on another device.
  void externalRally(Side s) {
    _replayIfNeeded();
    log.add(s);
    _apply(s);
    version++;
    changes.add(null);
  }

  @override
  Future<List<ScorerMatch>> scorerMatches() async => [
        ScorerMatch(id: 'm1', tournamentName: 'Pune Winter Open 2027', eventName: "Men's Singles Open", status: status,
            roundLabel: 'Semi-final', court: '3', sideA: 'Arjun Mehta', sideB: 'Neel Joshi'),
        const ScorerMatch(id: 'm9', tournamentName: 'Pune Winter Open 2027', eventName: "Men's Singles Open", status: 'pending',
            roundLabel: 'Final', court: '1'),
      ];

  @override
  Future<MatchState> state(String matchId) async => snapshot();

  @override
  Future<MatchState> start(String matchId, Side firstServer) async {
    calls.add('start:${firstServer.name}');
    _replayIfNeeded();
    first = firstServer;
    _serving = firstServer;
    status = 'live';
    version++;
    return snapshot();
  }

  @override
  Future<RallyResult> recordRally(String matchId, Side winner, {required int expectedVersion}) async {
    _replayIfNeeded();
    calls.add('rally:${winner.name}@$expectedVersion');
    if (staleNext > 0) {
      staleNext--;
      externalRally(winner == Side.a ? Side.b : Side.a);
      throw const PostgrestException(message: 'STALE_STATE: expected version', code: '40001');
    }
    if (expectedVersion != version) throw const PostgrestException(message: 'STALE_STATE', code: '40001');
    if (status != 'live') throw const PostgrestException(message: 'INVALID_STATE: match is completed', code: '55000');
    log.add(winner);
    final f = _apply(winner);
    version++;
    return RallyResult(snapshot(),
        interval: f['interval']!, changeEnds: f['change_ends']!, gameOver: f['game_over']!, matchOver: f['match_over']!);
  }

  @override
  Future<MatchState> undo(String matchId) async {
    calls.add('undo');
    if (log.isEmpty) throw const PostgrestException(message: 'NOTHING_TO_UNDO', code: '55000');
    log.removeLast();
    status = 'live';
    _replay();
    version++;
    return snapshot();
  }

  @override
  Future<MatchState> walkover(String matchId, Side winner, String reason) async {
    calls.add('walkover:${winner.name}:$reason');
    _replayIfNeeded();
    status = status == 'live' ? 'retired' : 'walkover';
    _winnerEntry = winner == Side.a ? 'ea' : 'eb';
    _note = reason;
    version++;
    return snapshot();
  }

  @override
  Stream<void> matchChanges(String matchId) => changes.stream;
}
