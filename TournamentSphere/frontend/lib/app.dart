import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'features/home/cubit/home_cubit.dart';
import 'features/home/presentation/pages/home_page.dart';
import 'features/tournaments/data/tournament_repository.dart';

class TournamentSphereApp extends StatelessWidget {
  const TournamentSphereApp({super.key, required this.repository});

  final TournamentRepository repository;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: repository,
      child: BlocProvider(
        create: (_) => HomeCubit(repository)..load(),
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
