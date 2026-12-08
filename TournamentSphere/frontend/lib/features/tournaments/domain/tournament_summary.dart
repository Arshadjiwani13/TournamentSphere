import 'package:equatable/equatable.dart';

/// A tournament as shown in lists (from the `tournament_cards` view or the
/// `nearby_tournaments` RPC).
class TournamentSummary extends Equatable {
  const TournamentSummary({
    required this.id,
    required this.name,
    required this.status,
    required this.startDate,
    required this.endDate,
    this.venueName,
    this.city,
    this.minFeePaise,
    this.confirmedEntries = 0,
    this.distanceKm,
  });

  final String id;
  final String name;
  final String status;
  final DateTime startDate;
  final DateTime endDate;
  final String? venueName;
  final String? city;
  final int? minFeePaise;
  final int confirmedEntries;
  final double? distanceKm;

  bool get registrationOpen => status == 'registration_open';

  /// Short status label for lists.
  String get statusLabel => switch (status) {
        'registration_open' => 'Open',
        'registration_closed' => 'Entries closed',
        'in_progress' => 'Live',
        'completed' => 'Finished',
        'cancelled' => 'Cancelled',
        _ => 'Draft',
      };

  factory TournamentSummary.fromJson(Map<String, dynamic> json) => TournamentSummary(
        id: json['id'] as String,
        name: json['name'] as String,
        status: json['status'] as String,
        startDate: DateTime.parse(json['start_date'] as String),
        endDate: DateTime.parse(json['end_date'] as String),
        venueName: json['venue_name'] as String?,
        city: json['city'] as String?,
        minFeePaise: (json['min_fee_paise'] as num?)?.toInt(),
        confirmedEntries: (json['confirmed_entries'] as num?)?.toInt() ?? 0,
        distanceKm: (json['distance_km'] as num?)?.toDouble(),
      );

  @override
  List<Object?> get props =>
      [id, name, status, startDate, endDate, venueName, city, minFeePaise, confirmedEntries, distanceKm];
}
