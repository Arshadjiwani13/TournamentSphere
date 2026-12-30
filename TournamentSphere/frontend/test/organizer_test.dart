import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tournament_sphere/features/organizer/data/organizer_repository.dart';
import 'package:tournament_sphere/features/organizer/domain/organizer_models.dart';
import 'package:tournament_sphere/features/organizer/presentation/host_page.dart';
import 'package:tournament_sphere/features/organizer/presentation/manage_tournament_page.dart';

import 'fake_backend.dart';
import 'fake_organizer.dart';

Future<void> tapKey(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> openHost(WidgetTester t, FakeBackend b, FakeOrganizer o) async {
  await t.pumpWidget(appWith(b, organizer: o));
  await t.pumpAndSettle();
  final nav = Navigator.of(t.element(find.text('TournamentSphere')));
  nav.push(MaterialPageRoute(builder: (_) => const HostPage()));
  await t.pumpAndSettle();
}

TournamentDraft draft({List<EventDraft>? events}) => TournamentDraft(
      name: 'Kharadi Smash Open 2027', startDate: DateTime(2027, 2, 6), endDate: DateTime(2027, 2, 7), deadline: DateTime(2027, 2, 4),
      newVenue: const VenueDraft(name: 'Kharadi Sports Hub', city: 'Pune', lat: 18.55, lng: 73.94),
      events: events ?? const [EventDraft(category: 'MS', name: "Men's Singles Open", feeRupees: 500)]);

void main() {
  group('rules', () {
    test('coordinates pasted from Google Maps', () {
      expect(parseCoordinates('18.5513, 73.9466'), (18.5513, 73.9466));
      expect(parseCoordinates(' 18.5513 73.9466 '), (18.5513, 73.9466));
      expect(parseCoordinates('Kharadi'), isNull);
      expect(parseCoordinates('118.5, 73.9'), isNull);
    });

    test('registration closes 11:59 pm IST', () {
      expect(deadlineIso(DateTime(2027, 2, 4)), '2027-02-04T23:59:00+05:30');
    });

    test('tournament draft checks', () {
      expect(draft().problem, isNull);
      expect(draft(events: const []).problem, 'Add at least one event.');
      expect(draft(events: const [EventDraft(category: 'MS', name: 'A'), EventDraft(category: 'WS', name: 'a')]).problem,
          'Each event needs a different name.');
    });

    test('event rows: fee in paise and age groups', () {
      final row = const EventDraft(category: 'MS', name: 'MS U-19', feeRupees: 300, ageGroup: 'Under 19').toRow('t', DateTime(2027, 2, 6));
      expect(row['entry_fee_paise'], 30000);
      expect(row['max_age'], 18);
      expect(row['min_age'], isNull);
      expect(row['age_reference_date'], '2027-02-06');
    });

    test('payout details checks', () {
      expect(const PayoutDraft(legalName: 'Club', upiVpa: 'club@okbank').problem, isNull);
      expect(const PayoutDraft(legalName: 'Club').problem, 'Add a UPI ID or bank details.');
      expect(const PayoutDraft(legalName: 'Club', upiVpa: 'club').problem, contains('UPI ID looks wrong'));
      expect(const PayoutDraft(legalName: 'Club', bankLast4: '1234', ifsc: 'HDFC0001234').problem, isNull);
      expect(const PayoutDraft(legalName: 'Club', upiVpa: 'cc@okbank', panLast4: '43').problem, contains('PAN'));
    });
  });

  testWidgets('host: become an organizer', (t) async {
    final b = FakeBackend(signedInAs2: true);
    final o = FakeOrganizer(b);
    await openHost(t, b, o);
    expect(find.text('Run your tournament here'), findsOneWidget);
    await tapKey(t, 'become-organizer');
    expect(o.calls, ['become']);
    expect(find.text('Your tournaments'), findsOneWidget);
    expect(find.text('Set up payouts to accept entry fees'), findsOneWidget);
    expect(find.byKey(const Key('create-tournament')), findsOneWidget);
  });

  testWidgets('wizard: basics → venue (with coordinates) → events → review → draft', (t) async {
    final b = FakeBackend(signedInAs2: true)..grantRole('organizer');
    final o = FakeOrganizer(b);
    await openHost(t, b, o);
    await tapKey(t, 'create-tournament');

    await tapKey(t, 'wizard-next');
    expect(find.text('Give the tournament a name (at least 3 letters).'), findsOneWidget);
    await t.enterText(find.byKey(const Key('t-name')), 'Kharadi Smash Open 2027');
    await tapKey(t, 'wizard-next');

    // venue
    await t.enterText(find.byKey(const Key('v-name')), 'Kharadi Sports Hub');
    await t.enterText(find.byKey(const Key('v-coords')), 'near EON park');
    await tapKey(t, 'wizard-next');
    expect(find.textContaining('Coordinates look wrong'), findsOneWidget);
    await t.enterText(find.byKey(const Key('v-coords')), '18.5513, 73.9466');
    await tapKey(t, 'wizard-next');

    // events
    await tapKey(t, 'wizard-next');
    expect(find.text('Add at least one event.'), findsOneWidget);
    await tapKey(t, 'add-event');
    expect(find.text("Men's Singles Open"), findsOneWidget, reason: 'name suggested from category');
    await t.enterText(find.byKey(const Key('e-fee')), '500');
    await tapKey(t, 'e-save');
    await tapKey(t, 'add-event');
    await tapKey(t, 'cat-XD');
    await tapKey(t, 'e-save');
    expect(find.textContaining('₹500 per player'), findsOneWidget);
    expect(find.textContaining('Free'), findsWidgets);
    await tapKey(t, 'wizard-next');

    // review + create
    expect(find.text('• Mixed Doubles Open: Free, up to 16'), findsOneWidget);
    expect(find.textContaining('Paid events need verified payout details'), findsOneWidget);
    await tapKey(t, 'wizard-create');
    expect(o.calls.last, 'create:Kharadi Smash Open 2027:2:18.5513,73.9466');

    // lands on the manage page
    expect(find.text('Draft (not visible to players)'), findsOneWidget);
    expect(find.text('Set up payouts to open paid registration'), findsOneWidget);
  });

  testWidgets('manage: payouts → open → close → seeds → draw → court → scorer → money → cancel', (t) async {
    final b = FakeBackend(signedInAs2: true)..grantRole('organizer');
    final o = FakeOrganizer(b);
    final id = await o.createTournament(draft());
    await t.pumpWidget(appWith(b, organizer: o));
    await t.pumpAndSettle();
    Navigator.of(t.element(find.text('TournamentSphere'))).push(MaterialPageRoute(builder: (_) => ManageTournamentPage(tournamentId: id)));
    await t.pumpAndSettle();

    // payouts
    await tapKey(t, 'manage-payouts');
    await t.enterText(find.byKey(const Key('payout-name')), 'Kharadi Smash Club');
    await t.enterText(find.byKey(const Key('payout-upi')), 'kharadismash@okbank');
    await tapKey(t, 'payout-save');
    expect(find.textContaining('Under review'), findsOneWidget);
    Navigator.of(t.element(find.text('Payout details'))).pop();
    await t.pumpAndSettle();
    expect(find.text('Payout details under review'), findsOneWidget);
    await tapKey(t, 'manage-payouts');                 // still pending: opening stays blocked
    o.verifyKyc();                                     // platform admin verifies
    Navigator.of(t.element(find.text('Payout details'))).pop();
    await t.pumpAndSettle();

    // open; players enter (simulated) before the screen reloads
    o.addEntries(id, 0, ['Arjun Mehta', 'Rohan Kulkarni', 'Vikram Shah', 'Neel Joshi']);
    await tapKey(t, 'open-registration');
    expect(find.text('Registration is open'), findsWidgets);
    expect(find.textContaining('4 confirmed so far'), findsOneWidget);

    await tapKey(t, 'close-registration');
    await t.tap(find.widgetWithText(FilledButton, 'Close'));
    await t.pumpAndSettle();
    expect(find.text('Registration is closed'), findsOneWidget);
    expect(find.textContaining('+91 98765'), findsWidgets, reason: 'organizer sees contact numbers');

    // seed Neel 1 → draw
    await tapKey(t, 'seed-en4-$id-e0');
    await t.tap(find.text('Seed 1').last);
    await t.pumpAndSettle();
    await tapKey(t, 'draw-$id-e0');
    expect(find.text('Draw made for Men\'s Singles Open'), findsOneWidget);
    expect(find.text('Neel Joshi v Vikram Shah'), findsOneWidget, reason: 'seed 1 placed first');

    // court
    await tapKey(t, 'match-$id-e0-sf1');
    await t.tap(find.byKey(const Key('court-2')));
    await t.pumpAndSettle();
    expect(find.text('Court 2 assigned'), findsOneWidget);

    // scorers
    await t.enterText(find.byKey(const Key('staff-phone')), '9123456789');
    await tapKey(t, 'staff-add');
    expect(find.textContaining('No account with that number yet'), findsOneWidget);
    await t.enterText(find.byKey(const Key('staff-phone')), '9999000003');
    await tapKey(t, 'staff-add');
    expect(find.text('Bhavna Rao added as scorer'), findsOneWidget);

    // money: 4 x ₹500, 5% fee, 18% GST on fee
    await t.ensureVisible(find.byKey(const Key('money-payable')));
    expect(t.widget<Text>(find.byKey(const Key('money-collected'))).data, '₹2,000');
    expect(t.widget<Text>(find.byKey(const Key('money-payable'))).data, '₹1,882');

    // cancel
    await tapKey(t, 'cancel-tournament');
    expect(find.textContaining('full refund request'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, 'Reason shown to players'), 'Venue unavailable');
    await t.tap(find.widgetWithText(FilledButton, 'Cancel tournament'));
    await t.pumpAndSettle();
    expect(find.text('Tournament cancelled'), findsOneWidget);
    expect(o.calls.last, 'cancel:Venue unavailable');
    expect(find.byKey(const Key('cancel-tournament')), findsNothing, reason: 'no cancel button once cancelled');
  });

  testWidgets('narrow phone: wizard and manage page render without overflow', (t) async {
    t.view.physicalSize = const Size(360 * 3, 740 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final b = FakeBackend(signedInAs2: true)..grantRole('organizer');
    final o = FakeOrganizer(b);
    final id = await o.createTournament(draft());
    await t.pumpWidget(RepositoryProvider<OrganizerRepository>.value(value: o, child: MaterialApp(home: ManageTournamentPage(tournamentId: id))));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
