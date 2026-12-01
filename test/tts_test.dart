// Unit tests for the text to speech voice ranking and speech rate.

import 'package:flutter_test/flutter_test.dart';
import 'package:french_writing_tutor/services.dart';

void main() {
  group('selectFrenchVoice', () {
    test('prefers a natural French voice over the default', () {
      final voices = [
        {'name': 'Google français', 'locale': 'fr-FR'},
        {
          'name': 'Microsoft Denise Online (Natural) - French (Canada)',
          'locale': 'fr-CA',
        },
        {'name': 'Microsoft Hortense - French (France)', 'locale': 'fr-FR'},
      ];
      final picked = selectFrenchVoice(voices);
      expect(picked, isNotNull);
      expect(picked!['name'], contains('Natural'));
    });

    test('prefers an enhanced voice when no natural voice exists', () {
      final voices = [
        {'name': 'Google français', 'locale': 'fr-FR'},
        {'name': 'French Enhanced Voice', 'locale': 'fr-FR'},
      ];
      final picked = selectFrenchVoice(voices);
      expect(picked, isNotNull);
      expect(picked!['name'], contains('Enhanced'));
    });

    test('prefers a Google or Microsoft voice over an unnamed one', () {
      final voices = [
        {'name': 'fr-FR-language', 'locale': 'fr-FR'},
        {'name': 'Google français', 'locale': 'fr-FR'},
      ];
      final picked = selectFrenchVoice(voices);
      expect(picked, isNotNull);
      expect(picked!['name'], contains('Google'));
    });

    test('falls back to any French voice', () {
      final voices = [
        {'name': 'Google US English', 'locale': 'en-US'},
        {'name': 'fr-FR-language', 'locale': 'fr-FR'},
      ];
      final picked = selectFrenchVoice(voices);
      expect(picked, isNotNull);
      expect(picked!['locale'], 'fr-FR');
    });

    test('returns null when no French voice exists', () {
      final voices = [
        {'name': 'Google US English', 'locale': 'en-US'},
        {'name': 'Google Deutsch', 'locale': 'de-DE'},
      ];
      expect(selectFrenchVoice(voices), isNull);
      expect(selectFrenchVoice([]), isNull);
    });

    test('ignores non map entries', () {
      final voices = [
        'fr-FR',
        {'name': 'Google français', 'locale': 'fr-FR'},
      ];
      final picked = selectFrenchVoice(voices);
      expect(picked, isNotNull);
      expect(picked!['name'], contains('Google'));
    });
  });

  group('speech rate', () {
    test('dictation is slower than the old 0.8 rate', () {
      expect(TtsService.speechRate, 0.7);
      expect(TtsService.speechRate, lessThan(0.8));
      expect(TtsService.speechRate, greaterThan(0.5));
    });
  });
}
