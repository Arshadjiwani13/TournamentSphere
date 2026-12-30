import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors.dart';
import '../../../core/formatters.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../auth/presentation/sign_in_page.dart';
import '../data/organizer_repository.dart';
import '../domain/organizer_models.dart';
import 'create_tournament_page.dart';
import 'manage_tournament_page.dart';
import 'payout_page.dart';

/// Organizer home: become an organizer, payout status, my tournaments.
class HostPage extends StatefulWidget {
  const HostPage({super.key});

  /// Signs in first if needed.
  static Future<void> open(BuildContext context) async {
    if (!context.read<AuthCubit>().state.isSignedIn) {
      final ok = await SignInPage.open(context);
      if (!ok || !context.mounted) return;
    }
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HostPage()));
  }

  @override
  State<HostPage> createState() => _HostPageState();
}

class _HostPageState extends State<HostPage> {
  List<OrganizedTournament>? _list;
  PayoutAccount? _payout;
  bool _busy = false;
  String? _error;

  bool get _isOrganizer => context.read<AuthCubit>().state.profile?.roles.contains('organizer') ?? false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!_isOrganizer) return setState(() => _list = const []);
    try {
      final repo = context.read<OrganizerRepository>();
      final results = await Future.wait([repo.myTournaments(), repo.payoutAccount()]);
      if (!mounted) return;
      setState(() { _list = results[0] as List<OrganizedTournament>; _payout = results[1] as PayoutAccount?; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
  }

  Future<void> _become() async {
    setState(() => _busy = true);
    try {
      final auth = context.read<AuthCubit>();
      await context.read<OrganizerRepository>().becomeOrganizer();
      await auth.refresh();
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create() async {
    final id = await CreateTournamentPage.open(context);
    if (id == null || !mounted) return;
    await ManageTournamentPage.open(context, id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocBuilder<AuthCubit, AuthState>(builder: (context, auth) {
      final organizer = auth.profile?.roles.contains('organizer') ?? false;
      return Scaffold(
        appBar: AppBar(title: const Text('Host tournaments')),
        floatingActionButton: organizer
            ? FloatingActionButton.extended(
                key: const Key('create-tournament'),
                onPressed: _create,
                icon: const Icon(Icons.add),
                label: const Text('Create tournament'),
              )
            : null,
        body: !organizer
            ? ListView(padding: const EdgeInsets.all(24), children: [
                Text('Run your tournament here', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                for (final line in const [
                  (Icons.how_to_reg, 'Players find you nearby and register in the app'),
                  (Icons.currency_rupee, 'Entry fees by UPI, paid out to your account'),
                  (Icons.account_tree_outlined, 'Seeded draws and court assignments in a tap'),
                  (Icons.scoreboard_outlined, 'Live scores from court-side scorers'),
                ])
                  ListTile(contentPadding: EdgeInsets.zero, leading: Icon(line.$1), title: Text(line.$2)),
                const SizedBox(height: 16),
                if (_error != null) Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                FilledButton(
                  key: const Key('become-organizer'),
                  onPressed: _busy ? null : _become,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  child: Text(_busy ? 'Setting up…' : 'Become an organizer'),
                ),
              ])
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 96), children: [
                  Card(
                    child: ListTile(
                      key: const Key('payout-card'),
                      leading: Icon(_payout?.kycStatus == 'verified' ? Icons.verified : Icons.account_balance_outlined),
                      title: Text(switch (_payout?.kycStatus) {
                        'verified' => 'Payouts verified',
                        'pending' => 'Payout details under review',
                        'rejected' => 'Payout details need changes',
                        _ => 'Set up payouts to accept entry fees',
                      }),
                      subtitle: const Text('Needed only for paid events'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        await PayoutPage.open(context);
                        _load();
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Your tournaments', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  if (_error != null) Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                  if (_list == null)
                    const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
                  else if (_list!.isEmpty)
                    const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Text('No tournaments yet. Tap Create tournament to start.'))
                  else
                    for (final t in _list!)
                      Card(
                        child: ListTile(
                          key: Key('my-tournament-${t.id}'),
                          title: Text(t.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text([
                            formatDateRange(t.startDate, t.endDate),
                            if (t.venueName != null) t.venueName!,
                            '${t.confirmed} confirmed${t.pending > 0 ? ' · ${t.pending} awaiting payment' : ''}',
                          ].join(' · ')),
                          trailing: _StatusChip(t.status),
                          onTap: () async {
                            await ManageTournamentPage.open(context, t.id);
                            _load();
                          },
                        ),
                      ),
                ]),
              ),
      );
    });
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.status);
  final String status;

  @override
  Widget build(BuildContext context) {
    final label = switch (status) {
      'draft' => 'Draft', 'registration_open' => 'Open', 'registration_closed' => 'Entries closed',
      'in_progress' => 'Live', 'completed' => 'Finished', 'cancelled' => 'Cancelled', _ => status,
    };
    return Chip(label: Text(label), visualDensity: VisualDensity.compact);
  }
}
