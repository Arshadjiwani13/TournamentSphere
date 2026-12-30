import 'dart:async';

import 'package:tournament_sphere/features/tournaments/data/tournament_repository.dart';
import 'package:tournament_sphere/features/tournaments/domain/match_card.dart';
import 'package:tournament_sphere/features/tournaments/domain/tournament_details.dart';
import 'package:tournament_sphere/features/tournaments/domain/tournament_summary.dart';

final sampleNearby = [
  TournamentSummary(
    id: 't1', name: 'Pune Winter Open 2027', status: 'registration_open',
    startDate: DateTime(2027, 1, 23), endDate: DateTime(2027, 1, 24),
    venueName: 'Kharadi Shuttle Arena', city: 'Pune', minFeePaise: 50000, distanceKm: 8.4,
  ),
];
final sampleUpcoming = [
  TournamentSummary(
    id: 't2', name: 'Kharadi Community Doubles', status: 'registration_open',
    startDate: DateTime(2027, 2, 6), endDate: DateTime(2027, 2, 6), city: 'Pune', minFeePaise: 0,
  ),
];
const sampleLive = [
  MatchCard(
    id: 'm1', tournamentName: 'Pune Winter Open 2027', eventName: "Men's Singles", status: 'live',
    sideA: 'Arjun', sideB: 'Deepak', court: '3', gamesA: 1, pointsA: 12, pointsB: 9, servingSide: 'a',
  ),
];

class FakeTournamentRepository implements TournamentRepository {
  FakeTournamentRepository({this.fail = false});
  bool fail;
  int calls = 0;
  List<MatchCard> live = sampleLive;
  final changes = StreamController<void>.broadcast();

  Future<T> _maybeFail<T>(T value) async {
    if (fail) throw Exception('network down');
    return value;
  }

  @override
  Future<List<TournamentSummary>> nearby({required double latitude, required double longitude, int radiusKm = 25}) {
    calls++;
    return _maybeFail(sampleNearby);
  }

  @override
  Future<List<TournamentSummary>> upcoming({int limit = 10}) => _maybeFail(sampleUpcoming);

  @override
  Future<List<MatchCard>> liveMatches({int limit = 10}) => _maybeFail(live);

  @override
  Stream<void> liveChanges() => changes.stream;

  @override
  Future<TournamentDetails> details(String tournamentId) async =>
      TournamentDetails(id: tournamentId, name: 'Sample', status: 'registration_open',
          startDate: DateTime(2027, 1, 23), endDate: DateTime(2027, 1, 24));
}
