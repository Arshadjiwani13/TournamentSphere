import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../entries/presentation/my_entries_page.dart';
import '../../organizer/presentation/host_page.dart';
import '../../scoring/presentation/scorer_matches_page.dart';
import '../cubit/auth_cubit.dart';
import 'profile_form.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AccountPage()));

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (a, b) => b.status == AuthStatus.signedOut,
      listener: (context, _) => Navigator.of(context).pop(),
      builder: (context, auth) {
        final p = auth.profile;
        return Scaffold(
          appBar: AppBar(title: const Text('Account')),
          body: p == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(padding: const EdgeInsets.all(24), children: [
                  Text(p.fullName.isEmpty ? 'Player' : p.fullName, style: Theme.of(context).textTheme.headlineSmall),
                  Text(p.displayPhone),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => MyEntriesPage.open(context),
                    icon: const Icon(Icons.confirmation_number_outlined),
                    label: const Text('My entries'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => ScorerMatchesPage.open(context),
                    icon: const Icon(Icons.scoreboard_outlined),
                    label: const Text('Matches to score'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('account-host'),
                    onPressed: () => HostPage.open(context),
                    icon: const Icon(Icons.emoji_events_outlined),
                    label: const Text('Host tournaments'),
                  ),
                  const Divider(height: 40),
                  Text('Your details', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 16),
                  ProfileForm(key: ValueKey(p), initial: p, submitLabel: 'Save changes'),
                  const SizedBox(height: 32),
                  TextButton.icon(
                    key: const Key('sign-out'),
                    onPressed: () => context.read<AuthCubit>().signOut(),
                    icon: const Icon(Icons.logout),
                    label: const Text('Sign out'),
                  ),
                ]),
        );
      },
    );
  }
}
