import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import '../models/track.dart';

/// Singleton provider for Isar database instance.
/// 
/// Handles database initialization with proper path resolution
/// and provides a centralized access point for all repositories.
class DatabaseProvider {
  static DatabaseProvider? _instance;
  static Isar? _isar;

  DatabaseProvider._internal();

  /// Returns the singleton instance of DatabaseProvider
  static DatabaseProvider get instance {
    _instance ??= DatabaseProvider._internal();
    return _instance!;
  }

  /// Returns the Isar database instance.
  /// 
  /// Throws [StateError] if the database hasn't been initialized.
  /// Call [initialize] before accessing this getter.
  Isar get database {
    if (_isar == null) {
      throw StateError(
        'Database not initialized. Call DatabaseProvider.initialize() first.',
      );
    }
    return _isar!;
  }

  /// Checks if the database has been initialized
  bool get isInitialized => _isar != null;

  /// Initializes the Isar database with the Track schema.
  /// 
  /// This should be called once during app startup, typically in main().
  /// Uses the application documents directory for storage.
  /// 
  /// [directory] - Optional custom directory path. If null, uses app documents.
  /// 
  /// Returns the initialized Isar instance.
  Future<Isar> initialize({String? directory}) async {
    if (_isar != null) {
      return _isar!;
    }

    final dir = directory ?? (await getApplicationDocumentsDirectory()).path;

    _isar = await Isar.open(
      [TrackSchema],
      directory: dir,
      name: 'beat_browser',
      inspector: true, // Enable Isar Inspector in debug mode
    );

    return _isar!;
  }

  /// Closes the database connection.
  /// 
  /// Call this during app shutdown or when database access is no longer needed.
  Future<void> close() async {
    await _isar?.close();
    _isar = null;
  }

  /// Clears all data from the database.
  /// 
  /// Use with caution - this permanently deletes all tracks.
  Future<void> clearAll() async {
    if (_isar == null) return;
    
    await _isar!.writeTxn(() async {
      await _isar!.clear();
    });
  }
}
