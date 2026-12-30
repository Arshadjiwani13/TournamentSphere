import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tournament_sphere/features/scoring/cubit/scoring_cubit.dart';
import 'package:tournament_sphere/features/scoring/data/scoring_repository.dart';
import 'package:tournament_sphere/features/scoring/domain/match_state.dart';
import 'package:tournament_sphere/features/scoring/presentation/scorer_matches_page.dart';
import 'package:tournament_sphere/features/scoring/presentation/scoring_page.dart';

import 'fake_backend.dart';
import 'fake_scoring.dart';

Future<ScoringCubit> liveCubit(FakeScoring f) async {
  final c = ScoringCubit(f, 'm1');
  await c.load();
  await c.start(Side.a);
  return c;
}

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

Future<void> taps(ScoringCubit c, String seq) async {
  for (final ch in seq.split('')) {
    c.tap(ch == 'a' ? Side.a : Side.b);
  }
  for (var i = 0; i < 200 && c.state.pending.isNotEmpty; i++) {
    await settle();
  }
}

Widget scoringApp(FakeScoring f, {bool readOnly = false}) => RepositoryProvider<ScoringRepository>.value(
      value: f,
      child: MaterialApp(home: ScoringPage(matchId: 'm1', readOnly: readOnly)),
    );

void main() {
  group('rules (pure)', () {
    const r15 = ScoringRules(pointsToWin: 15, winBy: 2, cap: 21, gamesToWin: 2, intervalAt: 8);
    const r21 = ScoringRules(pointsToWin: 21, winBy: 2, cap: 30, gamesToWin: 2, intervalAt: 11);
    test('3x15: 14-13 is game point, 14-14 is not, 20-20 is for both (cap 21)', () {
      expect(r15.nextPointWins(14, 13), isTrue);
      expect(r15.nextPointWins(14, 14), isFalse);
      expect(r15.nextPointWins(20, 20), isTrue);
    });
    test('3x21: 20-20 is not game point, 21-20 is, 29-29 is for both (cap 30)', () {
      expect(r21.nextPointWins(20, 20), isFalse);
      expect(r21.nextPointWins(21, 20), isTrue);
      expect(r21.nextPointWins(29, 29), isTrue);
    });
  });

  group('ScoringCubit', () {
    test('taps are saved in order with the version the scorer saw', () async {
      final f = FakeScoring();
      final c = await liveCubit(f);
      await taps(c, 'aab');
      expect(c.state.match!.pointsA, 2);
      expect(c.state.match!.pointsB, 1);
      expect(f.calls.where((x) => x.startsWith('rally')), ['rally:a@1', 'rally:a@2', 'rally:b@3']);
      expect(c.state.match!.serving, Side.b, reason: 'rally winner serves');
    });

    test('game point, then game over flips ends and announces the game', () async {
      final f = FakeScoring();
      final c = await liveCubit(f);
      await taps(c, 'a' * 14);
      expect(c.state.match!.pressureLabel, 'Game point · Arjun Mehta');
      await taps(c, 'a');
      expect(c.state.announcement, Announcement.gameOver);
      expect(c.state.lastGame, const GameScore(1, 15, 0, Side.a));
      expect(c.state.swapped, isTrue, reason: 'players change ends after a game');
      expect(c.state.match!.currentGame, 2);
      await taps(c, 'a' * 14);
      expect(c.state.match!.pressureLabel, 'Match point · Arjun Mehta');
    });

    test('match over: finished, winner and scoreline from the winner\'s view', () async {
      final f = FakeScoring();
      final c = await liveCubit(f);
      await taps(c, '${'b' * 15}${'b' * 15}');
      expect(c.state.announcement, Announcement.matchOver);
      expect(c.state.match!.isFinished, isTrue);
      expect(c.state.match!.winner, Side.b);
      expect(c.state.match!.scoreline, '15–0, 15–0');
    });

    test('a second scorer\'s change: taps are dropped, the real score is loaded, scorer is told', () async {
      final f = FakeScoring();
      final c = await liveCubit(f);
      await taps(c, 'aa');
      f.staleNext = 1;
      await taps(c, 'aaa');
      expect(c.state.pending, isEmpty);
      expect(c.state.match!.pointsA, 2);
      expect(c.state.match!.pointsB, 1, reason: 'point recorded on the other device');
      expect(c.state.notice, contains('Another scorer'));
    });

    test('undo across a game boundary restores the score and the ends', () async {
      final f = FakeScoring();
      final c = await liveCubit(f);
      await taps(c, 'a' * 15);
      expect(c.state.swapped, isTrue);
      await c.undo();
      expect(c.state.match!.currentGame, 1);
      expect(c.state.match!.pointsA, 14);
      expect(c.state.swapped, isFalse);
    });

    test('while taps are in flight, serve and points on screen follow the taps', () async {
      final f = FakeScoring();
      final c = await liveCubit(f);
      await taps(c, 'b');                       // Neel serving, 0-1
      c.tap(Side.a);                            // not yet confirmed
      final v = c.state.view!;
      expect(v.pointsA, 1, reason: 'optimistic point');
      expect(v.serving, Side.a, reason: 'rally winner serves, even before the server confirms');
      for (var i = 0; i < 100 && c.state.pending.isNotEmpty; i++) { await settle(); }
      expect(c.state.view!.serving, Side.a);
    });

    test('in-flight taps never cross a game end on screen', () async {
      final f = FakeScoring();
      final c = await liveCubit(f);
      await taps(c, 'a' * 14);
      c.tap(Side.a);                            // would win the game: server decides
      expect(c.state.view!.pointsA, 14);
      for (var i = 0; i < 100 && c.state.pending.isNotEmpty; i++) { await settle(); }
      expect(c.state.view!.currentGame, 2);
    });

    test('changes from another device are picked up', () async {
      final f = FakeScoring();
      final c = await liveCubit(f);
      f.externalRally(Side.b);
      await settle();
      expect(c.state.match!.pointsB, 1);
    });
  });

  group('ScoringPage', () {
    testWidgets('scorer picks who serves, starts, taps points; undo works', (t) async {
      final f = FakeScoring();
      await t.pumpWidget(scoringApp(f));
      await t.pumpAndSettle();
      expect(find.text('Who serves first?'), findsOneWidget);
      expect(t.widget<FilledButton>(find.byKey(const Key('start-match'))).onPressed, isNull);
      await t.tap(find.byKey(const Key('server-b')));
      await t.pump();
      await t.tap(find.byKey(const Key('start-match')));
      await t.pumpAndSettle();
      expect(f.calls.first, 'start:b');
      expect(find.text('Semi-final · Court 3'), findsOneWidget);

      await t.tap(find.byKey(const Key('point-a')));
      await t.tap(find.byKey(const Key('point-a')));
      await t.tap(find.byKey(const Key('point-b')));
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.byKey(const Key('points-a'))).data, '2');
      expect(t.widget<Text>(find.byKey(const Key('points-b'))).data, '1');
      expect(find.text('Game 1'), findsOneWidget);

      await t.tap(find.byKey(const Key('undo')));
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.byKey(const Key('points-b'))).data, '0');
      expect(find.text('Last point undone'), findsOneWidget);
    });

    testWidgets('game point shows, game end announces change of ends', (t) async {
      final f = FakeScoring();
      await f.start('m1', Side.a);
      for (var i = 0; i < 14; i++) { f.externalRally(Side.a); }
      await t.pumpWidget(scoringApp(f));
      await t.pumpAndSettle();
      expect(find.text('Game 1 · Game point · Arjun Mehta'), findsOneWidget);
      await t.tap(find.byKey(const Key('point-a')));
      await t.pumpAndSettle();
      expect(find.text('Game 1 to Arjun Mehta 15–0 · players change ends'), findsOneWidget);
      expect(find.text('Game 1: Arjun 15–0'), findsOneWidget);
    });

    testWidgets('retirement from the menu ends the match', (t) async {
      final f = FakeScoring();
      await f.start('m1', Side.a);
      await t.pumpWidget(scoringApp(f));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('More'));
      await t.pumpAndSettle();
      await t.tap(find.text('Retirement…'));
      await t.pumpAndSettle();
      await t.tap(find.text('Neel Joshi').last);
      await t.pump();
      await t.tap(find.text('Confirm'));
      await t.pumpAndSettle();
      expect(f.calls.last, 'walkover:b:Injury');
      expect(find.text('Neel Joshi wins (retired: Injury)'), findsOneWidget);
    });

    testWidgets('spectator view is read-only and has no controls', (t) async {
      final f = FakeScoring(canScore: true);
      await f.start('m1', Side.a);
      f.externalRally(Side.a);
      await t.pumpWidget(scoringApp(f, readOnly: true));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('point-b')));
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.byKey(const Key('points-b'))).data, '0');
      expect(find.byKey(const Key('undo')), findsNothing);
      expect(find.byTooltip('More'), findsNothing);
      f.externalRally(Side.b);
      await t.pumpAndSettle();
      expect(t.widget<Text>(find.byKey(const Key('points-b'))).data, '1', reason: 'live update');
    });

    testWidgets('narrow phone: board renders without overflow', (t) async {
      t.view.physicalSize = const Size(360 * 3, 640 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      final f = FakeScoring();
      await f.start('m1', Side.a);
      for (var i = 0; i < 14; i++) { f.externalRally(Side.a); }
      await t.pumpWidget(scoringApp(f));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('scorer list groups matches and opens the scoring screen', (t) async {
    final f = FakeScoring();
    await t.pumpWidget(RepositoryProvider<ScoringRepository>.value(value: f, child: const MaterialApp(home: ScorerMatchesPage())));
    await t.pumpAndSettle();
    expect(find.text('Ready to start'), findsOneWidget);
    expect(find.text('Waiting for earlier results'), findsOneWidget);
    await t.tap(find.text('Arjun Mehta v Neel Joshi'));
    await t.pumpAndSettle();
    expect(find.text('Who serves first?'), findsOneWidget);
  });

  testWidgets('home: Live now card opens the live scoreboard; scorers get a shortcut', (t) async {
    final f = FakeScoring();
    await f.start('m1', Side.a);
    await t.pumpWidget(appWith(FakeBackend(signedInAs2: true), scoring: f));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('home-scoring')), findsOneWidget);
    await t.tap(find.byKey(const Key('live-m1')));
    await t.pumpAndSettle();
    expect(find.text('Semi-final · Court 3'), findsOneWidget);
    expect(find.byKey(const Key('undo')), findsNothing, reason: 'read-only from Live now');
  });
}
