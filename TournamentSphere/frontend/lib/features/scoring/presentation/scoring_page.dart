import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/scoring_cubit.dart';
import '../data/scoring_repository.dart';
import '../domain/match_state.dart';

/// Court-side scoring (for assigned scorers) or a live read-only scoreboard.
class ScoringPage extends StatelessWidget {
  const ScoringPage({super.key, required this.matchId, this.readOnly = false});
  final String matchId;
  final bool readOnly;

  static Future<void> open(BuildContext context, String matchId, {bool readOnly = false}) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => ScoringPage(matchId: matchId, readOnly: readOnly)));

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (c) => ScoringCubit(c.read<ScoringRepository>(), matchId)..load(),
        child: _ScoringView(readOnly: readOnly),
      );
}

class _ScoringView extends StatelessWidget {
  const _ScoringView({required this.readOnly});
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ScoringCubit, ScoringState>(
      listenWhen: (a, b) => a.noticeId != b.noticeId && b.notice != null,
      listener: (context, s) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(s.notice!), duration: const Duration(seconds: 3))),
      builder: (context, s) {
        final m = s.match;
        final scorer = !readOnly && (m?.canScore ?? false);
        return Scaffold(
          appBar: AppBar(
            title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m == null
                  ? 'Match'
                  : [m.roundLabel, if (m.court != null) 'Court ${m.court}'].whereType<String>().join(' · ')),
              if (m?.eventName != null) Text(m!.eventName!, style: Theme.of(context).textTheme.bodySmall),
            ]),
            actions: [if (scorer && m != null && !m.isFinished) _Menu(match: m)],
          ),
          body: m == null
              ? Center(child: s.loading ? const CircularProgressIndicator() : const Text('Match not found.'))
              : SafeArea(child: _Board(state: s, scorer: scorer)),
        );
      },
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.state, required this.scorer});
  final ScoringState state;
  final bool scorer;

  @override
  Widget build(BuildContext context) {
    final m = state.view!;
    final cubit = context.read<ScoringCubit>();
    final top = state.swapped ? Side.b : Side.a;
    final bottom = top == Side.a ? Side.b : Side.a;
    final canTap = scorer && m.isLive && !state.working;

    Widget half(Side s) => Expanded(
          child: _SideHalf(
            side: s, match: m, points: m.pointsOf(s), enabled: canTap,
            onTap: () {
              HapticFeedback.selectionClick();
              cubit.tap(s);
            },
          ),
        );

    return Column(children: [
      _StatusStrip(state: state),
      if (state.announcement != Announcement.none) _AnnouncementBanner(state: state),
      if (m.isReady && scorer) Expanded(child: _StartPanel(match: m)),
      if (m.status == 'pending')
        const Expanded(child: Center(child: Text('Waiting for earlier results to decide the players.'))),
      if (!m.isReady && m.status != 'pending' || (m.isReady && !scorer)) ...[
        half(top),
        Container(height: 3, color: Theme.of(context).colorScheme.outline),
        half(bottom),
      ],
      _GameHistory(match: m),
      if (scorer && (m.isLive || m.status == 'completed')) _BottomBar(state: state),
    ]);
  }
}

class _StatusStrip extends StatelessWidget {
  const _StatusStrip({required this.state});
  final ScoringState state;

  @override
  Widget build(BuildContext context) {
    final m = state.view!;
    final theme = Theme.of(context);
    final String text;
    if (m.isFinished) {
      final w = m.winner;
      text = w == null
          ? 'Finished'
          : m.status == 'completed'
              ? '${m.nameOf(w)} wins ${m.scoreline}'
              : '${m.nameOf(w)} wins (${m.status}${m.resultNote != null ? ': ${m.resultNote}' : ''})';
    } else if (m.isLive) {
      text = [
        'Game ${m.currentGame}',
        if (m.pressureLabel != null) m.pressureLabel!,
      ].join(' · ');
    } else {
      text = m.rules.label ?? 'Not started';
    }
    final pressure = m.isLive && m.pressureLabel != null;
    return Container(
      width: double.infinity,
      color: m.isFinished ? Colors.green.shade700 : pressure ? theme.colorScheme.errorContainer : theme.colorScheme.surfaceContainerHigh,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Text(text,
          key: const Key('status-strip'),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
              color: m.isFinished ? Colors.white : null, fontWeight: pressure || m.isFinished ? FontWeight.w700 : null)),
    );
  }
}

