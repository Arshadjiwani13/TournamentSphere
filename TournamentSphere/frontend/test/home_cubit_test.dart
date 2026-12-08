import 'package:flutter_test/flutter_test.dart';
import 'package:tournament_sphere/features/home/cubit/home_cubit.dart';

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
}
