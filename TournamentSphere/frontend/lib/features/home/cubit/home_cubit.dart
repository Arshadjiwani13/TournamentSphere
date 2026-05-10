import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

// Import models
import '../presentation/widgets/nearby_tournaments_section.dart';
import '../presentation/widgets/featured_tournaments_section.dart';

part 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit() : super(HomeInitial());

  Future<void> loadHomeData() async {
    try {
      emit(HomeLoading());

      // TODO: Replace with actual data fetching from repositories
      final nearbyTournaments = [
        Tournament(
          id: '1',
          name: 'City Cricket Challenge',
          sport: 'Cricket',
          location: 'Mumbai, Maharashtra',
          date: DateTime.now().add(const Duration(days: 30)),
        ),
        Tournament(
          id: '2',
          name: 'State Badminton Open',
          sport: 'Badminton',
          location: 'Bangalore, Karnataka',
          date: DateTime.now().add(const Duration(days: 45)),
        ),
      ];

      final featuredTournaments = [
        Tournament(
          id: '1',
          name: 'National Cricket League',
          sport: 'Cricket',
          organizer: 'Sports Association',
          startDate: DateTime.now().add(const Duration(days: 60)),
          participantsCount: 24,
        ),
        Tournament(
          id: '2',
          name: 'Inter-State Badminton Tournament',
          sport: 'Badminton',
          organizer: 'State Sports Council',
          startDate: DateTime.now().add(const Duration(days: 75)),
          participantsCount: 16,
        ),
      ];

      // Simulate network delay
      await Future.delayed(const Duration(seconds: 1));

      emit(HomeLoaded(
        nearbyTournaments: nearbyTournaments,
        featuredTournaments: featuredTournaments,
      ));
    } catch (error) {
      emit(HomeError(error.toString()));
    }
  }
}
