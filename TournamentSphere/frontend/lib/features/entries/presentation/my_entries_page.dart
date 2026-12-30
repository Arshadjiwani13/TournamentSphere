import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/formatters.dart';
import '../../payments/presentation/checkout.dart';
import '../../registration/data/registration_repository.dart';
import '../../registration/domain/registration.dart';
import '../../tournaments/presentation/tournament_details_page.dart';
import '../cubit/my_entries_cubit.dart';

class MyEntriesPage extends StatelessWidget {
  const MyEntriesPage({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MyEntriesPage()));

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (c) => MyEntriesCubit(c.read<RegistrationRepository>())..load(),
        child: Scaffold(
          appBar: AppBar(title: const Text('My entries')),
          body: BlocBuilder<MyEntriesCubit, MyEntriesState>(
            builder: (context, s) {
              if (s.loading && s.entries.isEmpty) return const Center(child: CircularProgressIndicator());
              if (s.error != null && s.entries.isEmpty) return Center(child: Text(s.error!));
              if (s.entries.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text("You haven't entered any tournaments yet. Find one near you on the home screen.", textAlign: TextAlign.center),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: () => context.read<MyEntriesCubit>().load(),
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [for (final e in s.entries) _EntryCard(e)],
                ),
              );
            },
          ),
        ),
      );
}

class _EntryCard extends StatelessWidget {
  const _EntryCard(this.e);
  final MyEntry e;

  (String, Color) _status(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return switch (e.status) {
      'confirmed' => (e.paymentStatus == 'captured' ? 'Confirmed · paid' : 'Confirmed', Colors.green.shade700),
      'pending_payment' => ('Payment pending', cs.tertiary),
      'waitlisted' => ('Waitlisted', cs.secondary),
      'withdrawn' => (e.paymentStatus == 'captured' ? 'Withdrawn · refund requested' : 'Withdrawn', cs.outline),
      'expired' => ('Hold expired', cs.outline),
      'rejected' => ('Removed by organizer', cs.error),
      _ => (e.status, cs.outline),
    };
  }

  Future<void> _withdraw(BuildContext context) async {
    final cubit = context.read<MyEntriesCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final paid = e.paymentStatus == 'captured';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Withdraw from this event?'),
        content: Text(paid
            ? 'Your spot goes to the next player on the waitlist, and a full refund of ${formatFee(e.feePaise)} is requested.'
            : 'Your spot goes to the next player on the waitlist.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep my spot')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Withdraw')),
        ],
      ),
    );
    if (ok != true) return;
    final err = await cubit.withdraw(e.entryId);
    messenger.showSnackBar(SnackBar(content: Text(err ?? 'You have withdrawn.')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, color) = _status(context);
    final place = [e.venueName, e.city].whereType<String>().join(', ');
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        onTap: () => TournamentDetailsPage.open(context, e.tournamentId),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.tournamentName, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            Text('${e.eventName}${e.partnerName != null ? ' · with ${e.partnerName}' : ''}'),
            Text([formatDateRange(e.startDate, e.endDate), if (place.isNotEmpty) place].join(' · '), style: theme.textTheme.bodySmall),
            const SizedBox(height: 10),
            Row(children: [
              Icon(Icons.circle, size: 10, color: color),
              const SizedBox(width: 6),
              Expanded(child: Text(label, key: Key('entry-status-${e.entryId}'), style: TextStyle(color: color, fontWeight: FontWeight.w600))),
            ]),
            if (e.awaitingPayment && e.paymentDueAt != null)
              Text('Spot held until ${DateFormat('h:mm a').format(e.paymentDueAt!)}', style: theme.textTheme.bodySmall),
            if (e.awaitingPayment && !e.canPay) Text('Your partner is completing the payment.', style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 4, alignment: WrapAlignment.end, children: [
              if (e.canWithdraw) TextButton(onPressed: () => _withdraw(context), child: const Text('Withdraw')),
              if (e.awaitingPayment && e.canPay)
                FilledButton(
                  key: Key('mypay-${e.entryId}'),
                  onPressed: () async {
                    final cubit = context.read<MyEntriesCubit>();
                    await payForEntry(context, e.entryId);
                    await cubit.load();
                  },
                  child: Text('Pay ${formatFee(e.feePaise)}'),
                ),
            ]),
          ]),
        ),
      ),
    );
  }
}
