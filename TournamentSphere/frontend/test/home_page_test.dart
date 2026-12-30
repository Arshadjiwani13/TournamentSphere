import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tournament_sphere/app.dart';

import 'fake_backend.dart';
import 'fake_organizer.dart';
import 'fake_scoring.dart';

import 'fakes.dart';

void main() {
  testWidgets('home shows live scores, nearby and upcoming tournaments', (tester) async {
    await tester.pumpWidget(appWith(FakeBackend()));
    await tester.pumpAndSettle();

    expect(find.text('TournamentSphere'), findsOneWidget);
    expect(find.text('Live now'), findsOneWidget);
    expect(find.text('Arjun'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Near you'), findsOneWidget);
    expect(find.text('Pune Winter Open 2027'), findsWidgets);
    expect(find.text('from ₹500'), findsOneWidget);
    expect(find.textContaining('8.4 km'), findsOneWidget);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Kharadi Community Doubles'), findsOneWidget);
    expect(find.text('Free'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow phone screen renders without overflow', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 740 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appWith(FakeBackend()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('error state offers retry that reloads', (tester) async {
    final repo = FakeTournamentRepository(fail: true);
    await tester.pumpWidget(TournamentSphereApp(repository: repo, auth: FakeBackend(), registrations: FakeBackend(), payments: FakeBackend(), scoring: FakeScoring(), organizer: FakeOrganizer(FakeBackend())));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);

    repo.fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Near you'), findsOneWidget);
    expect(repo.calls, 2);
  });

  testWidgets('quick action shows a hint', (tester) async {
    await tester.pumpWidget(appWith(FakeBackend()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Singles'));
    await tester.pump();
    expect(find.textContaining('coming next'), findsOneWidget);
  });
}
