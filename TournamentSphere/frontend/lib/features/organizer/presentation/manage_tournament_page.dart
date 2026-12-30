import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/errors.dart';
import '../../../core/formatters.dart';
import '../../scoring/presentation/scoring_page.dart';
import '../data/organizer_repository.dart';
import '../domain/organizer_models.dart';
import 'payout_page.dart';

/// Run a tournament: registration, entries and seeds, draws, courts, scorers, money.
class ManageTournamentPage extends StatefulWidget {
  const ManageTournamentPage({super.key, required this.tournamentId});
  final String tournamentId;

  static Future<void> open(BuildContext context, String id) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => ManageTournamentPage(tournamentId: id)));

  @override
  State<ManageTournamentPage> createState() => _ManageTournamentPageState();
}

class _ManageTournamentPageState extends State<ManageTournamentPage> {
  AdminView? _view;
  String? _error;
  bool _busy = false;

  OrganizerRepository get _repo => context.read<OrganizerRepository>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final v = await _repo.admin(widget.tournamentId);
      if (mounted) setState(() { _view = v; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
  }

  /// Runs an action, shows success or the plain-language error, then reloads.
  Future<void> _run(Future<void> Function() action, {String? success}) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      if (success != null) messenger..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(success)));
    } catch (e) {
      messenger..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(friendlyError(e))));
    } finally {
      await _load();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String body, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Not now')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final v = _view;
    return Scaffold(
      appBar: AppBar(title: Text(v?.name ?? 'Tournament')),
      body: v == null
          ? Center(child: _error == null ? const CircularProgressIndicator() : Text(_error!))
          : AbsorbPointer(
              absorbing: _busy,
              child: RefreshIndicator(
                onRefresh: _load,
                child: ListView(padding: const EdgeInsets.only(bottom: 40), children: [
                  if (_busy) const LinearProgressIndicator(),
                  _header(v),
                  _nextStep(v),
                  _sectionTitle('Events'),
                  for (final (i, e) in v.events.indexed) _eventTile(v, e, expanded: i == 0),
                  _sectionTitle('Scorers'),
                  _staff(v),
                  if (v.needsKyc || v.money.collected > 0) ...[_sectionTitle('Money'), _money(v)],
                  if (v.isOwner && !const {'completed', 'cancelled'}.contains(v.status)) _cancel(v),
                ]),
              ),
            ),
    );
  }

  Widget _sectionTitle(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
        child: Text(t, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
      );

  static String statusLabel(String s) => switch (s) {
        'draft' => 'Draft (not visible to players)', 'registration_open' => 'Registration open',
        'registration_closed' => 'Registration closed', 'in_progress' => 'Matches in progress',
        'completed' => 'Finished', 'cancelled' => 'Cancelled', _ => s,
      };

  Widget _header(AdminView v) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.primaryContainer,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(statusLabel(v.status), key: const Key('manage-status'), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text([formatDateRange(v.startDate, v.endDate), if (v.venueName != null) '${v.venueName}, ${v.venueCity}', if (v.courts != null) '${v.courts} courts'].join(' · ')),
        if (v.deadline != null) Text('Registration closes ${DateFormat('d MMM, h:mm a').format(v.deadline!)}'),
      ]),
    );
  }

  Widget _nextStep(AdminView v) {
    final theme = Theme.of(context);
    Widget card(IconData icon, String title, String body, List<Widget> actions) => Card(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Icon(icon), const SizedBox(width: 8), Expanded(child: Text(title, style: theme.textTheme.titleMedium))]),
              const SizedBox(height: 6),
              Text(body),
              if (actions.isNotEmpty) ...[const SizedBox(height: 12), Wrap(spacing: 8, runSpacing: 8, children: actions)],
            ]),
          ),
        );

    switch (v.status) {
      case 'draft':
      case 'registration_closed' when !v.events.any((e) => e.hasDraw):
        final reopening = v.status == 'registration_closed';
        if (v.kycBlocksOpening && !reopening) {
          return card(Icons.account_balance_outlined,
              v.kycStatus == 'pending' ? 'Payout details under review' : 'Set up payouts to open paid registration',
              v.kycStatus == 'pending'
                  ? 'Your events charge an entry fee, so registration opens once your payout details are verified.'
                  : 'Your events charge an entry fee. Add where the money should go; we verify it before registration opens.',
              [
                FilledButton(key: const Key('manage-payouts'), onPressed: () async {
                  await PayoutPage.open(context);
                  _load();
                }, child: Text(v.kycStatus == 'not_started' ? 'Add payout details' : 'View payout details')),
              ]);
        }
        return card(Icons.campaign_outlined, reopening ? 'Registration is closed' : 'Ready to open registration',
            reopening ? 'Make the draw for each event below, or reopen registration if you want more entries.'
                : 'Players will see the tournament near them and can register${v.needsKyc ? ' and pay' : ''}.',
            [
              FilledButton(
                key: const Key('open-registration'),
                onPressed: () => _run(() => _repo.openRegistration(v.id), success: 'Registration is open'),
                child: Text(reopening ? 'Reopen registration' : 'Open registration'),
              ),
            ]);
      case 'registration_open':
        final total = v.events.fold<int>(0, (n, e) => n + e.confirmed);
        return card(Icons.how_to_reg, 'Registration is open', '$total confirmed so far. Close registration when you are ready to make the draw. '
            'Unpaid holds are released when you close.', [
          FilledButton(
            key: const Key('close-registration'),
            onPressed: () async {
              if (await _confirm('Close registration?', 'Players can no longer enter. Entries still awaiting payment are released.', 'Close')) {
                await _run(() => _repo.closeRegistration(v.id), success: 'Registration closed. Make the draws below.');
              }
            },
            child: const Text('Close registration'),
          ),
        ]);
      case 'registration_closed':
      case 'in_progress':
        final ready = v.events.where((e) => e.hasDraw).length;
        return card(Icons.account_tree_outlined, v.status == 'in_progress' ? 'Matches in progress' : 'Draws',
            '$ready of ${v.events.length} event draws made. Assign courts and scorers; scores appear live for everyone.', const []);
      case 'completed':
        return card(Icons.emoji_events_outlined, 'Tournament finished', 'All events are complete.', const []);
      default:
        return card(Icons.block, 'Cancelled', '${v.refundsPending} refund(s) waiting to be processed.', const []);
    }
  }

  Widget _eventTile(AdminView v, AdminEvent e, {required bool expanded}) {
    final theme = Theme.of(context);
    final canSeed = e.status == 'open' && v.status != 'cancelled';
    final canDraw = const {'registration_closed', 'in_progress'}.contains(v.status) &&
        const {'open', 'draw_published'}.contains(e.status) && !e.playStarted;
    final rounds = <String, List<AdminMatch>>{};
    for (final m in e.matches) {
      rounds.putIfAbsent(m.roundLabel, () => []).add(m);
    }
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ExpansionTile(
        key: Key('event-${e.id}'),
        initiallyExpanded: expanded,
        title: Text(e.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text([
          '${e.confirmed}/${e.maxEntries} confirmed',
          if (e.held > 0) '${e.held} awaiting payment',
          if (e.waitlisted > 0) '${e.waitlisted} waitlisted',
          formatFee(e.feePaise),
        ].join(' · ')),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (e.entries.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('No entries yet.')),
          for (final en in e.entries)
            ListTile(
              key: Key('entry-${en.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text(en.name),
              subtitle: Text([
                switch (en.status) { 'confirmed' => 'Confirmed', 'pending_payment' => 'Awaiting payment', 'waitlisted' => 'Waitlisted', _ => en.status },
                ...en.phones.map(_phone),
              ].join(' · ')),
              trailing: canSeed && en.status == 'confirmed'
                  ? DropdownButton<int?>(
                      key: Key('seed-${en.id}'),
                      value: en.seed,
                      hint: const Text('Seed'),
                      underline: const SizedBox.shrink(),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('No seed')),
                        for (var s = 1; s <= 8 && s <= e.confirmed; s++) DropdownMenuItem<int?>(value: s, child: Text('Seed $s')),
                      ],
                      onChanged: (s) => _run(() => _repo.setSeed(en.id, s)),
                    )
                  : en.seed != null ? Text('Seed ${en.seed}') : null,
            ),
          if (canDraw) ...[
            const SizedBox(height: 8),
            FilledButton.icon(
              key: Key('draw-${e.id}'),
              onPressed: () async {
                if (e.hasDraw && !await _confirm('Redo the draw?', 'The current draw and court assignments are replaced.', 'Redo')) return;
                await _run(() => _repo.generateDraw(e.id), success: 'Draw made for ${e.name}');
              },
              icon: const Icon(Icons.account_tree_outlined),
              label: Text(e.hasDraw ? 'Redo draw' : 'Make the draw'),
            ),
            Text(e.format == 'knockout'
                ? 'Seeds are placed apart; top seeds get byes if the count is not a power of two.'
                : 'Everyone plays everyone once.', style: theme.textTheme.bodySmall),
          ],
          for (final MapEntry(key: label, value: ms) in rounds.entries) ...[
            Padding(padding: const EdgeInsets.only(top: 12, bottom: 4), child: Text(label, style: theme.textTheme.labelLarge)),
            for (final m in ms) _matchRow(v, m),
          ],
        ],
      ),
    );
  }

  String _phone(String p) => p.length == 12 && p.startsWith('91') ? '+91 ${p.substring(2, 7)} ${p.substring(7)}' : '+$p';

  Widget _matchRow(AdminView v, AdminMatch m) {
    final theme = Theme.of(context);
    final status = switch (m.status) {
      'pending' => 'Waiting for earlier results', 'scheduled' => 'Ready', 'live' => 'Live · ${m.gamesA}–${m.gamesB}',
      'completed' => 'Won by ${m.winnerSide == 'a' ? m.sideA : m.sideB} (${m.gamesA}–${m.gamesB})',
      'walkover' => 'Walkover', 'retired' => 'Retired', 'bye' => 'Bye', _ => m.status,
    };
    return ListTile(
      key: Key('match-${m.id}'),
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: CircleAvatar(radius: 18, child: Text(m.court ?? '–', style: const TextStyle(fontSize: 13))),
      title: Text('${m.sideA ?? 'TBD'} v ${m.sideB ?? (m.status == 'bye' ? 'bye' : 'TBD')}'),
      subtitle: Text(status, style: m.status == 'live' ? TextStyle(color: theme.colorScheme.error, fontWeight: FontWeight.w600) : null),
      trailing: m.playable ? const Icon(Icons.more_vert) : null,
      onTap: m.playable ? () => _matchActions(v, m) : null,
    );
  }

  Future<void> _matchActions(AdminView v, AdminMatch m) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text('${m.sideA} v ${m.sideB}', style: const TextStyle(fontWeight: FontWeight.w600)), subtitle: Text(m.roundLabel)),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Align(alignment: Alignment.centerLeft, child: Text('Court', style: Theme.of(c).textTheme.labelLarge)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 1; i <= (v.courts ?? 4); i++)
                ChoiceChip(key: Key('court-$i'), label: Text('$i'), selected: m.court == '$i', onSelected: (_) => Navigator.pop(c, 'court:$i')),
            ]),
          ),
          const SizedBox(height: 8),
          ListTile(key: const Key('score-match'), leading: const Icon(Icons.scoreboard_outlined), title: const Text('Score this match'),
              onTap: () => Navigator.pop(c, 'score')),
        ]),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'score') {
      await ScoringPage.open(context, m.id);
      _load();
    } else {
      final court = choice.substring(6);
      await _run(() => _repo.assignCourt(m.id, court), success: 'Court $court assigned');
    }
  }

  Widget _staff(AdminView v) => _StaffSection(view: v, onAdd: (phone, role) async {
        final messenger = ScaffoldMessenger.of(context);
        try {
          final s = await _repo.addStaff(v.id, phone, role: role);
          messenger..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text('${s.name} added as ${role == 'scorer' ? 'scorer' : 'co-organizer'}')));
          await _load();
          return null;
        } catch (e) {
          return friendlyError(e);
        }
      }, onRemove: (s) => _run(() => _repo.removeStaff(v.id, s.userId), success: '${s.name} removed'));

  Widget _money(AdminView v) {
    final m = v.money;
    Widget row(String label, int paise, {bool strong = false, Key? key}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Expanded(child: Text(label, style: strong ? const TextStyle(fontWeight: FontWeight.w700) : null)),
            Text(paise == 0 ? '₹0' : formatFee(paise), key: key, style: strong ? const TextStyle(fontWeight: FontWeight.w700) : null),
          ]),
        );
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          row('Entry fees received', m.collected, key: const Key('money-collected')),
          row('Platform fee', m.platformFee),
          row('GST on platform fee', m.gst),
          if (m.refunded > 0) row('Refunded to players', m.refunded),
          const Divider(),
          row('Due to you', m.payable, strong: true, key: const Key('money-payable')),
          if (v.refundsPending > 0) Text('${v.refundsPending} refund(s) requested, not yet processed.', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text('Payouts to your verified account are processed by our payment partner.', style: Theme.of(context).textTheme.bodySmall),
        ]),
      ),
    );
  }

  Widget _cancel(AdminView v) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 32, 16, 0),
        child: TextButton.icon(
          key: const Key('cancel-tournament'),
          style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
          onPressed: () async {
            final reason = TextEditingController();
            final ok = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('Cancel this tournament?'),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('All events stop. Every paid entry gets a full refund request. This cannot be undone.'),
                  const SizedBox(height: 12),
                  TextField(controller: reason, decoration: const InputDecoration(labelText: 'Reason shown to players', border: OutlineInputBorder())),
                ]),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep it')),
                  FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Cancel tournament')),
                ],
              ),
            );
            if (ok == true) await _run(() => _repo.cancelTournament(v.id, reason.text.trim()), success: 'Tournament cancelled');
          },
          icon: const Icon(Icons.block),
          label: const Text('Cancel tournament'),
        ),
      );
}

