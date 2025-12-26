import 'dart:io';

import 'package:crypto/crypto.dart';

import '../data/models/track.dart';
import '../data/repositories/tracks_repository.dart';
import 'smart_renamer_service.dart';
import 'dsp_analysis_service.dart';

/// Result of file ingestion operation.
enum IngestionStatus {
  /// New file successfully added to the library
  success,
  
  /// File already exists in the library (duplicate hash)
  duplicate,
  
  /// File was skipped (unsupported format, etc.)
  skipped,
  
  /// An error occurred during ingestion
  error,
}

/// Detailed result of a file ingestion attempt.
class IngestionResult {
  final IngestionStatus status;
  final Track? track;
  final String? errorMessage;

  const IngestionResult({
    required this.status,
    this.track,
    this.errorMessage,
  });

  bool get isSuccess => status == IngestionStatus.success;
  bool get isDuplicate => status == IngestionStatus.duplicate;

  @override
  String toString() {
    switch (status) {
      case IngestionStatus.success:
        return 'Ingested: ${track?.titleCleaned}';
      case IngestionStatus.duplicate:
        return 'Duplicate: ${track?.titleCleaned}';
      case IngestionStatus.skipped:
        return 'Skipped: $errorMessage';
      case IngestionStatus.error:
        return 'Error: $errorMessage';
    }
  }
}

/// Service for ingesting audio files into the library.
/// 
/// Handles the complete ingestion pipeline:
/// 1. File validation and reading
/// 2. MD5 hash calculation for deduplication
/// 3. Smart filename cleaning
/// 4. DSP analysis (BPM/Key detection)
/// 5. Database persistence
/// 
/// This service orchestrates the [SmartRenamerService], [DspAnalysisService],
/// and [TracksRepository] to process audio files.
class FileIngestionService {
  final TracksRepository _repository;
  final SmartRenamerService _renamer;
  final DspAnalysisService _dspAnalyzer;

  // Supported audio file extensions
  static const Set<String> _supportedExtensions = {
    'mp3', 'wav', 'flac', 'm4a', 'aac', 'ogg', 'wma',
  };

  FileIngestionService({
    TracksRepository? repository,
    SmartRenamerService? renamer,
    DspAnalysisService? dspAnalyzer,
  })  : _repository = repository ?? TracksRepository(),
        _renamer = renamer ?? SmartRenamerService(),
        _dspAnalyzer = dspAnalyzer ?? DspAnalysisService();

