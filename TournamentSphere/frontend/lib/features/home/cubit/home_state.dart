part of 'home_cubit.dart';

enum HomeStatus { initial, loading, loaded, failure }

class HomeState extends Equatable {
  const HomeState({
    this.status = HomeStatus.initial,
    this.nearby = const [],
    this.upcoming = const [],
    this.live = const [],
    this.errorMessage,
  });

  final HomeStatus status;
  final List<TournamentSummary> nearby;
  final List<TournamentSummary> upcoming;
  final List<MatchCard> live;
  final String? errorMessage;

  HomeState copyWith({
    HomeStatus? status,
    List<TournamentSummary>? nearby,
    List<TournamentSummary>? upcoming,
    List<MatchCard>? live,
    String? errorMessage,
  }) =>
      HomeState(
        status: status ?? this.status,
        nearby: nearby ?? this.nearby,
        upcoming: upcoming ?? this.upcoming,
        live: live ?? this.live,
        errorMessage: errorMessage,
      );

  @override
  List<Object?> get props => [status, nearby, upcoming, live, errorMessage];
}
