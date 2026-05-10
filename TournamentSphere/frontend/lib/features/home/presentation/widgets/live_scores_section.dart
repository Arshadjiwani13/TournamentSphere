import 'package:flutter/material.dart';

class LiveScoresSection extends StatelessWidget {
  const LiveScoresSection({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Determine card width based on screen size
        double cardWidth = constraints.maxWidth < 600 
            ? constraints.maxWidth / 2.2  // Smaller screens
            : constraints.maxWidth / 3.5; // Larger screens

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _buildLiveScoreCards(cardWidth),
          ),
        );
      },
    );
  }

  List<Widget> _buildLiveScoreCards(double cardWidth) {
    return [
      _LiveScoreCard(
        width: cardWidth,
        sport: 'Football',
        team1: 'Manchester City',
        team2: 'Liverpool',
        score: '2 - 1',
      ),
      _LiveScoreCard(
        width: cardWidth,
        sport: 'Basketball',
        team1: 'Lakers',
        team2: 'Warriors',
        score: '85 - 82',
      ),
      _LiveScoreCard(
        width: cardWidth,
        sport: 'Tennis',
        team1: 'Nadal',
        team2: 'Djokovic',
        score: '2 - 1',
      ),
    ];
  }
}

class _LiveScoreCard extends StatelessWidget {
  final double width;
  final String sport;
  final String team1;
  final String team2;
  final String score;

  const _LiveScoreCard({
    required this.width,
    required this.sport,
    required this.team1,
    required this.team2,
    required this.score,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            sport,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$team1 vs $team2',
            style: const TextStyle(fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            score,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
