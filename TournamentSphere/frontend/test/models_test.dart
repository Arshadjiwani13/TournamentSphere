import 'package:flutter_test/flutter_test.dart';
import 'package:tournament_sphere/core/formatters.dart';
import 'package:tournament_sphere/features/tournaments/domain/match_card.dart';
import 'package:tournament_sphere/features/tournaments/domain/tournament_summary.dart';

void main() {
  test('TournamentSummary parses nearby_tournaments RPC rows', () {
    final t = TournamentSummary.fromJson({
      'id': 'abc', 'name': 'Pune Winter Open 2027', 'status': 'registration_open',
      'start_date': '2027-01-23', 'end_date': '2027-01-24', 'venue_name': 'Kharadi Shuttle Arena',
      'city': 'Pune', 'min_fee_paise': 50000, 'confirmed_entries': 12, 'distance_km': 8.4,
    });
    expect(t.minFeePaise, 50000);
    expect(t.distanceKm, 8.4);
    expect(t.registrationOpen, isTrue);
    expect(t.startDate, DateTime(2027, 1, 23));
  });

  test('TournamentSummary tolerates missing optional fields', () {
    final t = TournamentSummary.fromJson({
      'id': 'x', 'name': 'N', 'status': 'in_progress', 'start_date': '2027-01-01', 'end_date': '2027-01-01',
    });
    expect(t.minFeePaise, isNull);
    expect(t.confirmedEntries, 0);
  });

  test('status labels', () {
    TournamentSummary t(String s) => TournamentSummary(
        id: 'x', name: 'n', status: s, startDate: DateTime(2027), endDate: DateTime(2027));
    expect(t('registration_open').statusLabel, 'Open');
    expect(t('in_progress').statusLabel, 'Live');
    expect(t('registration_closed').statusLabel, 'Entries closed');
  });

  test('MatchCard parses match_cards view rows', () {
    final m = MatchCard.fromJson({
      'id': 'm', 'tournament_name': 'T', 'event_name': 'MS', 'status': 'live',
      'side_a': 'A / B', 'side_b': 'C / D', 'games_a': 1, 'games_b': 0, 'points_a': 14, 'points_b': 13,
      'serving_side': 'b', 'court': null,
    });
    expect(m.isLive, isTrue);
    expect(m.pointsA, 14);
    expect(m.servingSide, 'b');
  });

  test('fees are shown in rupees, Indian grouping', () {
    expect(formatFee(0), 'Free');
    expect(formatFee(null), 'Free');
    expect(formatFee(50000), '₹500');
    expect(formatFee(15000000), '₹1,50,000');
  });

  test('date ranges are compact', () {
    expect(formatDateRange(DateTime(2027, 1, 23), DateTime(2027, 1, 23)), '23 Jan');
    expect(formatDateRange(DateTime(2027, 1, 23), DateTime(2027, 1, 24)), '23–24 Jan');
    expect(formatDateRange(DateTime(2027, 1, 31), DateTime(2027, 2, 2)), '31 Jan – 2 Feb');
  });
}
