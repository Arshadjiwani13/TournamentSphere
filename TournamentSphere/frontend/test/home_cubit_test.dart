import 'package:flutter_test/flutter_test.dart';
import 'package:tournament_sphere/features/home/cubit/home_cubit.dart';
import 'package:tournament_sphere/features/tournaments/domain/match_card.dart';

import 'fakes.dart';

void main() {
  test('load emits loading then loaded with all three sections', () async {
    final cubit = HomeCubit(FakeTournamentRepository());
    final states = <HomeStatus>[];
    final sub = cubit.stream.listen((s) => states.add(s.status));
    await cubit.load();
    await Future<void>.delayed(Duration.zero); // let the stream deliver
    await sub.cancel();
    expect(states, [HomeStatus.loading, HomeStatus.loaded]);
    expect(cubit.state.nearby, sampleNearby);
    expect(cubit.state.upcoming, sampleUpcoming);
    expect(cubit.state.live, sampleLive);
  });

  test('load emits failure with a user-facing message on error', () async {
    final cubit = HomeCubit(FakeTournamentRepository(fail: true));
    await cubit.load();
    expect(cubit.state.status, HomeStatus.failure);
    expect(cubit.state.errorMessage, contains('try again'));
  });

  test('a realtime change refreshes live scores', () async {
    final repo = FakeTournamentRepository();
    final cubit = HomeCubit(repo);
    await cubit.load();
    expect(cubit.state.live.single.pointsA, 12);

    repo.live = [
      const MatchCard(id: 'm1', tournamentName: 'Pune Winter Open 2027', eventName: "Men's Singles",
          status: 'live', sideA: 'Arjun', sideB: 'Deepak', gamesA: 1, pointsA: 13, pointsB: 9, servingSide: 'a'),
    ];
    repo.changes.add(null);
    repo.changes.add(null); // burst -> one fetch
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(cubit.state.live.single.pointsA, 13);
    await cubit.close();
  });

  test('live section empties when the last match finishes', () async {
    final repo = FakeTournamentRepository();
    final cubit = HomeCubit(repo);
    await cubit.load();
    repo.live = [];
    repo.changes.add(null);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(cubit.state.live, isEmpty);
    await cubit.close();
  });
}
