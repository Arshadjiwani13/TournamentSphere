import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config.dart';
import '../../tournaments/data/tournament_repository.dart';
import '../../tournaments/domain/match_card.dart';
import '../../tournaments/domain/tournament_summary.dart';

part 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._repository) : super(const HomeState());

  final TournamentRepository _repository;
  StreamSubscription<void>? _liveSub;
  Timer? _debounce;

  static const _debounceDelay = Duration(milliseconds: 250);

  Future<void> load({
    double latitude = AppConfig.defaultLatitude,
    double longitude = AppConfig.defaultLongitude,
  }) async {
    emit(state.copyWith(status: HomeStatus.loading));
    try {
      final results = await Future.wait([
        _repository.nearby(latitude: latitude, longitude: longitude),
        _repository.upcoming(),
        _repository.liveMatches(),
      ]);
      emit(state.copyWith(
        status: HomeStatus.loaded,
        nearby: results[0] as List<TournamentSummary>,
        upcoming: results[1] as List<TournamentSummary>,
        live: results[2] as List<MatchCard>,
      ));
      // Live scores: re-query on every change (debounced to one fetch per burst).
      _liveSub ??= _repository.liveChanges().listen((_) {
        _debounce?.cancel();
        _debounce = Timer(_debounceDelay, refreshLive);
      });
    } catch (e) {
      emit(state.copyWith(
        status: HomeStatus.failure,
        errorMessage: 'Could not load tournaments. Check your connection and try again.',
      ));
    }
  }

  Future<void> refreshLive() async {
    try {
      final live = await _repository.liveMatches();
      if (!isClosed) emit(state.copyWith(live: live));
    } catch (_) {
      // Keep showing the last known scores; the next change retries.
    }
  }

  @override
  Future<void> close() async {
    _debounce?.cancel();
    await _liveSub?.cancel();
    return super.close();
  }
}
