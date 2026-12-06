// Widget tests for the sprite layer: unlock dialog, home tile,
// retroactive summary, collection states, and the detail view.


import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:french_writing_tutor/content/verbs.dart';
import 'package:french_writing_tutor/main.dart';
import 'package:french_writing_tutor/models.dart';
import 'package:french_writing_tutor/services.dart';
import 'package:french_writing_tutor/sprites/sprite_service.dart';
import 'package:french_writing_tutor/sprites/sprite_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _settle(WidgetTester tester) async {
  // The game background and idle sprites animate forever, so tests
  // advance a bounded amount of fake time instead of pumpAndSettle.
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<SpriteService> _pumpApp(
  WidgetTester tester,
  Map<String, Object> values,
) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  final progress = ProgressService(prefs);
  final sprites = SpriteService(prefs, progress, now: () => DateTime(2026, 12, 2));
  await tester.pumpWidget(FrenchTutorApp(progress: progress, sprites: sprites));
  await _settle(tester);
  return sprites;
}

Map<String, Object> _fresh() => {
      'hasProfile': true,
      'name': 'Jeremiah',
      'grade': 7,
      'stream': 'core',
    };

/// Pumps fixed frames until no unlock dialog remains. The unlock
/// animation repeats, so pumpAndSettle cannot run while one is open.
Future<void> _dismissUnlocks(WidgetTester tester) async {
  var quietRounds = 0;
  for (var i = 0; i < 40 && quietRounds < 4; i++) {
    await tester.pump(const Duration(milliseconds: 200));
    final button = find.text('Super !');
    if (button.evaluate().isEmpty) {
      quietRounds++;
    } else {
      quietRounds = 0;
      await tester.tap(button);
    }
  }
  await _settle(tester);
}

Future<void> _tapTile(WidgetTester tester, String title) async {
  final tile = find.widgetWithText(ListTile, title);
  await tester.scrollUntilVisible(tile, 100);
  await tester.tap(tile);
  await _settle(tester);
}

/// Pumps fixed frames until the text appears, for dialogs that open
/// after an async save and a post frame callback.
Future<void> _waitForText(WidgetTester tester, String text) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (find.text(text).evaluate().isNotEmpty) return;
  }
}

String _visibleVerbAnswer(WidgetTester tester) {
  final items = verbItems
      .where((i) => i.grade == GradeLevel.seven && i.stream == FrenchStream.core)
      .toList();
  for (final item in items) {
    if (find.text(item.sentenceWithBlank).evaluate().isNotEmpty) {
      return item.answer;
    }
  }
  throw StateError('no visible verb item');
}

