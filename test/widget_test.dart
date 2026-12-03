// Widget tests: every screen opens and every exercise type works end to end.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:french_writing_tutor/main.dart';
import 'package:french_writing_tutor/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProgressService> _serviceWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  return ProgressService(prefs);
}

Future<void> _pumpHome(WidgetTester tester) async {
  // Tall viewport so long screens build all their children at once.
  // With the default 600px height, ListView children below the fold are
  // not built, so finders miss them and scrollUntilVisible trips over
  // screens that contain a second, nested scrollable.
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final progress = await _serviceWith({
    'hasProfile': true,
    'name': 'Jeremiah',
    'grade': 7,
    'stream': 'core',
  });
  await tester.pumpWidget(FrenchTutorApp(progress: progress));
  await tester.pumpAndSettle();
}

/// Opens a skill tile from the home list. Uses scrollUntilVisible because
/// tiles below the fold are not built until the list scrolls to them, and
/// widgetWithText(ListTile, ...) so the Dictée tile is not confused with
/// the Dictée label in the progress card.
Future<void> _tapTile(WidgetTester tester, String title) async {
  final tile = find.widgetWithText(ListTile, title);
  await tester.scrollUntilVisible(tile, 100);
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

/// Dismisses sprite unlock dialogs. The unlock animation repeats, so
/// pumpAndSettle cannot run while a dialog is open; pump fixed frames
/// and tap through the celebrations instead. Queued dialogs appear a
/// frame or two after the previous one closes, so keep checking for a
/// few quiet rounds before settling.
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
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('setup flow saves the profile and shows home', (tester) async {
    final progress = await _serviceWith({});
    await tester.pumpWidget(FrenchTutorApp(progress: progress));
    await tester.pumpAndSettle();

    expect(find.text('Bienvenue!'), findsOneWidget);
    expect(find.text('Commencer'), findsOneWidget);
    await tester.tap(find.text('Commencer'));
    await tester.pumpAndSettle();

    expect(find.text('Bonjour, Jeremiah!'), findsOneWidget);
    expect(find.textContaining('7e année'), findsOneWidget);
  });

  testWidgets('home shows all six skill tiles and each opens', (tester) async {
    await _pumpHome(tester);
    const tiles = {
      'Construire des phrases': 'Phrases, 1 sur 8',
      'Conjuguer les verbes': 'Verbes, 1 sur 8',
      'Dictée': 'Dictée, 1 sur 6',
      'Écrire un paragraphe': 'Écrire un paragraphe',
      'Lecture et compréhension': 'Lecture et compréhension',
      'Mes mots': 'Mes mots',
    };
    for (final entry in tiles.entries) {
      await _tapTile(tester, entry.key);
      expect(find.text(entry.value), findsWidgets);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('sentence building accepts the right order', (tester) async {
    await _pumpHome(tester);
    await _tapTile(tester, 'Construire des phrases');

    for (final word in ['Les', 'filles', 'sont', 'contentes']) {
      await tester.tap(find.text(word).first);
      await tester.pump();
    }
    await tester.tap(find.text('Vérifier'));
    await _dismissUnlocks(tester);
    expect(find.textContaining('Bravo'), findsOneWidget);
    expect(find.text('Les filles sont contentes.'), findsOneWidget);
  });

  testWidgets('sentence building rejects the wrong order', (tester) async {
    await _pumpHome(tester);
    await _tapTile(tester, 'Construire des phrases');

    for (final word in ['filles', 'Les', 'sont', 'contentes']) {
      await tester.tap(find.text(word).first);
      await tester.pump();
    }
    await tester.tap(find.text('Vérifier'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pas tout à fait'), findsOneWidget);
  });

  testWidgets('verb exercise accepts the right form', (tester) async {
    await _pumpHome(tester);
    await _tapTile(tester, 'Conjuguer les verbes');

    await tester.tap(find.text('est allée'));
    await _dismissUnlocks(tester);
    expect(find.textContaining('Bravo'), findsOneWidget);
  });

  testWidgets('verb exercise rejects the wrong form', (tester) async {
    await _pumpHome(tester);
    await _tapTile(tester, 'Conjuguer les verbes');

    await tester.tap(find.text('a allée'));
    await tester.pumpAndSettle();
    expect(find.textContaining('La bonne réponse est'), findsOneWidget);
  });

  testWidgets('dictation accepts an exact transcription', (tester) async {
    await _pumpHome(tester);
    await _tapTile(tester, 'Dictée');

    expect(find.text('Écouter la phrase'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField),
      'Je mange une pomme rouge dans la cuisine.',
    );
    await tester.pump();
    await tester.tap(find.text('Vérifier'));
    await _dismissUnlocks(tester);
    expect(find.text('Ta phrase, mot par mot.'), findsOneWidget);
  });

  testWidgets('writing check passes a good paragraph', (tester) async {
    await _pumpHome(tester);
    await _tapTile(tester, 'Écrire un paragraphe');

    await tester.enterText(
      find.byType(TextField),
      "Bonjour mon ami! Je suis en vacances à la plage. Hier, j'ai nagé dans les vagues et j'ai construit un château de sable. Le soleil est beau et je suis content. Salut!",
    );
    await tester.pump();
    await tester.tap(find.text('Vérifier mon texte'));
    await _dismissUnlocks(tester);
    expect(find.textContaining('réussites sur'), findsOneWidget);
  });

  testWidgets('reading passage answers are checked', (tester) async {
    await _pumpHome(tester);
    await _tapTile(tester, 'Lecture et compréhension');

    await tester.tap(find.text('Mon meilleur ami'));
    await tester.pumpAndSettle();
    expect(find.textContaining("Mon meilleur ami s'appelle Lucas"), findsOneWidget);

    await tester.tap(find.text('Douze ans'));
    await tester.pump();
    await tester.tap(find.text('Dans le parc'));
    await tester.pump();
    await tester.tap(find.text('Ils vont à la bibliothèque'));
    await tester.pump();

    await tester.enterText(find.byType(TextField).at(0), 'gentil et drôle');
    await tester.enterText(find.byType(TextField).at(1), "Il m'écoute");
    await tester.pump();
    await tester.tap(find.text('Vérifier mes réponses'));
    await _dismissUnlocks(tester);
    expect(find.text('Ton résultat, 5 bonnes réponses sur 5.'), findsOneWidget);
  });

  testWidgets('vocabulary filters show the empty state when nothing is due', (tester) async {
    await _pumpHome(tester);
    await _tapTile(tester, 'Mes mots');

    expect(find.text("l'amitié"), findsOneWidget);
    await tester.tap(find.text('À revoir'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Aucun mot ici pour le moment'), findsOneWidget);
  });

  testWidgets('settings change the grade shown on home', (tester) async {
    await _pumpHome(tester);
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();

    await tester.tap(find.text('8e année'));
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('8e année'), findsOneWidget);
  });

  testWidgets('settings save the speech speed', (tester) async {
    await _pumpHome(tester);
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();

    expect(find.text('Vitesse de la voix'), findsOneWidget);
    expect(find.text('Lente'), findsOneWidget);
    await tester.tap(find.text('Normale'));
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('speechSpeed'), 'normal');
  });
}
