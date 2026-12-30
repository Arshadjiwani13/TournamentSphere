import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors.dart';
import '../data/scoring_repository.dart';
import '../domain/match_state.dart';

enum Announcement { none, interval, changeEnds, gameOver, matchOver }

class ScoringState extends Equatable {
  const ScoringState({
    this.match, this.loading = true, this.pending = const [], this.swapped = false,
    this.announcement = Announcement.none, this.working = false, this.notice, this.noticeId = 0, this.lastGame,
  });

  final MatchState? match;
  final bool loading;

  /// Taps shown on screen but not yet confirmed by the server, oldest first.
  final List<Side> pending;

  /// Display orientation: true when side B is shown at the top (after a change of ends).
  final bool swapped;
  final Announcement announcement;
  final bool working;

  /// One-shot message for a snackbar; [noticeId] changes each time.
  final String? notice;
  final int noticeId;

  /// The game that just ended (for the game-over announcement).
  final GameScore? lastGame;

  /// What the board shows: confirmed state plus taps still being saved.
  MatchState? get view => match?.withPending(pending);

  ScoringState copyWith({
    MatchState? match, bool? loading, List<Side>? pending, bool? swapped, Announcement? announcement,
    bool? working, String? notice, int? noticeId, GameScore? lastGame,
  }) =>
      ScoringState(
        match: match ?? this.match, loading: loading ?? this.loading, pending: pending ?? this.pending,
        swapped: swapped ?? this.swapped, announcement: announcement ?? this.announcement,
        working: working ?? this.working, notice: notice ?? this.notice, noticeId: noticeId ?? this.noticeId,
        lastGame: lastGame ?? this.lastGame,
      );

  @override
  List<Object?> get props => [match, loading, pending, swapped, announcement, working, notice, noticeId, lastGame];
}

class ScoringCubit extends Cubit<ScoringState> {
  ScoringCubit(this._repo, this.matchId) : super(const ScoringState());

  final ScoringRepository _repo;
  final String matchId;
  StreamSubscription<void>? _changes;
  bool _inflight = false;

  Future<void> load() async {
    try {
      final m = await _repo.state(matchId);
      if (isClosed) return;
      emit(state.copyWith(match: m, loading: false));
      _changes ??= _repo.matchChanges(matchId).listen((_) => _refreshFromServer());
    } catch (e) {
      if (!isClosed) emit(state.copyWith(loading: false, notice: friendlyError(e), noticeId: state.noticeId + 1));
    }
  }

  /// Another device changed the match: adopt the server state when idle.
  Future<void> _refreshFromServer() async {
    if (_inflight || state.pending.isNotEmpty || state.working) return;
    try {
      final m = await _repo.state(matchId);
      if (!isClosed && m.version != state.match?.version && state.pending.isEmpty) emit(state.copyWith(match: m));
    } catch (_) {/* keep last known state */}
  }

  void _say(String message) => emit(state.copyWith(notice: message, noticeId: state.noticeId + 1));

  /// Point to [side]. Shown immediately; saved in order.
  void tap(Side side) {
    final m = state.match;
    if (m == null || !m.canScore || !m.isLive || state.working) return;
    emit(state.copyWith(pending: [...state.pending, side], announcement: Announcement.none));
    _drain();
  }

  Future<void> _drain() async {
    if (_inflight) return;
    _inflight = true;
    try {
      while (state.pending.isNotEmpty && !isClosed) {
        final side = state.pending.first;
        final before = state.match!;
        try {
          final r = await _repo.recordRally(matchId, side, expectedVersion: before.version);
          if (isClosed) return;
          final rest = state.pending.sublist(1);
          final announce = r.matchOver
              ? Announcement.matchOver
              : r.gameOver
                  ? Announcement.gameOver
                  : r.changeEnds
                      ? Announcement.changeEnds
                      : r.interval ? Announcement.interval : Announcement.none;
          final flip = r.changeEnds || (r.gameOver && !r.matchOver);
          emit(state.copyWith(
            match: r.state,
            pending: r.matchOver ? const [] : rest,
            announcement: announce == Announcement.none && rest.isNotEmpty ? state.announcement : announce,
            swapped: flip ? !state.swapped : state.swapped,
            lastGame: r.gameOver ? r.state.games.where((g) => g.gameNo == before.currentGame).firstOrNull : null,
          ));
        } on PostgrestException catch (e) {
          await _recover(e.code == '40001'
              ? 'Another scorer updated this match. Check the score and tap again.'
              : e.code == '55000'
                  ? 'This match is no longer live.'
                  : "Couldn't save that point. Check the connection and tap again.");
          return;
        } catch (_) {
          await _recover("Couldn't save that point. Check the connection and tap again.");
          return;
        }
      }
    } finally {
      _inflight = false;
    }
  }

  Future<void> _recover(String message) async {
    emit(state.copyWith(pending: const []));
    try {
      final m = await _repo.state(matchId);
      if (!isClosed) emit(state.copyWith(match: m));
    } catch (_) {}
    if (!isClosed) _say(message);
  }

  Future<void> _act(Future<MatchState> Function() action, {String? done}) async {
    if (state.working || _inflight || state.pending.isNotEmpty) return;
    emit(state.copyWith(working: true));
    try {
      final before = state.match;
      final m = await action();
      if (isClosed) return;
      final gameChanged = before != null && before.currentGame != m.currentGame && before.isLive;
      emit(state.copyWith(match: m, working: false, announcement: Announcement.none,
          swapped: gameChanged ? !state.swapped : state.swapped));
      if (done != null) _say(done);
    } catch (e) {
      if (!isClosed) {
        emit(state.copyWith(working: false));
        _say(friendlyError(e));
      }
    }
  }

  Future<void> start(Side firstServer) => _act(() => _repo.start(matchId, firstServer));
  Future<void> undo() => _act(() => _repo.undo(matchId), done: 'Last point undone');
  Future<void> walkover(Side winner, String reason) => _act(() => _repo.walkover(matchId, winner, reason));

  void swapEnds() => emit(state.copyWith(swapped: !state.swapped));
  void dismissAnnouncement() => emit(state.copyWith(announcement: Announcement.none));

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }
}
