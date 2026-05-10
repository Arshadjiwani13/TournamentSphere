import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'dart:developer' as developer;

// Import widgets
import '../widgets/quick_action_buttons.dart';
import '../widgets/nearby_tournaments_section.dart';
import '../widgets/featured_tournaments_section.dart';
import '../widgets/live_scores_section.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    // Extremely verbose logging
    print('🚨 HOMEPAGE BUILD STARTED 🚨');
    print('🔍 Attempting to render HomePage');
    developer.log('HomePage Build Started', name: 'HomePage');

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('TournamentSphere Debug'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Debugging Section Headers with EXTREME Visibility
              _buildExplicitDebugHeader('QUICK SPORTS ACTIONS'),
              const QuickActionButtons(),

              _buildExplicitDebugHeader('LIVE TOURNAMENT SCORES'),
              const SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: LiveScoresSection(),
              ),

              _buildExplicitDebugHeader('TOURNAMENTS NEAR YOU'),
              const NearbyTournamentsSection(),

              _buildExplicitDebugHeader('TOP RECOMMENDED TOURNAMENTS'),
              const FeaturedTournamentsSection(),

              // Additional Debugging Information
              Center(
                child: Text(
                  '🚨 DEBUG: HomePage Rendering Complete 🚨',
                  style: TextStyle(
                    color: Colors.red, 
                    fontSize: 24, 
                    fontWeight: FontWeight.bold
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Extremely Visible Debug Section Header
  Widget _buildExplicitDebugHeader(String title) {
    print('🔴 Creating Section Header: $title');
    developer.log('Creating Section Header', 
      name: 'HomePage', 
      error: 'Section Header: $title'
    );

    return Container(
      color: Colors.red,  // Extremely bright red
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.all(8),
      child: Text(
        '🚨 $title 🚨',  // Added emojis for extra visibility
        style: const TextStyle(
          color: Colors.white,  // Stark white text
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