class _StaffSection extends StatefulWidget {
  const _StaffSection({required this.view, required this.onAdd, required this.onRemove});
  final AdminView view;
  final Future<String?> Function(String phone, String role) onAdd;
  final void Function(StaffMember) onRemove;

  @override
  State<_StaffSection> createState() => _StaffSectionState();
}

class _StaffSectionState extends State<_StaffSection> {
  final _phone = TextEditingController();
  String _role = 'scorer';
  String? _error;
  bool _adding = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.view;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (v.staff.isEmpty) const Text('No scorers yet. You can score matches yourself, or add helpers by phone number.'),
          for (final s in v.staff)
            ListTile(
              key: Key('staff-${s.userId}'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_outline),
              title: Text(s.name.isEmpty ? 'Unnamed player' : s.name),
              subtitle: Text(s.role == 'scorer' ? 'Scorer' : 'Co-organizer'),
              trailing: v.isOwner ? IconButton(tooltip: 'Remove', icon: const Icon(Icons.close), onPressed: () => widget.onRemove(s)) : null,
            ),
          if (v.isOwner) ...[
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: TextField(
                  key: const Key('staff-phone'),
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                  decoration: const InputDecoration(prefixText: '+91 ', labelText: 'Mobile number', border: OutlineInputBorder()),
                  onChanged: (_) => setState(() => _error = null),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _role,
                items: const [
                  DropdownMenuItem(value: 'scorer', child: Text('Scorer')),
                  DropdownMenuItem(value: 'co_organizer', child: Text('Co-organizer')),
                ],
                onChanged: (r) => setState(() => _role = r ?? _role),
              ),
            ]),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('staff-add'),
              onPressed: _phone.text.length == 10 && !_adding
                  ? () async {
                      setState(() => _adding = true);
                      final err = await widget.onAdd(_phone.text, _role);
                      if (!mounted) return;
                      setState(() { _adding = false; _error = err; if (err == null) _phone.clear(); });
                    }
                  : null,
              icon: const Icon(Icons.person_add_alt),
              label: Text(_adding ? 'Adding…' : 'Add'),
            ),
          ],
        ]),
      ),
    );
  }
}
