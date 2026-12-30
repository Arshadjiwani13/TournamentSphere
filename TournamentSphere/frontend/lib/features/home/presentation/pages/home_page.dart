import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config.dart';
import '../../../auth/cubit/auth_cubit.dart';
import '../../../auth/presentation/account_page.dart';
import '../../../auth/presentation/sign_in_page.dart';
import '../../../entries/presentation/my_entries_page.dart';
import '../../../scoring/data/scoring_repository.dart';
import '../../../scoring/presentation/scorer_matches_page.dart';
import '../../cubit/home_cubit.dart';
import '../widgets/live_match_tile.dart';
import '../widgets/quick_actions.dart';
import '../widgets/section_header.dart';
import '../widgets/tournament_tile.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('TournamentSphere'),
        actions: [
          BlocBuilder<AuthCubit, AuthState>(
            builder: (context, auth) => auth.status == AuthStatus.signedIn
                ? Row(mainAxisSize: MainAxisSize.min, children: [
                    _ScoringShortcut(key: ValueKey(auth.profile?.id)),
                    IconButton(
                      key: const Key('home-my-entries'),
                      tooltip: 'My entries',
                      icon: const Icon(Icons.confirmation_number_outlined),
                      onPressed: () => MyEntriesPage.open(context),
                    ),
                    IconButton(
                      key: const Key('home-account'),
                      tooltip: 'Account',
                      icon: const Icon(Icons.account_circle_outlined),
                      onPressed: () => AccountPage.open(context),
                    ),
                  ])
                : TextButton(
                    key: const Key('home-sign-in'),
                    onPressed: () => SignInPage.open(context),
                    child: const Text('Sign in'),
                  ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          switch (state.status) {
            case HomeStatus.initial:
            case HomeStatus.loading:
              return const Center(child: CircularProgressIndicator());
            case HomeStatus.failure:
              return _ErrorView(
                message: state.errorMessage ?? 'Something went wrong.',
                onRetry: () => context.read<HomeCubit>().load(),
              );
            case HomeStatus.loaded:
              return RefreshIndicator(
                onRefresh: () => context.read<HomeCubit>().load(),
                child: ListView(
                  padding: const EdgeInsets.only(top: 12, bottom: 24),
                  children: [
                    const QuickActions(),
                    if (state.live.isNotEmpty) ...[
                      const SectionHeader('Live now'),
                      SizedBox(
                        height: 156,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: state.live.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 4),
                          itemBuilder: (_, i) => LiveMatchTile(state.live[i]),
                        ),
                      ),
                    ],
                    const SectionHeader('Near you', subtitle: AppConfig.defaultCityLabel),
                    if (state.nearby.isEmpty)
                      const _EmptyHint('No tournaments within 25 km yet.')
                    else
                      ...state.nearby.map(TournamentTile.new),
                    const SectionHeader('Upcoming'),
                    if (state.upcoming.isEmpty)
                      const _EmptyHint('No upcoming tournaments.')
                    else
                      ...state.upcoming.map(TournamentTile.new),
                  ],
                ),
              );
          }
        },
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
      );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        ),
      );
}

/// Shown only to people assigned to score at least one match.
class _ScoringShortcut extends StatefulWidget {
  const _ScoringShortcut({super.key});

  @override
  State<_ScoringShortcut> createState() => _ScoringShortcutState();
}

class _ScoringShortcutState extends State<_ScoringShortcut> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    context.read<ScoringRepository>().scorerMatches().then((m) {
      if (mounted) setState(() => _show = m.isNotEmpty);
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) => _show
      ? IconButton(
          key: const Key('home-scoring'),
          tooltip: 'Matches to score',
          icon: const Icon(Icons.scoreboard_outlined),
          onPressed: () => ScorerMatchesPage.open(context),
        )
      : const SizedBox.shrink();
}
