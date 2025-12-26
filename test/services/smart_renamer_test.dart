import 'package:flutter_test/flutter_test.dart';
import 'package:beat_browser/services/smart_renamer_service.dart';

void main() {
  late SmartRenamerService renamer;

  setUp(() {
    renamer = SmartRenamerService();
  });

  group('SmartRenamerService', () {
    group('process()', () {
      test('removes [FREE] tag from filename', () {
        final result = renamer.process('[FREE] Drake Type Beat 2024.mp3');
        
        expect(result.cleanedTitle, isNot(contains('[FREE]')));
        expect(result.artistTag, equals('Drake'));
      });

      test('removes [SOLD] tag from filename', () {
        final result = renamer.process('[SOLD] Travis Scott Type Beat.wav');
        
        expect(result.cleanedTitle, isNot(contains('[SOLD]')));
        expect(result.artistTag, equals('Travis Scott'));
      });

      test('extracts artist from "X Type Beat" pattern', () {
        final result = renamer.process('Gunna x Lil Baby Type Beat - Drip.mp3');
        
        expect(result.artistTag, equals('Gunna x Lil Baby'));
      });

      test('extracts quoted title', () {
        final result = renamer.process('[FREE] Drake Type Beat - "Night Drive" (Prod. by XYZ).mp3');
        
        expect(result.cleanedTitle, equals('Night Drive'));
        expect(result.artistTag, equals('Drake'));
      });

      test('removes producer tags', () {
        final result = renamer.process('Smooth Beat - Prod by Producer123.mp3');
        
        expect(result.cleanedTitle, isNot(contains('Prod')));
        expect(result.cleanedTitle, isNot(contains('Producer123')));
      });

      test('removes year patterns', () {
        final result = renamer.process('Summer Vibes (2024).mp3');
        
        expect(result.cleanedTitle, isNot(contains('2024')));
      });

      test('applies title case', () {
        final result = renamer.process('some random beat name.mp3');
        
        expect(result.cleanedTitle, equals('Some Random Beat Name'));
      });

      test('removes file extension', () {
        final result = renamer.process('Track Name.mp3');
        
        expect(result.cleanedTitle, isNot(contains('.mp3')));
      });

      test('handles complex polluted filename', () {
        final result = renamer.process(
          '[FREE] Sade x Erykah Badu Type Beat 2024 - "You Are Divine" (Prod. by SmoothBeats).wav'
        );
        
        expect(result.cleanedTitle, equals('You Are Divine'));
        expect(result.artistTag, equals('Sade x Erykah Badu'));
      });

      test('handles filename without type beat pattern', () {
        final result = renamer.process('Midnight Dreams Instrumental.mp3');
        
        expect(result.cleanedTitle, isNotEmpty);
        expect(result.artistTag, isEmpty);
      });

      test('handles multiple bracket tags', () {
        final result = renamer.process('[FREE] [2024] [HOT] Beat Name.mp3');
        
        expect(result.cleanedTitle, isNot(contains('[')));
        expect(result.cleanedTitle, isNot(contains(']')));
      });
    });
  });
}
