import 'package:isar/isar.dart';

part 'track.g.dart';

/// Isar collection representing an audio track (instrumental/beat) in the library.
/// 
/// This model stores all metadata extracted from audio files including:
/// - DSP analysis results (BPM, musical key)
/// - Smart renamer output (cleaned title, detected artist)
/// - User ratings (hotness score, favorite status)
/// - File identification (hash for deduplication, path for access)
@collection
class Track {
  /// Auto-generated Isar ID
  Id id = Isar.autoIncrement;

  /// MD5/SHA hash of the file content - used for deduplication.
  /// This survives file renaming and ensures unique identification.
  @Index(unique: true)
  late String fileHash;

  /// Absolute path to the audio file on disk
  late String filePath;

  /// Cleaned title after Smart Renamer processing
  /// Example: "[FREE] Drake x Travis Scott Type Beat" → "Night Drive"
  @Index(type: IndexType.value)
  late String titleCleaned;

  /// Original filename as it appeared when ingested
  late String originalFilename;

  /// Artist tag extracted from filename patterns
  /// Example: "Drake Type Beat" → "Drake"
  @Index(type: IndexType.value)
  late String artistTag;

  /// Tempo in beats per minute, detected via DSP analysis
  /// Stored as double for precision, displayed as int
  late double bpm;

  /// Musical key/tonality detected via chromagram analysis
  /// Format: "C#m", "Dm", "A", etc.
  late String musicalKey;

  /// User rating from 0-5 (displayed as 🔥 emojis)
  late int hotnessScore;

  /// Whether the track is marked as a favorite
  late bool isFavorite;

  /// Timestamp when the track was added to the library
  late DateTime dateAdded;

  /// Default constructor
  Track();

  /// Factory constructor for creating a new track during ingestion
  factory Track.create({
    required String fileHash,
    required String filePath,
    required String titleCleaned,
    required String originalFilename,
    required String artistTag,
    required double bpm,
    required String musicalKey,
    int hotnessScore = 0,
    bool isFavorite = false,
    DateTime? dateAdded,
  }) {
    return Track()
      ..fileHash = fileHash
      ..filePath = filePath
      ..titleCleaned = titleCleaned
      ..originalFilename = originalFilename
      ..artistTag = artistTag
      ..bpm = bpm
      ..musicalKey = musicalKey
      ..hotnessScore = hotnessScore
      ..isFavorite = isFavorite
      ..dateAdded = dateAdded ?? DateTime.now();
  }

  @override
  String toString() {
    return 'Track(id: $id, title: $titleCleaned, artist: $artistTag, '
        'bpm: ${bpm.round()}, key: $musicalKey, hotness: $hotnessScore)';
  }
}