  /// Ingests a single audio file into the library.
  /// 
  /// [filePath] - Absolute path to the audio file.
  /// [skipDuplicates] - If true, returns duplicate status instead of updating.
  /// 
  /// Returns [IngestionResult] with the status and created/found track.
  Future<IngestionResult> ingestFile(
    String filePath, {
    bool skipDuplicates = true,
  }) async {
    try {
      final file = File(filePath);

      // Step 1: Validate file exists
      if (!await file.exists()) {
        return IngestionResult(
          status: IngestionStatus.error,
          errorMessage: 'File not found: $filePath',
        );
      }

      // Step 2: Check if supported format
      if (!_isSupportedFormat(filePath)) {
        return IngestionResult(
          status: IngestionStatus.skipped,
          errorMessage: 'Unsupported format: ${_getExtension(filePath)}',
        );
      }

      // Step 3: Calculate MD5 hash
      final fileHash = await _calculateFileHash(file);

      // Step 4: Check for duplicates
      final existingTrack = await _repository.getTrackByHash(fileHash);
      if (existingTrack != null) {
        if (skipDuplicates) {
          return IngestionResult(
            status: IngestionStatus.duplicate,
            track: existingTrack,
          );
        }
        // Update existing track's path if it changed
        if (existingTrack.filePath != filePath) {
          existingTrack.filePath = filePath;
          await _repository.updateTrack(existingTrack);
        }
        return IngestionResult(
          status: IngestionStatus.duplicate,
          track: existingTrack,
        );
      }

      // Step 5: Apply Smart Renamer
      final originalFilename = _extractFilename(filePath);
      final renameResult = _renamer.process(originalFilename);

      // Step 6: Run DSP Analysis
      final dspResult = await _dspAnalyzer.analyzeAudio(file);

      // Step 7: Create and persist Track
      final track = Track.create(
        fileHash: fileHash,
        filePath: filePath,
        titleCleaned: renameResult.cleanedTitle,
        originalFilename: originalFilename,
        artistTag: renameResult.artistTag,
        bpm: dspResult.bpm,
        musicalKey: dspResult.key,
      );

      final trackId = await _repository.addTrack(track);
      track.id = trackId;

      return IngestionResult(
        status: IngestionStatus.success,
        track: track,
      );
    } catch (e) {
      return IngestionResult(
        status: IngestionStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  /// Ingests multiple files from a directory.
  /// 
  /// [directoryPath] - Path to the directory containing audio files.
  /// [recursive] - If true, also processes subdirectories.
  /// [onProgress] - Optional callback for progress updates.
  /// 
  /// Returns a list of [IngestionResult] for each processed file.
  Future<List<IngestionResult>> ingestDirectory(
    String directoryPath, {
    bool recursive = false,
    void Function(int current, int total, String filename)? onProgress,
  }) async {
    final directory = Directory(directoryPath);
    
    if (!await directory.exists()) {
      return [
        IngestionResult(
          status: IngestionStatus.error,
          errorMessage: 'Directory not found: $directoryPath',
        ),
      ];
    }

    // Collect all audio files
    final files = <File>[];
    await for (final entity in directory.list(recursive: recursive)) {
      if (entity is File && _isSupportedFormat(entity.path)) {
        files.add(entity);
      }
    }

    final results = <IngestionResult>[];
    
    for (int i = 0; i < files.length; i++) {
      final file = files[i];
      
      // Report progress
      onProgress?.call(i + 1, files.length, _extractFilename(file.path));
      
      // Ingest file
      final result = await ingestFile(file.path);
      results.add(result);
    }

    return results;
  }

  /// Calculates the MD5 hash of a file's content.
  /// 
  /// Reads the file in chunks for memory efficiency with large files.
  Future<String> _calculateFileHash(File file) async {
    final output = AccumulatorSink<Digest>();
    final input = md5.startChunkedConversion(output);

    // Read file in 64KB chunks
    // Read file in chunks for memory efficiency
    final stream = file.openRead();
    
    await for (final chunk in stream) {
      input.add(chunk);
    }
    
    input.close();
    
    return output.events.single.toString();
  }

  /// Checks if a file path has a supported audio extension.
  bool _isSupportedFormat(String filePath) {
    final extension = _getExtension(filePath);
    return _supportedExtensions.contains(extension);
  }

  /// Extracts the file extension in lowercase.
  String _getExtension(String filePath) {
    final lastDot = filePath.lastIndexOf('.');
    if (lastDot == -1) return '';
    return filePath.substring(lastDot + 1).toLowerCase();
  }

  /// Extracts the filename from a full path.
  String _extractFilename(String filePath) {
    // Handle both Windows and Unix path separators
    final lastSeparator = filePath.lastIndexOf(RegExp(r'[/\\]'));
    if (lastSeparator == -1) return filePath;
    return filePath.substring(lastSeparator + 1);
  }

  /// Gets statistics about the ingestion results.
  IngestionStats getStats(List<IngestionResult> results) {
    return IngestionStats(
      total: results.length,
      successful: results.where((r) => r.isSuccess).length,
      duplicates: results.where((r) => r.isDuplicate).length,
      skipped: results.where((r) => r.status == IngestionStatus.skipped).length,
      errors: results.where((r) => r.status == IngestionStatus.error).length,
    );
  }
}

/// Statistics summary for batch ingestion operations.
class IngestionStats {
  final int total;
  final int successful;
  final int duplicates;
  final int skipped;
  final int errors;

  const IngestionStats({
    required this.total,
    required this.successful,
    required this.duplicates,
    required this.skipped,
    required this.errors,
  });

  @override
  String toString() {
    return 'Ingestion complete: '
        '$successful added, $duplicates duplicates, '
        '$skipped skipped, $errors errors (total: $total)';
  }
}

/// Helper class for chunked hash calculation.
class AccumulatorSink<T> implements Sink<T> {
  final List<T> events = [];

  @override
  void add(T event) => events.add(event);

  @override
  void close() {}
}
