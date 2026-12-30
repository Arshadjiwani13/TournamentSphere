import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/formatters.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../auth/presentation/sign_in_page.dart';
import '../../payments/presentation/checkout.dart';
import '../../registration/domain/registration.dart';
import '../../registration/presentation/register_sheet.dart';
import '../data/tournament_repository.dart';
import '../domain/tournament_details.dart';
import 'tournament_details_cubit.dart';

class TournamentDetailsPage extends StatelessWidget {
  const TournamentDetailsPage({super.key, required this.tournamentId});
  final String tournamentId;

  static Future<void> open(BuildContext context, String id) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => TournamentDetailsPage(tournamentId: id)));

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (c) => TournamentDetailsCubit(c.read<TournamentRepository>(), tournamentId)..load(),
        child: const _DetailsView(),
      );
}

class _DetailsView extends StatelessWidget {
  const _DetailsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tournament')),
      body: BlocBuilder<TournamentDetailsCubit, DetailsState>(
        builder: (context, s) {
          final d = s.details;
          if (d == null) {
            if (s.loading) return const Center(child: CircularProgressIndicator());
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(s.error ?? 'Could not load this tournament.'),
                const SizedBox(height: 12),
                FilledButton(onPressed: () => context.read<TournamentDetailsCubit>().load(), child: const Text('Retry')),
              ]),
            );
          }
          return RefreshIndicator(
            onRefresh: () => context.read<TournamentDetailsCubit>().load(),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                _Header(d),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                  child: Text('Events', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                ),
                for (final ev in d.events) _EventCard(details: d, event: ev),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.d);
  final TournamentDetails d;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final v = d.venue;
    return Container(
      color: theme.colorScheme.primaryContainer,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(d.name, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        _Row(Icons.calendar_today, formatDateRange(d.startDate, d.endDate)),
        if (v != null) _Row(Icons.place_outlined, [v.name, v.address, v.city].whereType<String>().join(', ')),
        if (v?.courts != null) _Row(Icons.grid_view, '${v!.courts} courts'),
        if (d.organizerName != null && d.organizerName!.isNotEmpty) _Row(Icons.person_outline, 'Organised by ${d.organizerName}'),
        if (d.registrationDeadline != null && d.registrationOpen)
          _Row(Icons.event_available, 'Register by ${DateFormat('d MMM, h:mm a').format(d.registrationDeadline!)}'),
        if (!d.registrationOpen) _Row(Icons.lock_outline, 'Registration is closed'),
        if (d.description != null && d.description!.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(d.description!, style: theme.textTheme.bodyMedium),
        ],
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ]),
      );
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.details, required this.event});
  final TournamentDetails details;
  final EventInfo event;

  Future<void> _register(BuildContext context) async {
    final cubit = context.read<TournamentDetailsCubit>();
    if (!context.read<AuthCubit>().state.isSignedIn) {
      final ok = await SignInPage.open(context);
      if (!ok || !context.mounted) return;
    }
    final entry = await showModalBottomSheet<EntryResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => RegisterSheet(event: event, tournamentName: details.name),
    );
    if (entry == null || !context.mounted) return;
    if (entry.status == 'pending_payment') {
      await payForEntry(context, entry.id);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(entry.status == 'waitlisted'
            ? "You're on the waitlist. You'll be offered a spot if one opens."
            : "You're registered!"),
      ));
    }
    await cubit.load();
  }

  Future<void> _pay(BuildContext context, MyEntryRef mine) async {
    final cubit = context.read<TournamentDetailsCubit>();
    await payForEntry(context, mine.id);
    await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ev = event;
    final mine = details.entryFor(ev.id);
    final taken = ev.confirmed + ev.held;
    final spots = ev.isFull
        ? 'Full${ev.waitlisted > 0 ? ' · ${ev.waitlisted} on waitlist' : ''}'
        : '${ev.spotsLeft} of ${ev.maxEntries} spots left';

    Widget action;
    if (mine != null) {
      action = _MyStatus(entry: mine, feePaise: ev.feePaise, onPay: () => _pay(context, mine));
    } else if (details.registrationOpen && ev.isOpen) {
      action = FilledButton(
        key: Key('register-${ev.id}'),
        onPressed: () => _register(context),
        child: Text(ev.isFull ? 'Join waitlist' : 'Register'),
      );
    } else {
      action = Text('Registration closed', style: theme.textTheme.bodySmall);
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(ev.name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
            Text(formatFee(ev.feePaise), style: theme.textTheme.titleMedium),
          ]),
          const SizedBox(height: 4),
          Text([ev.categoryLabel, ev.formatLabel, if (ev.ageLabel != null) ev.ageLabel!].join(' · '), style: theme.textTheme.bodySmall),
          if (ev.scoringLabel != null) Text(ev.scoringLabel!, style: theme.textTheme.bodySmall),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: ev.maxEntries == 0 ? 0 : (taken / ev.maxEntries).clamp(0, 1), minHeight: 6),
          ),
          const SizedBox(height: 4),
          Text(spots, style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          Align(alignment: Alignment.centerRight, child: action),
        ]),
      ),
    );
  }
}

class _MyStatus extends StatelessWidget {
  const _MyStatus({required this.entry, required this.feePaise, required this.onPay});
  final MyEntryRef entry;
  final int feePaise;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final partner = entry.partnerName == null ? '' : ' with ${entry.partnerName}';
    switch (entry.status) {
      case 'confirmed':
        return Chip(avatar: const Icon(Icons.check_circle, color: Colors.green), label: Text("You're in$partner"));
      case 'waitlisted':
        return Chip(avatar: const Icon(Icons.hourglass_top), label: Text('On the waitlist$partner'));
      case 'pending_payment':
        final until = entry.paymentDueAt == null ? '' : ' · held until ${DateFormat('h:mm a').format(entry.paymentDueAt!)}';
        if (!entry.canPay) return Chip(label: Text('Your partner is paying$until'));
        return Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 4, children: [
          Text('Payment pending$until', style: Theme.of(context).textTheme.bodySmall),
          FilledButton(key: Key('pay-${entry.id}'), onPressed: onPay, child: Text('Pay ${formatFee(feePaise)}')),
        ]);
      default:
        return const SizedBox.shrink();
    }
  }
}
