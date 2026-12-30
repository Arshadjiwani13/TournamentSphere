import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tournament_sphere/features/home/presentation/widgets/tournament_tile.dart';

import 'fake_backend.dart';

Future<void> tapKey(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> openDetails(WidgetTester t) async {
  await t.tap(find.descendant(of: find.byType(TournamentTile), matching: find.text('Pune Winter Open 2027')).first);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('sign in with phone OTP, wrong code first, then complete profile', (t) async {
    final b = FakeBackend(completeProfile: false);
    await t.pumpWidget(appWith(b));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('home-sign-in')));
    await t.pumpAndSettle();
    final send = find.byKey(const Key('signin-send'));
    await t.enterText(find.byKey(const Key('signin-phone')), '12345');
    await t.pump();
    expect(t.widget<FilledButton>(send).onPressed, isNull, reason: 'invalid Indian mobile number');
    await t.enterText(find.byKey(const Key('signin-phone')), '9999000002');
    await t.pump();
    await t.tap(send);
    await t.pumpAndSettle();
    expect(b.sentOtps, ['+919999000002']);
    expect(find.text('Sent to +91 99990 00002'), findsOneWidget);

    await t.enterText(find.byKey(const Key('signin-code')), '000000');
    await t.pump();
    await t.tap(find.byKey(const Key('signin-verify')));
    await t.pumpAndSettle();
    expect(find.textContaining('wrong or has expired'), findsOneWidget);

    await t.enterText(find.byKey(const Key('signin-code')), '123456');
    await t.pump();
    await t.tap(find.byKey(const Key('signin-verify')));
    await t.pumpAndSettle();
    expect(find.text('Almost there'), findsOneWidget, reason: 'new player completes profile');

    await t.enterText(find.byKey(const Key('profile-name')), 'Arjun Mehta');
    await t.tap(find.text('Male'));
    await t.tap(find.byKey(const Key('profile-dob')));
    await t.pumpAndSettle();
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('profile-save')));
    await t.pumpAndSettle();

    expect(find.byKey(const Key('home-account')), findsOneWidget, reason: 'back on home, signed in');
    expect(find.byKey(const Key('home-sign-in')), findsNothing);
  });

  testWidgets('details page shows events, fees and availability; register asks to sign in', (t) async {
    await t.pumpWidget(appWith(FakeBackend()));
    await t.pumpAndSettle();
    await openDetails(t);

    expect(find.text("Men's Singles Open"), findsOneWidget);
    expect(find.text('Mixed Doubles Open'), findsOneWidget);
    expect(find.text('₹500'), findsOneWidget);
    expect(find.text('8 of 8 spots left'), findsNWidgets(2));
    expect(find.text('Organised by Priya Deshpande'), findsOneWidget);

    await tapKey(t, 'register-ms');
    expect(find.text('Sign in with your mobile number'), findsOneWidget);
  });

  testWidgets('register for a paid singles event and pay in checkout', (t) async {
    final b = FakeBackend(signedInAs2: true);
    await t.pumpWidget(appWith(b));
    await t.pumpAndSettle();
    await openDetails(t);

    await tapKey(t, 'register-ms');
    expect(find.text('Your spot is held for 30 minutes while you pay.'), findsOneWidget);
    await t.tap(find.text('Register and pay ₹500'));
    await t.pumpAndSettle();

    expect(find.text('Test checkout'), findsOneWidget);
    expect(find.text('No real money moves'), findsOneWidget);
    expect(find.byKey(const Key('checkout-amount')), findsOneWidget);
    await t.tap(find.byKey(const Key('checkout-pay')));
    await t.pumpAndSettle();

    expect(find.text("Payment received. You're in!"), findsOneWidget);
    expect(find.text("You're in"), findsOneWidget);
    expect(find.text('7 of 8 spots left'), findsOneWidget);
  });

  testWidgets('ineligible player sees a plain-language reason', (t) async {
    final b = FakeBackend();
    b.signInAs('919999000003'); // Bhavna (female)
    await t.pumpWidget(appWith(b));
    await t.pumpAndSettle();
    await openDetails(t);
    await tapKey(t, 'register-ms');
    await t.tap(find.byKey(const Key('register-submit')));
    await t.pumpAndSettle();
    expect(find.text('Not eligible: MS event requires male players.'), findsOneWidget);
  });

  testWidgets('mixed doubles: partner lookup by phone, then free registration', (t) async {
    await t.pumpWidget(appWith(FakeBackend(signedInAs2: true)));
    await t.pumpAndSettle();
    await openDetails(t);
    await tapKey(t, 'register-xd');

    expect(find.text('Mixed doubles: one man and one woman'), findsOneWidget);
    expect(t.widget<FilledButton>(find.byKey(const Key('register-submit'))).onPressed, isNull, reason: 'partner needed first');

    await t.enterText(find.byKey(const Key('partner-phone')), '9876543210');
    await t.pump();
    await t.tap(find.byKey(const Key('partner-find')));
    await t.pumpAndSettle();
    expect(find.textContaining('No player with that number yet'), findsOneWidget);

    await t.enterText(find.byKey(const Key('partner-phone')), '9999000003');
    await t.pump();
    await t.tap(find.byKey(const Key('partner-find')));
    await t.pumpAndSettle();
    expect(find.text('Bhavna Rao'), findsOneWidget);

    await t.tap(find.text('Register (free)'));
    await t.pumpAndSettle();
    expect(find.text("You're registered!"), findsOneWidget);
    expect(find.text("You're in with Bhavna Rao"), findsOneWidget);
  });

  testWidgets('declined payment keeps the hold; pay later from My entries; then withdraw with refund', (t) async {
    await t.pumpWidget(appWith(FakeBackend(signedInAs2: true)));
    await t.pumpAndSettle();
    await openDetails(t);
    await tapKey(t, 'register-ms');
    await t.tap(find.byKey(const Key('register-submit')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('checkout-decline')));
    await t.pumpAndSettle();
    expect(find.textContaining('Payment declined. Your spot is still held'), findsOneWidget);
    expect(find.textContaining('Payment pending'), findsOneWidget);

    // My entries
    Navigator.of(t.element(find.text('Tournament'))).pop();
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('home-my-entries')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('entry-status-e1')), findsOneWidget);
    expect(find.text('Payment pending'), findsOneWidget);
    await t.tap(find.byKey(const Key('mypay-e1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('checkout-pay')));
    await t.pumpAndSettle();
    expect(find.text('Confirmed · paid'), findsOneWidget);

    await t.tap(find.text('Withdraw'));
    await t.pumpAndSettle();
    expect(find.textContaining('a full refund of ₹500 is requested'), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, 'Withdraw'));
    await t.pumpAndSettle();
    expect(find.text('Withdrawn · refund requested'), findsOneWidget);
  });

  testWidgets('narrow phone: details and register sheet render without overflow', (t) async {
    t.view.physicalSize = const Size(360 * 3, 740 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(appWith(FakeBackend(signedInAs2: true)));
    await t.pumpAndSettle();
    await openDetails(t);
    expect(t.takeException(), isNull);
    await tapKey(t, 'register-xd');
    expect(t.takeException(), isNull);
  });
}
