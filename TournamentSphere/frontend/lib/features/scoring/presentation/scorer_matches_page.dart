import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors.dart';
import '../data/scoring_repository.dart';
import '../domain/match_state.dart';
import 'scoring_page.dart';

/// Matches the signed-in scorer is assigned to.
class ScorerMatchesPage extends StatefulWidget {
  const ScorerMatchesPage({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScorerMatchesPage()));

  @override
  State<ScorerMatchesPage> createState() => _ScorerMatchesPageState();
}

class _ScorerMatchesPageState extends State<ScorerMatchesPage> {
  List<ScorerMatch>? _matches;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await context.read<ScoringRepository>().scorerMatches();
      if (mounted) setState(() { _matches = list; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
  }

  static const _labels = {'live': 'Live now', 'scheduled': 'Ready to start', 'pending': 'Waiting for earlier results',
    'completed': 'Finished recently', 'walkover': 'Finished recently', 'retired': 'Finished recently'};

  @override
  Widget build(BuildContext context) {
    final list = _matches;
    final theme = Theme.of(context);
    Widget body;
    if (list == null) {
      body = Center(child: _error == null ? const CircularProgressIndicator() : Text(_error!));
    } else if (list.isEmpty) {
      body = const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text("No matches to score. Organizers add scorers from their tournament's staff list.", textAlign: TextAlign.center),
        ),
      );
    } else {
      final children = <Widget>[];
      String? section;
      for (final m in list) {
        final label = _labels[m.status] ?? m.status;
        if (label != section) {
          section = label;
          children.add(Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
            child: Text(label, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          ));
        }
        final score = m.status == 'live' ? ' · ${m.gamesA}–${m.gamesB} in games, ${m.pointsA ?? 0}–${m.pointsB ?? 0}' : '';
        children.add(Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: ListTile(
            key: Key('scorer-match-${m.id}'),
            enabled: m.status != 'pending',
            leading: CircleAvatar(child: Text(m.court ?? '–')),
            title: Text('${m.sideA ?? 'TBD'} v ${m.sideB ?? 'TBD'}'),
            subtitle: Text('${m.eventName} · ${m.roundLabel ?? ''}$score\n${m.tournamentName}'),
            isThreeLine: true,
            trailing: m.status == 'live' ? Icon(Icons.circle, color: theme.colorScheme.error, size: 12) : const Icon(Icons.chevron_right),
            onTap: () async {
              await ScoringPage.open(context, m.id);
              _load();
            },
          ),
        ));
      }
      body = RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.only(bottom: 24), children: children));
    }
    return Scaffold(appBar: AppBar(title: const Text('Matches to score')), body: body);
  }
}
