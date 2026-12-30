import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'features/auth/cubit/auth_cubit.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/home/cubit/home_cubit.dart';
import 'features/home/presentation/pages/home_page.dart';
import 'features/organizer/data/organizer_repository.dart';
import 'features/payments/data/payment_service.dart';
import 'features/registration/data/registration_repository.dart';
import 'features/scoring/data/scoring_repository.dart';
import 'features/tournaments/data/tournament_repository.dart';

class TournamentSphereApp extends StatelessWidget {
  const TournamentSphereApp({
    super.key,
    required this.repository,
    required this.auth,
    required this.registrations,
    required this.payments,
    required this.scoring,
    required this.organizer,
  });

  final TournamentRepository repository;
  final AuthRepository auth;
  final RegistrationRepository registrations;
  final PaymentService payments;
  final ScoringRepository scoring;
  final OrganizerRepository organizer;

  @override
  Widget build(BuildContext context) {
    // Providers sit above MaterialApp so pushed pages and sheets can read them.
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: repository),
        RepositoryProvider.value(value: auth),
        RepositoryProvider.value(value: registrations),
        RepositoryProvider.value(value: payments),
        RepositoryProvider.value(value: scoring),
        RepositoryProvider.value(value: organizer),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthCubit(auth)),
          BlocProvider(create: (_) => HomeCubit(repository)..load()),
        ],
        child: MaterialApp(
          title: 'TournamentSphere',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B6E4F)),
            useMaterial3: true,
          ),
          home: const HomePage(),
        ),
      ),
    );
  }
}
