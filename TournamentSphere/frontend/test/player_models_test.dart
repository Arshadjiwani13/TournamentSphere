import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tournament_sphere/core/errors.dart';
import 'package:tournament_sphere/features/auth/domain/profile.dart';
import 'package:tournament_sphere/features/tournaments/domain/tournament_details.dart';

void main() {
  test('tournament_details RPC JSON parses, including availability and my entries', () {
    final d = TournamentDetails.fromJson({
      'tournament': {'id': 't', 'name': 'Open', 'status': 'registration_open', 'start_date': '2027-01-23',
        'end_date': '2027-01-24', 'registration_deadline': '2027-01-20T18:29:00+00:00', 'organizer_name': 'Priya'},
      'venue': {'name': 'Hall', 'city': 'Pune', 'courts': 4, 'lat': 18.55, 'lng': 73.93},
      'events': [{'id': 'e', 'category': 'XD', 'category_label': 'Mixed Doubles', 'name': 'XD', 'format': 'knockout',
        'scoring_label': 'x', 'entry_fee_paise': 0, 'max_entries': 8, 'status': 'open', 'players': 2, 'gender_rule': 'mixed',
        'confirmed': 3, 'held': 1, 'waitlisted': 0, 'spots_left': 4, 'max_age': 18}],
      'my_entries': [{'id': 'x', 'event_id': 'e', 'status': 'pending_payment', 'payment_due_at': '2027-01-01T10:00:00+00:00',
        'can_pay': true, 'partner_name': 'Bhavna'}],
    });
    expect(d.venue!.courts, 4);
    expect(d.events.single.isDoubles, isTrue);
    expect(d.events.single.spotsLeft, 4);
    expect(d.events.single.ageLabel, 'Under 19');
    expect(d.entryFor('e')!.partnerName, 'Bhavna');
    expect(d.registrationDeadline!.isUtc, isFalse, reason: 'shown in local time');
  });

  test('profile completeness and phone display', () {
    const p = Profile(id: 'u', phone: '919999000002');
    expect(p.isComplete, isFalse);
    expect(p.displayPhone, '+91 99990 00002');
    expect(Profile(id: 'u', fullName: 'Arjun', gender: Gender.male, dateOfBirth: DateTime(1995)).isComplete, isTrue);
  });

  test('backend error codes become plain messages', () {
    expect(friendlyError(const PostgrestException(message: 'INELIGIBLE: age 25 outside *-18')), 'Not eligible: age 25 outside *-18.');
    expect(friendlyError(const PostgrestException(message: 'ALREADY_REGISTERED: x')), 'You or your partner are already entered in this event.');
    expect(friendlyError(const PostgrestException(message: 'PAYMENT_WINDOW_EXPIRED')), contains('30-minute hold has expired'));
    expect(friendlyError(const AuthException('Token has expired or is invalid')), contains('wrong or has expired'));
    expect(friendlyError(Exception('boom')), 'Something went wrong. Please try again.');
  });
}