class _AnnouncementBanner extends StatelessWidget {
  const _AnnouncementBanner({required this.state});
  final ScoringState state;

  @override
  Widget build(BuildContext context) {
    final m = state.match!;
    final g = state.lastGame;
    final (icon, text) = switch (state.announcement) {
      Announcement.interval => (Icons.timer_outlined, 'Interval'),
      Announcement.changeEnds => (Icons.swap_vert, 'Interval · players change ends'),
      Announcement.gameOver => (
          Icons.swap_vert,
          g == null || g.winner == null
              ? 'Game over · players change ends'
              : 'Game ${g.gameNo} to ${m.nameOf(g.winner!)} '
                  '${g.winner == Side.a ? '${g.pointsA}–${g.pointsB}' : '${g.pointsB}–${g.pointsA}'} · players change ends'),
      Announcement.matchOver => (Icons.emoji_events_outlined, 'Match over'),
      Announcement.none => (Icons.info_outline, ''),
    };
    return Material(
      color: Theme.of(context).colorScheme.tertiaryContainer,
      child: ListTile(
        key: const Key('announcement'),
        leading: Icon(icon),
        title: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: IconButton(
          tooltip: 'Dismiss',
          icon: const Icon(Icons.close),
          onPressed: () => context.read<ScoringCubit>().dismissAnnouncement(),
        ),
      ),
    );
  }
}

class _SideHalf extends StatelessWidget {
  const _SideHalf({required this.side, required this.match, required this.points, required this.enabled, required this.onTap});
  final Side side;
  final MatchState match;
  final int points;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final bg = side == Side.a ? cs.primaryContainer : cs.secondaryContainer;
    final fg = side == Side.a ? cs.onPrimaryContainer : cs.onSecondaryContainer;
    final name = match.nameOf(side);
    final serving = match.isLive && match.serving == side;
    final won = match.isFinished && match.winner == side;
    final pressure = match.hasMatchPoint(side) ? 'Match point' : match.hasGamePoint(side) ? 'Game point' : null;
    final games = match.gamesOf(side);

    return Semantics(
      button: enabled,
      excludeSemantics: true,
      label: '${enabled ? 'Point to ' : ''}$name, $points points, $games ${games == 1 ? 'game' : 'games'}'
          '${serving ? ', serving' : ''}${pressure != null ? ', $pressure' : ''}',
      child: Material(
        color: bg,
        child: InkWell(
          key: Key('point-${side.name}'),
          onTap: enabled ? onTap : null,
          child: LayoutBuilder(builder: (context, c) {
            final big = (c.maxHeight * 0.48).clamp(40.0, 160.0);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (won) Icon(Icons.emoji_events, color: fg),
                  Flexible(
                    child: Text(name,
                        textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(color: fg, fontWeight: FontWeight.w600)),
                  ),
                ]),
                Text('$points',
                    key: Key('points-${side.name}'),
                    style: TextStyle(fontSize: big, height: 1.0, fontWeight: FontWeight.w800, color: fg,
                        fontFeatures: const [FontFeature.tabularFigures()])),
                Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
                  _Pill('Games $games', fg),
                  if (serving) _Pill('Serving', fg, filled: true),
                  if (pressure != null) _Pill(pressure, cs.error, filled: true),
                ]),
              ]),
            );
          }),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.color, {this.filled = false});
  final String text;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: filled ? color : null,
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(text,
            style: TextStyle(
                color: filled ? Theme.of(context).colorScheme.surface : color, fontWeight: FontWeight.w600, fontSize: 13)),
      );
}

class _GameHistory extends StatelessWidget {
  const _GameHistory({required this.match});
  final MatchState match;

