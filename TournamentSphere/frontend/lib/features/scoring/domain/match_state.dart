import 'package:equatable/equatable.dart';

enum Side { a, b }

Side? _side(Object? v) => switch (v) { 'a' => Side.a, 'b' => Side.b, _ => null };
int _int(Object? v) => (v as num?)?.toInt() ?? 0;

/// Scoring rules from the event's preset (e.g. 3x15: to 15, win by 2, cap 21).
class ScoringRules extends Equatable {
  const ScoringRules({this.pointsToWin = 15, this.winBy = 2, this.cap = 21, this.gamesToWin = 2, this.intervalAt = 8, this.label});
  final int pointsToWin;
  final int winBy;
  final int cap;
  final int gamesToWin;
  final int intervalAt;
  final String? label;

  factory ScoringRules.fromJson(Map<String, dynamic>? j) => j == null
      ? const ScoringRules()
      : ScoringRules(
          pointsToWin: _int(j['points_to_win']), winBy: _int(j['win_by']), cap: _int(j['cap']),
          gamesToWin: _int(j['games_to_win']), intervalAt: _int(j['interval_at']), label: j['label'] as String?);

  /// Would one more point for a player on [mine] (opponent [theirs]) win the game?
  bool nextPointWins(int mine, int theirs) {
    final m = mine + 1;
    return (m >= pointsToWin && m - theirs >= winBy) || m >= cap;
  }

  @override
  List<Object?> get props => [pointsToWin, winBy, cap, gamesToWin, intervalAt, label];
}

class GameScore extends Equatable {
  const GameScore(this.gameNo, this.pointsA, this.pointsB, this.winner);
  final int gameNo;
  final int pointsA;
  final int pointsB;
  final Side? winner;

  factory GameScore.fromJson(Map<String, dynamic> j) =>
      GameScore(_int(j['game_no']), _int(j['points_a']), _int(j['points_b']), _side(j['winner_side']));

  @override
  List<Object?> get props => [gameNo, pointsA, pointsB, winner];
}

class MatchState extends Equatable {
  const MatchState({
    required this.id, required this.status, required this.version, required this.rules,
    this.sideA, this.sideB, this.entryA, this.entryB, this.winnerEntry, this.serving,
    this.currentGame = 1, this.gamesA = 0, this.gamesB = 0, this.games = const [],
    this.court, this.eventName, this.tournamentName, this.roundLabel, this.resultNote, this.canScore = false,
  });

  final String id;
  final String status; // pending | scheduled | live | completed | walkover | retired | bye
  final int version;
  final ScoringRules rules;
  final String? sideA;
  final String? sideB;
  final String? entryA;
  final String? entryB;
  final String? winnerEntry;
  final Side? serving;
  final int currentGame;
  final int gamesA;
  final int gamesB;
  final List<GameScore> games;
  final String? court;
  final String? eventName;
  final String? tournamentName;
  final String? roundLabel;
  final String? resultNote;
  final bool canScore;

  bool get isLive => status == 'live';
  bool get isReady => status == 'scheduled';
  bool get isFinished => const {'completed', 'walkover', 'retired', 'bye'}.contains(status);

  GameScore get current => games.where((g) => g.gameNo == currentGame).firstOrNull ?? GameScore(currentGame, 0, 0, null);
  int get pointsA => current.pointsA;
  int get pointsB => current.pointsB;

  String nameOf(Side s) => (s == Side.a ? sideA : sideB) ?? 'TBD';
  int gamesOf(Side s) => s == Side.a ? gamesA : gamesB;
  int pointsOf(Side s) => s == Side.a ? pointsA : pointsB;
  Side? get winner => winnerEntry == null ? null : (winnerEntry == entryA ? Side.a : Side.b);

  bool hasGamePoint(Side s) {
    if (!isLive) return false;
    final mine = pointsOf(s), theirs = pointsOf(s == Side.a ? Side.b : Side.a);
    return rules.nextPointWins(mine, theirs);
  }

  bool hasMatchPoint(Side s) => hasGamePoint(s) && gamesOf(s) + 1 >= rules.gamesToWin;

  /// "Match point Arjun Mehta", "Game point Neel Joshi", or null.
  String? get pressureLabel {
    for (final s in Side.values) {
      if (hasMatchPoint(s)) return 'Match point · ${nameOf(s)}';
    }
    for (final s in Side.values) {
      if (hasGamePoint(s)) return 'Game point · ${nameOf(s)}';
    }
    return null;
  }

  /// Winner's view of the score, e.g. "15–10, 15–12".
  String get scoreline {
    final w = winner;
    return games
        .where((g) => g.pointsA + g.pointsB > 0)
        .map((g) => w == Side.b ? '${g.pointsB}–${g.pointsA}' : '${g.pointsA}–${g.pointsB}')
        .join(', ');
  }

