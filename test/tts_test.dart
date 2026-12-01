// Unit tests for the text to speech voice ranking, speech rate, and
// the speech speed setting.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:french_writing_tutor/models.dart';
import 'package:french_writing_tutor/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    test('slow is clearly slower than v1.0.0 on Android', () {
      // On Android flutter_tts multiplies the Dart rate by 2.0, so Dart
      // 0.5 is normal speed. v1.0.0 used 0.8, which is 1.6 times normal,
      // and v1.0.1 used 0.7, which is 1.4 times normal. Both were fast.
      final slowAndroid = speechRateFor(SpeechSpeed.slow, isWeb: false);
      expect(slowAndroid, lessThan(0.5));
      expect(slowAndroid * 2.0, lessThan(1.0));
      expect(slowAndroid * 2.0, lessThan(0.8 * 2.0));
    });

    test('slow is clearly slower than v1.0.0 on the web', () {
      // On the web the rate goes straight to the browser, where 1.0 is
      // normal. v1.0.0 used 0.8.
      final slowWeb = speechRateFor(SpeechSpeed.slow, isWeb: true);
      expect(slowWeb, lessThan(0.8));
      expect(slowWeb, lessThan(1.0));
    });

    test('normal is normal speed on both platforms', () {
      expect(speechRateFor(SpeechSpeed.normal, isWeb: false), 0.5);
      expect(speechRateFor(SpeechSpeed.normal, isWeb: true), 1.0);
    });

    test('slow is slower than normal on both platforms', () {
      expect(
        speechRateFor(SpeechSpeed.slow, isWeb: false),
        lessThan(speechRateFor(SpeechSpeed.normal, isWeb: false)),
      );
      expect(
        speechRateFor(SpeechSpeed.slow, isWeb: true),
        lessThan(speechRateFor(SpeechSpeed.normal, isWeb: true)),
      );
    });
  });

  group('speech speed setting', () {
    test('slow is the default and the choice is stored', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final progress = ProgressService(prefs);
      expect(progress.speechSpeed, SpeechSpeed.slow);
      await progress.saveSpeechSpeed(SpeechSpeed.normal);
      expect(progress.speechSpeed, SpeechSpeed.normal);
      expect(prefs.getString('speechSpeed'), 'normal');
      final reloaded = ProgressService(prefs);
      expect(reloaded.speechSpeed, SpeechSpeed.normal);
    });
  });

  group('speak call order', () {
    // Constructing TtsService creates a FlutterTts, which sets a method
    // call handler, so the test binding must exist first.
    setUpAll(() => TestWidgetsFlutterBinding.ensureInitialized());

    Future<bool> recordCalls(
      List<String> calls,
      List<double> rates,
      Future<bool> Function() run,
    ) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('flutter_tts'),
        (MethodCall call) async {
          calls.add(call.method);
          if (call.method == 'getVoices') {
            return [
              {
                'name':
                    'Microsoft Denise Online (Natural) - French (Canada)',
                'locale': 'fr-CA',
              },
              {'name': 'Google français', 'locale': 'fr-FR'},
            ];
          }
          if (call.method == 'setSpeechRate') {
            rates.add(call.arguments as double);
          }
          return 1;
        },
      );
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
          const MethodChannel('flutter_tts'),
          null,
        );
      });
      return run();
    }

    test('rate is set after the voice on every speak call', () async {
      final tts = TtsService();
      final calls = <String>[];
      final rates = <double>[];
      final ok = await recordCalls(calls, rates, () => tts.speak('Bonjour.'));
      expect(ok, isTrue);
      expect(calls, contains('setVoice'));
      expect(calls, contains('setSpeechRate'));
      expect(
        calls.indexOf('setVoice'),
        lessThan(calls.indexOf('setSpeechRate')),
        reason: 'the voice must be picked before the rate is set',
      );
      expect(
        calls.indexOf('setSpeechRate'),
        lessThan(calls.indexOf('speak')),
      );
      // Tests run on the VM, not the web, so the Android scale applies.
      expect(rates, [speechRateFor(SpeechSpeed.slow, isWeb: false)]);
      expect(rates.single, lessThan(0.5));
    });

    test('normal speed uses the normal rate', () async {
      final tts = TtsService();
      final calls = <String>[];
      final rates = <double>[];
      final ok = await recordCalls(
        calls,
        rates,
        () => tts.speak('Bonjour.', speed: SpeechSpeed.normal),
      );
      expect(ok, isTrue);
      expect(rates, [speechRateFor(SpeechSpeed.normal, isWeb: false)]);
      expect(rates.single, 0.5);
      expect(
        calls.indexOf('setVoice'),
        lessThan(calls.indexOf('setSpeechRate')),
      );
    });
  });
}
