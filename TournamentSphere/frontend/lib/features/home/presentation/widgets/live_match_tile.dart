import 'package:flutter/material.dart';

import '../../../scoring/presentation/scoring_page.dart';
import '../../../tournaments/domain/match_card.dart';

/// Fixed-width live scoreboard card (fixed width avoids the unbounded-width
/// layout crash of the original prototype inside horizontal lists).
class LiveMatchTile extends StatelessWidget {
  const LiveMatchTile(this.match, {super.key});

  static const width = 240.0;
  final MatchCard match;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget row(String? name, int games, int? points, bool serving) => Row(
      children: [
        SizedBox(
          width: 14,
          child: serving ? const Icon(Icons.circle, size: 8) : null,
        ),
        Expanded(child: Text(name ?? 'TBD', overflow: TextOverflow.ellipsis)),
        Text('$games', style: theme.textTheme.bodySmall),
        const SizedBox(width: 12),
        SizedBox(
          width: 28,
          child: Text(
            '${points ?? 0}',
            textAlign: TextAlign.end,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );

    return SizedBox(
      width: width,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('live-${match.id}'),
          onTap: () => ScoringPage.open(context, match.id, readOnly: true),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${match.eventName}${match.court != null ? ' · Court ${match.court}' : ''}',
                  style: theme.textTheme.labelSmall,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                row(
                  match.sideA,
                  match.gamesA,
                  match.pointsA,
                  match.servingSide == 'a',
                ),
                const SizedBox(height: 4),
                row(
                  match.sideB,
                  match.gamesB,
                  match.pointsB,
                  match.servingSide == 'b',
                ),
                const Spacer(),
                Text(
                  match.tournamentName,
                  style: theme.textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
