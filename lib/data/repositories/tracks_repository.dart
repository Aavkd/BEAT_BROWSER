import 'package:isar/isar.dart';
import '../database/database_provider.dart';
import '../models/track.dart';

/// Repository for Track CRUD operations.
/// 
/// Follows the Repository Pattern to abstract database operations
/// from the service layer. All methods handle Isar transactions internally.
class TracksRepository {
  final DatabaseProvider _databaseProvider;

  TracksRepository({DatabaseProvider? databaseProvider})
      : _databaseProvider = databaseProvider ?? DatabaseProvider.instance;

  Isar get _db => _databaseProvider.database;

  /// Retrieves all tracks from the database.
  /// 
  /// Returns tracks sorted by [dateAdded] in descending order (newest first).
  Future<List<Track>> getAllTracks() async {
    return await _db.tracks.where().sortByDateAddedDesc().findAll();
  }

  /// Retrieves a track by its file hash.
  /// 
  /// Returns `null` if no track with the given hash exists.
  /// This is the primary method for deduplication checks.
  Future<Track?> getTrackByHash(String hash) async {
    return await _db.tracks.where().fileHashEqualTo(hash).findFirst();
  }

  /// Retrieves a track by its Isar ID.
  Future<Track?> getTrackById(int id) async {
    return await _db.tracks.get(id);
  }

  /// Adds a new track to the database.
  /// 
  /// Returns the auto-generated Isar ID of the new track.
  /// Throws if a track with the same [fileHash] already exists
  /// (due to unique index constraint).
  Future<int> addTrack(Track track) async {
    return await _db.writeTxn(() async {
      return await _db.tracks.put(track);
    });
  }

  /// Updates an existing track in the database.
  /// 
  /// The track must have a valid [id] (not auto-increment placeholder).
  Future<void> updateTrack(Track track) async {
    await _db.writeTxn(() async {
      await _db.tracks.put(track);
    });
  }

  /// Deletes a track by its Isar ID.
  /// 
  /// Returns `true` if the track was deleted, `false` if it didn't exist.
  Future<bool> deleteTrack(int id) async {
    return await _db.writeTxn(() async {
      return await _db.tracks.delete(id);
    });
  }

  /// Searches tracks by title or artist tag.
  /// 
  /// Performs a case-insensitive contains search on both
  /// [titleCleaned] and [artistTag] fields.
  /// 
  /// Returns matching tracks sorted by relevance (title matches first).
  Future<List<Track>> searchTracks(String query) async {
    if (query.trim().isEmpty) {
      return [];
    }

    final lowerQuery = query.toLowerCase();

    // Search in titleCleaned and artistTag
    final titleMatches = await _db.tracks
        .filter()
        .titleCleanedContains(lowerQuery, caseSensitive: false)
        .findAll();

    final artistMatches = await _db.tracks
        .filter()
        .artistTagContains(lowerQuery, caseSensitive: false)
        .findAll();

    // Combine results, prioritizing title matches and removing duplicates
    final Map<int, Track> resultMap = {};
    
    for (final track in titleMatches) {
      resultMap[track.id] = track;
    }
    for (final track in artistMatches) {
      resultMap.putIfAbsent(track.id, () => track);
    }

    return resultMap.values.toList();
  }

  /// Retrieves all favorite tracks.
  Future<List<Track>> getFavorites() async {
    return await _db.tracks.filter().isFavoriteEqualTo(true).findAll();
  }

  /// Filters tracks by BPM range.
  /// 
  /// Useful for finding tracks within a tempo range for mixing.
  Future<List<Track>> getTracksByBpmRange(double minBpm, double maxBpm) async {
    return await _db.tracks
        .filter()
        .bpmBetween(minBpm, maxBpm)
        .findAll();
  }

  /// Filters tracks by musical key.
  Future<List<Track>> getTracksByKey(String key) async {
    return await _db.tracks
        .filter()
        .musicalKeyEqualTo(key, caseSensitive: false)
        .findAll();
  }

  /// Filters tracks by minimum hotness score.
  Future<List<Track>> getTracksByMinHotness(int minScore) async {
    return await _db.tracks
        .filter()
        .hotnessScoreGreaterThan(minScore - 1)
        .findAll();
  }

  /// Checks if a track with the given hash already exists.
  Future<bool> trackExists(String hash) async {
    final track = await getTrackByHash(hash);
    return track != null;
  }

  /// Gets the total count of tracks in the library.
  Future<int> getTrackCount() async {
    return await _db.tracks.count();
  }
}
