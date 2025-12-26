import 'package:flutter/material.dart';
import 'data/database/database_provider.dart';

/// Beat Browser - Instrumental Library Manager
/// 
/// This is a placeholder main file for the backend implementation phase.
/// The UI (Glassmorphism/Visualizer) will be implemented in a later phase.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize the Isar database
  await DatabaseProvider.instance.initialize();
  
  runApp(const BeatBrowserApp());
}

class BeatBrowserApp extends StatelessWidget {
  const BeatBrowserApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Beat Browser',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const PlaceholderHomePage(),
    );
  }
}

/// Placeholder home page - UI implementation pending.
/// 
/// The backend logic (models, repositories, services) is complete.
/// This screen will be replaced with the Library Hub in the UI phase.
class PlaceholderHomePage extends StatelessWidget {
  const PlaceholderHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.library_music,
              size: 80,
              color: Colors.deepPurple.shade300,
            ),
            const SizedBox(height: 24),
            Text(
              'Beat Browser',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Backend Implementation Complete',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 48),
            Text(
              '• Track Model & Isar Schema\n'
              '• TracksRepository (CRUD + Search)\n'
              '• FileIngestionService\n'
              '• SmartRenamerService\n'
              '• DspAnalysisService (Stub)',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.deepPurple.shade200,
              ),
              textAlign: TextAlign.left,
            ),
          ],
        ),
      ),
    );
  }
}
