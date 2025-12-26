/// Result of the Smart Renamer processing.
/// 
/// Contains the cleaned title extracted from polluted filenames
/// and any detected artist tag from "X Type Beat" patterns.
class SmartRenamerResult {
  /// The cleaned, human-readable title
  final String cleanedTitle;
  
  /// Detected artist tag from patterns like "Drake Type Beat"
  /// May be empty if no artist pattern is detected
  final String artistTag;

  const SmartRenamerResult({
    required this.cleanedTitle,
    required this.artistTag,
  });

  @override
  String toString() => 'SmartRenamerResult(title: $cleanedTitle, artist: $artistTag)';
}

/// Service for cleaning "polluted" beat filenames.
/// 
/// Handles common patterns found in downloaded instrumentals:
/// - [FREE], [SOLD], [EXCLUSIVE] tags
/// - Producer tags and watermarks
/// - "X Type Beat" artist references
/// - Decorative brackets and parentheses
/// - Extra whitespace and special characters
class SmartRenamerService {
  // Regex patterns for cleaning filenames
  
  /// Matches [TAG] style brackets at start: [FREE], [SOLD], etc.
  static final RegExp _bracketTags = RegExp(
    r'\[(?:FREE|SOLD|EXCLUSIVE|LEASE|NEW|HOT|FIRE|2024|2025|\d{4})\]\s*',
    caseSensitive: false,
  );

  /// Matches (TAG) style parentheses tags
  static final RegExp _parenthesesTags = RegExp(
    r'\((?:FREE|SOLD|PROD\.?\s*BY.*?|OFFICIAL|REMIX|INSTRUMENTAL|BEAT|TYPE BEAT)\)\s*',
    caseSensitive: false,
  );

  /// Matches "Artist Type Beat" or "Artist x Artist Type Beat" patterns
  static final RegExp _typeBeatPattern = RegExp(
    r'([\w\s]+(?:\s*x\s*[\w\s]+)*)\s+type\s*beat',
    caseSensitive: false,
  );

  /// Matches producer credits like "Prod. by Producer" or "Prod by X"
  static final RegExp _producerTag = RegExp(
    r'\s*[-–—]\s*(?:prod\.?\s*(?:by\s*)?|produced\s*by\s*)[\w\s]+$',
    caseSensitive: false,
  );

  /// Matches file extensions
  static final RegExp _fileExtension = RegExp(
    r'\.(mp3|wav|flac|m4a|aac|ogg)$',
    caseSensitive: false,
  );

  /// Matches extra whitespace
  static final RegExp _extraWhitespace = RegExp(r'\s{2,}');

  /// Matches common separators and decorations
  static final RegExp _decorations = RegExp(
    r'[-–—_|]+\s*$|^\s*[-–—_|]+',
  );

  /// Matches common unnecessary suffixes
  static final RegExp _suffixes = RegExp(
    r'\s*[-–—]\s*(instrumental|beat|free|download|mp3|wav).*$',
    caseSensitive: false,
  );

  /// Matches year patterns like (2024) or - 2024
  static final RegExp _yearPatterns = RegExp(
    r'\s*[\(\[]\s*\d{4}\s*[\)\]]|\s*[-–—]\s*\d{4}\s*$',
  );

  /// Cleans a polluted filename and extracts the title and artist.
  /// 
  /// Example transformations:
  /// - "[FREE] Drake x Travis Scott Type Beat - \"Night Drive\" (Prod. by XYZ)"
  ///   → title: "Night Drive", artist: "Drake x Travis Scott"
  /// - "[SOLD] Gunna Type Beat 2024"
  ///   → title: "Gunna Type Beat", artist: "Gunna"
  SmartRenamerResult process(String filename) {
    // Remove file extension first
    String cleaned = filename.replaceAll(_fileExtension, '');
    
    // Extract artist from "Type Beat" pattern before cleaning
    String artistTag = _extractArtistTag(cleaned);
    
    // Apply cleaning patterns
    cleaned = _cleanFilename(cleaned);
    
    // If the result is empty or too short, use original (cleaned of extension)
    if (cleaned.trim().length < 2) {
      cleaned = filename
          .replaceAll(_fileExtension, '')
          .replaceAll(_bracketTags, '')
          .trim();
    }

    return SmartRenamerResult(
      cleanedTitle: cleaned,
      artistTag: artistTag,
    );
  }

  /// Extracts artist name from "X Type Beat" patterns.
  String _extractArtistTag(String input) {
    final match = _typeBeatPattern.firstMatch(input);
    if (match != null && match.group(1) != null) {
      return match.group(1)!.trim();
    }
    return '';
  }

  /// Applies all cleaning transformations to the filename.
  String _cleanFilename(String input) {
    String result = input;

    // Remove bracket tags [FREE], [SOLD], etc.
    result = result.replaceAll(_bracketTags, '');

    // Remove parentheses tags
    result = result.replaceAll(_parenthesesTags, '');

    // Remove year patterns
    result = result.replaceAll(_yearPatterns, '');

    // Remove producer tags
    result = result.replaceAll(_producerTag, '');

    // Remove common suffixes
    result = result.replaceAll(_suffixes, '');

    // Extract quoted title if present (e.g., "Night Drive")
    final quotedTitle = _extractQuotedTitle(result);
    if (quotedTitle.isNotEmpty) {
      result = quotedTitle;
    } else {
      // Clean remaining decorations and "Type Beat" suffix
      result = result.replaceAll(
        RegExp(r'\s*type\s*beat.*$', caseSensitive: false),
        '',
      );
    }

    // Clean up decorations
    result = result.replaceAll(_decorations, '');

    // Normalize whitespace
    result = result.replaceAll(_extraWhitespace, ' ').trim();

    // Title case the result
    result = _toTitleCase(result);

    return result;
  }

  /// Extracts a title from quotes like "Night Drive" or 'Midnight'.
  String _extractQuotedTitle(String input) {
    // Match double quotes
    final doubleQuoteMatch = RegExp(r'"([^"]+)"').firstMatch(input);
    if (doubleQuoteMatch != null) {
      return doubleQuoteMatch.group(1)!.trim();
    }

    // Match single quotes
    final singleQuoteMatch = RegExp(r"'([^']+)'").firstMatch(input);
    if (singleQuoteMatch != null) {
      return singleQuoteMatch.group(1)!.trim();
    }

    // Match curly quotes
    final curlyQuoteMatch = RegExp(r'[""]([^""]+)[""]').firstMatch(input);
    if (curlyQuoteMatch != null) {
      return curlyQuoteMatch.group(1)!.trim();
    }

    return '';
  }

  /// Converts a string to Title Case.
  String _toTitleCase(String input) {
    if (input.isEmpty) return input;
    
    // Words that should stay lowercase (unless first)
    const lowercaseWords = {'a', 'an', 'the', 'and', 'but', 'or', 'for', 'nor', 
                           'on', 'at', 'to', 'by', 'of', 'in', 'x'};
    
    final words = input.toLowerCase().split(' ');
    final result = <String>[];
    
    for (int i = 0; i < words.length; i++) {
      final word = words[i];
      if (word.isEmpty) continue;
      
      if (i == 0 || !lowercaseWords.contains(word)) {
        // Capitalize first letter
        result.add(word[0].toUpperCase() + word.substring(1));
      } else {
        result.add(word);
      }
    }
    
    return result.join(' ');
  }
}
