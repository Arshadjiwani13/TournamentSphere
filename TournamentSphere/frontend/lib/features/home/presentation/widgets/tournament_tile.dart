import 'package:flutter/material.dart';

import '../../../../core/formatters.dart';
import '../../../tournaments/domain/tournament_summary.dart';

class TournamentTile extends StatelessWidget {
  const TournamentTile(this.tournament, {super.key});

  final TournamentSummary tournament;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = tournament;
    final place = [t.venueName, t.city].whereType<String>().join(', ');
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            [
              formatDateRange(t.startDate, t.endDate),
              if (place.isNotEmpty) place,
              if (t.distanceKm != null) '${t.distanceKm!.toStringAsFixed(1)} km',
            ].join(' · '),
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(t.minFeePaise == null || t.minFeePaise == 0 ? 'Free' : 'from ${formatFee(t.minFeePaise)}',
                style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(t.statusLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: switch (t.status) {
                    'registration_open' => Colors.green.shade700,
                    'in_progress' => theme.colorScheme.error,
                    _ => theme.disabledColor,
                  },
                )),
          ],
        ),
        onTap: () => ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${t.name} — details coming next'))),
      ),
    );
  }
}
