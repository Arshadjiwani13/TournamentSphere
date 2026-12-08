import 'package:equatable/equatable.dart';

/// A match scoreboard row (from the `match_cards` view).
class MatchCard extends Equatable {
  const MatchCard({
    required this.id,
    required this.tournamentName,
    required this.eventName,
    required this.status,
    this.sideA,
    this.sideB,
    this.court,
    this.gamesA = 0,
    this.gamesB = 0,
    this.pointsA,
    this.pointsB,
    this.servingSide,
  });

  final String id;
  final String tournamentName;
  final String eventName;
  final String status;
  final String? sideA;
  final String? sideB;
  final String? court;
  final int gamesA;
  final int gamesB;
  final int? pointsA;
  final int? pointsB;
  final String? servingSide;

  bool get isLive => status == 'live';

  factory MatchCard.fromJson(Map<String, dynamic> json) => MatchCard(
        id: json['id'] as String,
        tournamentName: json['tournament_name'] as String,
        eventName: json['event_name'] as String,
        status: json['status'] as String,
        sideA: json['side_a'] as String?,
        sideB: json['side_b'] as String?,
        court: json['court'] as String?,
        gamesA: (json['games_a'] as num?)?.toInt() ?? 0,
        gamesB: (json['games_b'] as num?)?.toInt() ?? 0,
        pointsA: (json['points_a'] as num?)?.toInt(),
        pointsB: (json['points_b'] as num?)?.toInt(),
        servingSide: json['serving_side'] as String?,
      );

  @override
  List<Object?> get props =>
      [id, tournamentName, eventName, status, sideA, sideB, court, gamesA, gamesB, pointsA, pointsB, servingSide];
}