  @override
  Widget build(BuildContext context) {
    final done = match.games.where((g) => g.winner != null).toList();
    if (done.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Wrap(spacing: 8, runSpacing: 4, alignment: WrapAlignment.center, children: [
        for (final g in done)
          Chip(
            visualDensity: VisualDensity.compact,
            label: Text('Game ${g.gameNo}: ${match.nameOf(g.winner!).split(' ').first} '
                '${g.winner == Side.a ? '${g.pointsA}–${g.pointsB}' : '${g.pointsB}–${g.pointsA}'}'),
          ),
      ]),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.state});
  final ScoringState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ScoringCubit>();
    final busy = state.working || state.pending.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(children: [
        Expanded(
          child: FilledButton.tonalIcon(
            key: const Key('undo'),
            onPressed: busy ? null : cubit.undo,
            icon: const Icon(Icons.undo),
            label: const Text('Undo last point'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
        ),
        if (state.match!.isFinished) ...[
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: const Text('Back to matches'),
            ),
          ),
        ],
      ]),
    );
  }
}

class _StartPanel extends StatefulWidget {
  const _StartPanel({required this.match});
  final MatchState match;

  @override
  State<_StartPanel> createState() => _StartPanelState();
}

class _StartPanelState extends State<_StartPanel> {
  Side? _server;

  @override
  Widget build(BuildContext context) {
    final m = widget.match;
    final theme = Theme.of(context);
    return ListView(padding: const EdgeInsets.all(24), children: [
      Text('${m.nameOf(Side.a)}\nv\n${m.nameOf(Side.b)}',
          textAlign: TextAlign.center, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 24),
      Text('Who serves first?', style: theme.textTheme.titleMedium),
      const SizedBox(height: 4),
      Text('Decided by the toss.', style: theme.textTheme.bodySmall),
      const SizedBox(height: 12),
      for (final s in Side.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ChoiceChip(
            key: Key('server-${s.name}'),
            label: SizedBox(width: double.infinity, child: Text(m.nameOf(s))),
            selected: _server == s,
            onSelected: (_) => setState(() => _server = s),
          ),
        ),
      const SizedBox(height: 16),
      FilledButton(
        key: const Key('start-match'),
        onPressed: _server == null ? null : () => context.read<ScoringCubit>().start(_server!),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
        child: const Text('Start match'),
      ),
      const SizedBox(height: 8),
      Text(m.rules.label ?? '', textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
    ]);
  }
}

class _Menu extends StatelessWidget {
  const _Menu({required this.match});
  final MatchState match;

  Future<void> _walkover(BuildContext context) async {
    final cubit = context.read<ScoringCubit>();
    final live = match.isLive;
    Side? winner;
    String reason = live ? 'Injury' : 'No-show';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, set) {
        return AlertDialog(
          title: Text(live ? 'Retirement' : 'Walkover'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Who wins?'),
            for (final s in Side.values)
              RadioListTile<Side>(
                value: s, groupValue: winner, onChanged: (v) => set(() => winner = v),
                title: Text(match.nameOf(s)), contentPadding: EdgeInsets.zero,
              ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: reason,
              decoration: const InputDecoration(labelText: 'Reason'),
              items: const ['Injury', 'No-show', 'Illness', 'Disqualified', 'Other']
                  .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                  .toList(),
              onChanged: (v) => set(() => reason = v ?? reason),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            FilledButton(onPressed: winner == null ? null : () => Navigator.pop(c, true), child: const Text('Confirm')),
          ],
        );
      }),
    );
    if (ok == true && winner != null) await cubit.walkover(winner!, reason);
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        tooltip: 'More',
        onSelected: (v) => v == 'swap' ? context.read<ScoringCubit>().swapEnds() : _walkover(context),
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'swap', child: ListTile(leading: Icon(Icons.swap_vert), title: Text('Swap ends on screen'))),
          PopupMenuItem(
              value: 'wo',
              child: ListTile(leading: const Icon(Icons.flag_outlined), title: Text(match.isLive ? 'Retirement…' : 'Walkover…'))),
        ],
      );
}
