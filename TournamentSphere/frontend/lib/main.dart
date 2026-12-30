import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/organizer/data/organizer_repository.dart';
import 'features/payments/data/payment_service.dart';
import 'features/registration/data/registration_repository.dart';
import 'features/scoring/data/scoring_repository.dart';
import 'features/tournaments/data/tournament_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: AppConfig.supabaseUrl, publishableKey: AppConfig.supabaseAnonKey);
  final client = Supabase.instance.client;
  final registrations = SupabaseRegistrationRepository(client);
  runApp(TournamentSphereApp(
    repository: SupabaseTournamentRepository(client),
    auth: SupabaseAuthRepository(client),
    registrations: registrations,
    payments: SupabasePaymentService(client, registrations),
    scoring: SupabaseScoringRepository(client),
    organizer: SupabaseOrganizerRepository(client),
  ));
}