void main() {
  testWidgets('first correct answer shows the unlock dialog', (tester) async {
    final sprites = await _pumpApp(tester, _fresh());
    expect(find.text('Mes sprites : 0 sur 38'), findsOneWidget);

    await _tapTile(tester, 'Conjuguer les verbes');
    await tester.tap(find.text(_visibleVerbAnswer(tester)));
    await _waitForText(tester, 'Nouveau sprite !');

    expect(find.text('Nouveau sprite !'), findsOneWidget);
    expect(find.text("Loup d'ombre"), findsWidgets);
    expect(find.text('Commun'), findsWidgets);
    expect(find.byType(AnimatedSpriteView), findsWidgets);

    await _dismissUnlocks(tester);
    expect(find.textContaining('Bravo'), findsOneWidget);
    expect(sprites.unlockedCount, 1);

    await tester.pageBack();
    await _settle(tester);
    expect(find.text('Mes sprites : 1 sur 38'), findsOneWidget);
    expect(find.textContaining("Dernier sprite : Loup d'ombre"), findsOneWidget);
  });

  testWidgets('collection shows owned color and locked hints', (tester) async {
    await _pumpApp(tester, {
      ..._fresh(),
      'correct_phrases': 12,
      'total_phrases': 12,
    });

    // The retroactive summary appears first.
    expect(find.text('Bonne nouvelle !'), findsOneWidget);
    await tester.tap(find.text('Voir mes sprites'));
    await _settle(tester);

    expect(find.text('Mes sprites'), findsWidgets);
    expect(find.textContaining('sur 38'), findsOneWidget);
    expect(find.text("Loup d'ombre"), findsOneWidget);
    expect(find.text('Obtiens 300 bonnes réponses'), findsOneWidget);
    expect(find.text('Légendaire'), findsWidgets);
  });

  testWidgets('sprite detail shows accomplishment and date', (tester) async {
    await _pumpApp(tester, {
      ..._fresh(),
      'correct_phrases': 1,
      'total_phrases': 1,
    });
    expect(find.text('Bonne nouvelle !'), findsOneWidget);
    await tester.tap(find.text('Super !'));
    await _settle(tester);

    await _tapTile(tester, 'Mes sprites : 1 sur 38');
    await tester.tap(find.text("Loup d'ombre"));
    // The detail view animates, so pump fixed frames instead of settling.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Comment tu l\u2019as gagné'), findsOneWidget);
    expect(find.text('Première bonne réponse !'), findsOneWidget);
    expect(find.text('Gagné le 2 décembre 2026.'), findsOneWidget);
    expect(find.byType(AnimatedSpriteView), findsWidgets);
    // The stats page shows the three ratings and the signature move.
    expect(find.text('Statistiques'), findsOneWidget);
    expect(find.text('Force'), findsOneWidget);
    expect(find.text('Défense'), findsOneWidget);
    expect(find.text('PV'), findsOneWidget);
    expect(find.text('48'), findsOneWidget);
    expect(find.text('Puissance : 120'), findsOneWidget);
    expect(find.text('Compétence'), findsOneWidget);
    expect(find.text('Deuxième chance'), findsOneWidget);
    expect(find.text('Compagnon actuel'), findsOneWidget);
    expect(find.text('Attaque spéciale'), findsOneWidget);
    expect(find.text("Griffe d'ombre"), findsOneWidget);
    expect(find.textContaining('griffes noires'), findsOneWidget);

    // The toggle switches the whole stats page to English.
    await tester.tap(find.text('Translate to English'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Strength'), findsOneWidget);
    expect(find.text('Defense'), findsOneWidget);
    expect(find.text('HP'), findsOneWidget);
    expect(find.text('Statistics'), findsOneWidget);
    expect(find.text('Power: 120'), findsOneWidget);
    expect(find.text('Skill'), findsOneWidget);
    expect(find.text('Second Chance'), findsOneWidget);
    expect(find.text('Current companion'), findsOneWidget);
    expect(find.text('Special Attack'), findsOneWidget);
    expect(find.text('Shadow Claw'), findsOneWidget);
    expect(find.textContaining('claws as black as the night'), findsOneWidget);
    expect(find.text('Shadow Wolf'), findsWidgets);
    expect(find.text('Common'), findsOneWidget);
    expect(find.text('Earned on December 2, 2026.'), findsOneWidget);
    expect(find.text('Force'), findsNothing);

    // Tapping back restores French.
    await tester.tap(find.text('Traduire en français'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Force'), findsOneWidget);
    expect(find.text('Défense'), findsOneWidget);
    expect(find.text('PV'), findsOneWidget);
  });

  testWidgets('stats page remembers the English choice', (tester) async {
    await _pumpApp(tester, {
      ..._fresh(),
      'correct_phrases': 1,
      'total_phrases': 1,
      'sprite_statsEnglish': true,
    });
    expect(find.text('Bonne nouvelle !'), findsOneWidget);
    await tester.tap(find.text('Super !'));
    await _settle(tester);

    await _tapTile(tester, 'Mes sprites : 1 sur 38');
    await tester.tap(find.text("Loup d'ombre"));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Strength'), findsOneWidget);
    expect(find.text('Shadow Wolf'), findsWidgets);
    expect(find.text('Traduire en français'), findsOneWidget);
  });

  testWidgets('locked sprite tap explains how to earn it', (tester) async {
    await _pumpApp(tester, _fresh());
    await _tapTile(tester, 'Mes sprites : 0 sur 38');
    await tester.tap(find.text('Obtiens 300 bonnes réponses'));
    await _settle(tester);
    expect(find.text('Sprite secret'), findsOneWidget);
    expect(
      find.textContaining('Pour le gagner : Obtiens 300 bonnes réponses.'),
      findsOneWidget,
    );
    // Locked sprites keep their stats and move hidden.
    expect(find.text('Force'), findsNothing);
    expect(find.text('Statistiques'), findsNothing);
    expect(find.text('Souffle du vide'), findsNothing);
  });
}
