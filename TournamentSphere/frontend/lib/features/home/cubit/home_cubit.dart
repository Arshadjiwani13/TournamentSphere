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
    } catch (e) {
      emit(state.copyWith(
        status: HomeStatus.failure,
        errorMessage: 'Could not load tournaments. Check your connection and try again.',
      ));
    }
  }
}