  /// The board as the scorer should see it with taps not yet confirmed:
  /// points and serve follow the taps, but a game-ending tap is left for the
  /// server to apply (it decides game/match ends and the next game).
  MatchState withPending(List<Side> pending) {
    if (pending.isEmpty || !isLive) return this;
    var a = pointsA, b = pointsB;
    var serve = serving;
    for (final s in pending) {
      final mine = s == Side.a ? a : b, theirs = s == Side.a ? b : a;
      if (rules.nextPointWins(mine, theirs)) break;
      if (s == Side.a) { a++; } else { b++; }
      serve = s;
    }
    final games = [
      for (final g in this.games) g.gameNo == currentGame ? GameScore(g.gameNo, a, b, g.winner) : g,
      if (!this.games.any((g) => g.gameNo == currentGame)) GameScore(currentGame, a, b, null),
    ];
    return MatchState(
      id: id, status: status, version: version, rules: rules, sideA: sideA, sideB: sideB, entryA: entryA,
      entryB: entryB, winnerEntry: winnerEntry, serving: serve, currentGame: currentGame, gamesA: gamesA,
      gamesB: gamesB, games: games, court: court, eventName: eventName, tournamentName: tournamentName,
      roundLabel: roundLabel, resultNote: resultNote, canScore: canScore,
    );
  }

  factory MatchState.fromJson(Map<String, dynamic> j) => MatchState(
        id: j['match_id'] as String,
        status: j['status'] as String,
        version: _int(j['version']),
        rules: ScoringRules.fromJson(j['scoring'] as Map<String, dynamic>?),
        sideA: j['side_a'] as String?,
        sideB: j['side_b'] as String?,
        entryA: j['entry_a'] as String?,
        entryB: j['entry_b'] as String?,
        winnerEntry: j['winner_entry'] as String?,
        serving: _side(j['serving_side']),
        currentGame: _int(j['current_game']) == 0 ? 1 : _int(j['current_game']),
        gamesA: _int(j['games_a']),
        gamesB: _int(j['games_b']),
        games: ((j['games'] as List?) ?? const []).map((g) => GameScore.fromJson(g as Map<String, dynamic>)).toList(),
        court: j['court'] as String?,
        eventName: j['event_name'] as String?,
        tournamentName: j['tournament_name'] as String?,
        roundLabel: j['round_label'] as String?,
        resultNote: j['result_note'] as String?,
        canScore: (j['can_score'] as bool?) ?? false,
      );

  @override
  List<Object?> get props => [id, status, version, rules, sideA, sideB, winnerEntry, serving, currentGame, gamesA, gamesB, games, court, canScore];
}

/// Response of record_rally: the new state plus what the umpire should announce.
class RallyResult {
  const RallyResult(this.state, {this.interval = false, this.changeEnds = false, this.gameOver = false, this.matchOver = false});
  final MatchState state;
  final bool interval;
  final bool changeEnds;
  final bool gameOver;
  final bool matchOver;

  factory RallyResult.fromJson(Map<String, dynamic> j) => RallyResult(
        MatchState.fromJson(j),
        interval: (j['interval'] as bool?) ?? false,
        changeEnds: (j['change_ends'] as bool?) ?? false,
        gameOver: (j['game_over'] as bool?) ?? false,
        matchOver: (j['match_over'] as bool?) ?? false,
      );
}

/// A row in the scorer's match list.
class ScorerMatch extends Equatable {
  const ScorerMatch({required this.id, required this.tournamentName, required this.eventName, required this.status,
      this.roundLabel, this.court, this.sideA, this.sideB, this.gamesA = 0, this.gamesB = 0, this.pointsA, this.pointsB});
  final String id;
  final String tournamentName;
  final String eventName;
  final String status;
  final String? roundLabel;
  final String? court;
  final String? sideA;
  final String? sideB;
  final int gamesA;
  final int gamesB;
  final int? pointsA;
  final int? pointsB;

  factory ScorerMatch.fromJson(Map<String, dynamic> j) => ScorerMatch(
        id: j['id'] as String, tournamentName: j['tournament_name'] as String, eventName: j['event_name'] as String,
        status: j['status'] as String, roundLabel: j['round_label'] as String?, court: j['court'] as String?,
        sideA: j['side_a'] as String?, sideB: j['side_b'] as String?, gamesA: _int(j['games_a']), gamesB: _int(j['games_b']),
        pointsA: (j['points_a'] as num?)?.toInt(), pointsB: (j['points_b'] as num?)?.toInt());

  @override
  List<Object?> get props => [id, status, gamesA, gamesB, pointsA, pointsB, court];
}
