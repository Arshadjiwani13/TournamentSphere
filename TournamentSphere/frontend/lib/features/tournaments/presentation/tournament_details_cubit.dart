import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors.dart';
import '../data/tournament_repository.dart';
import '../domain/tournament_details.dart';

class DetailsState extends Equatable {
  const DetailsState({this.details, this.loading = true, this.error});
  final TournamentDetails? details;
  final bool loading;
  final String? error;

  @override
  List<Object?> get props => [details, loading, error];
}

class TournamentDetailsCubit extends Cubit<DetailsState> {
  TournamentDetailsCubit(this._repo, this.tournamentId) : super(const DetailsState());
  final TournamentRepository _repo;
  final String tournamentId;

  Future<void> load() async {
    emit(DetailsState(details: state.details, loading: true));
    try {
      final d = await _repo.details(tournamentId);
      if (!isClosed) emit(DetailsState(details: d, loading: false));
    } catch (e) {
      if (!isClosed) emit(DetailsState(details: state.details, loading: false, error: friendlyError(e)));
    }
  }
}
