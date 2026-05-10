import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'dart:developer' as developer;

// Import home page
import 'features/home/presentation/pages/home_page.dart';

void main() {
  // Extremely verbose error handling
  FlutterError.onError = (FlutterErrorDetails details) {
    print(' CRITICAL FLUTTER ERROR: ${details.exception}');
    print(' STACK TRACE: ${details.stack}');
    developer.log(
      'Critical Flutter Error',
      name: 'TournamentSphereApp',
      error: details.exception,
      stackTrace: details.stack,
    );
  };

  // Capture and log all print statements
  debugPrint = (String? message, {int? wrapWidth}) {
    if (message != null) {
      print(' DEBUG: $message');
    }
  };

  runApp(const TournamentSphereApp());
}

class TournamentSphereApp extends StatelessWidget {
  const TournamentSphereApp({super.key});

  @override
  Widget build(BuildContext context) {
    print(' TournamentSphereApp Build Started');
    return MaterialApp(
      title: 'TournamentSphere',
      theme: ThemeData(
        primarySwatch: Colors.red,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'Roboto',
      ),
      home: const HomePage(),
      builder: (context, child) {
        return ErrorWidget.builder = (FlutterErrorDetails details) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    ' CRITICAL RENDERING ERROR ',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 20),
                  Text(
                    details.exception.toString(),
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        };
        return child!;
      },
    );
  }
}
