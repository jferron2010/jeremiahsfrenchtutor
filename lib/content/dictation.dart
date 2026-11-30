// Dictation sentences, read aloud by the device text to speech.
// The student listens and writes what he hears. Sentences grow longer
// and use more complex grammar from grade 7 to grade 8, and from
// Core French to French Immersion.

import '../models.dart';

const List<DictationItem> dictationItems = [
  // Grade 7, Core French
  DictationItem(
    id: 'd7c1',
    grade: GradeLevel.seven,
    stream: FrenchStream.core,
    text: 'Je mange une pomme rouge dans la cuisine.',
    hint: 'Écoute bien le son des mots. Pomme et rouge sont des mots faciles.',
  ),
  DictationItem(
    id: 'd7c2',
    grade: GradeLevel.seven,
    stream: FrenchStream.core,
    text: 'Mon chien dort sous la table du salon.',
    hint: 'Il y a un mot pour dire où dort le chien.',
  ),
  DictationItem(
    id: 'd7c3',
    grade: GradeLevel.seven,
    stream: FrenchStream.core,
    text: 'Hier, nous avons joué au soccer au parc.',
    hint: 'Hier montre que c\u2019est le passé composé. Écoute avons joué.',
  ),
  DictationItem(
    id: 'd7c4',
    grade: GradeLevel.seven,
    stream: FrenchStream.core,
    text: 'Ma mère prépare un bon repas pour ma famille.',
    hint: 'Prépare est au présent. Bon s\u2019écrit avec un n.',
  ),
  DictationItem(
    id: 'd7c5',
    grade: GradeLevel.seven,
    stream: FrenchStream.core,
    text: 'Les élèves sont contents de partir en vacances.',
    hint: 'Contents s\u2019accorde avec élèves, masculin pluriel.',
  ),
  DictationItem(
    id: 'd7c6',
    grade: GradeLevel.seven,
    stream: FrenchStream.core,
    text: 'Tu devrais boire de l\u2019eau quand il fait chaud.',
    hint: 'Devrais est le conditionnel. Écoute le son è.',
  ),
  // Grade 7, French Immersion
  DictationItem(
    id: 'd7i1',
    grade: GradeLevel.seven,
    stream: FrenchStream.immersion,
    text: 'Quand j\u2019étais petit, je jouais au hockey chaque hiver.',
    hint: 'Deux verbes à l\u2019imparfait, étais et jouais, pour une habitude.',
  ),
  DictationItem(
    id: 'd7i2',
    grade: GradeLevel.seven,
    stream: FrenchStream.immersion,
    text: 'Il pleuvait quand nous sommes sortis de la maison.',
    hint: 'Il pleuvait donne le décor, nous sommes sortis raconte l\u2019action.',
  ),
  DictationItem(
    id: 'd7i3',
    grade: GradeLevel.seven,
    stream: FrenchStream.immersion,
    text: 'D\u2019abord, nous avons préparé le repas, et puis nous avons mangé ensemble.',
    hint: 'D\u2019abord et et puis organisent les actions dans l\u2019ordre.',
  ),
  DictationItem(
    id: 'd7i4',
    grade: GradeLevel.seven,
    stream: FrenchStream.immersion,
    text: 'Elle est la plus rapide de son équipe de soccer.',
    hint: 'La plus rapide est le superlatif. Écoute bien le son de rapide.',
  ),
  DictationItem(
    id: 'd7i5',
    grade: GradeLevel.seven,
    stream: FrenchStream.immersion,
    text: 'Si tu viens demain, nous jouerons au soccer après l\u2019école.',
    hint: 'Si avec le présent, puis le futur simple, jouerons.',
  ),
  DictationItem(
    id: 'd7i6',
    grade: GradeLevel.seven,
    stream: FrenchStream.immersion,
    text: 'Les élèves ont fini leurs devoirs avant le dîner.',
    hint: 'Ont fini est le passé composé de finir. Leurs montre la possession.',
  ),
  // Grade 8, Core French
  DictationItem(
    id: 'd8c1',
    grade: GradeLevel.eight,
    stream: FrenchStream.core,
    text: 'Je lui ai donné mon livre hier après l\u2019école.',
    hint: 'Lui se place avant le verbe au passé composé.',
  ),
  DictationItem(
    id: 'd8c2',
    grade: GradeLevel.eight,
    stream: FrenchStream.core,
    text: 'Elle n\u2019a jamais visité Paris, mais elle voudrait y aller.',
    hint: 'Ne, jamais entoure le verbe. Y remplace le lieu.',
  ),
  DictationItem(
    id: 'd8c3',
    grade: GradeLevel.eight,
    stream: FrenchStream.core,
    text: 'Si j\u2019avais de l\u2019argent, j\u2019achèterais un vélo rouge.',
    hint: 'Si avec l\u2019imparfait, puis le conditionnel, j\u2019achèterais.',
  ),
  DictationItem(
    id: 'd8c4',
    grade: GradeLevel.eight,
    stream: FrenchStream.core,
    text: 'J\u2019avais fini mes devoirs avant le souper.',
    hint: 'J\u2019avais fini est le plus-que-parfait, encore plus ancien.',
  ),
  DictationItem(
    id: 'd8c5',
    grade: GradeLevel.eight,
    stream: FrenchStream.core,
    text: 'Il m\u2019a dit qu\u2019il viendrait demain pour nous aider.',
    hint: 'Viendrait est le conditionnel dans le discours rapporté.',
  ),
  DictationItem(
    id: 'd8c6',
    grade: GradeLevel.eight,
    stream: FrenchStream.core,
    text: 'C\u2019est le livre dont je t\u2019ai parlé la semaine dernière.',
    hint: 'Dont relie les deux parties de la phrase.',
  ),
  // Grade 8, French Immersion
  DictationItem(
    id: 'd8i1',
    grade: GradeLevel.eight,
    stream: FrenchStream.immersion,
    text: 'Quand nous sommes arrivés, tout le monde dormait déjà dans la maison.',
    hint: 'Nous sommes arrivés est le passé composé, dormait est l\u2019imparfait.',
  ),
  DictationItem(
    id: 'd8i2',
    grade: GradeLevel.eight,
    stream: FrenchStream.immersion,
    text: 'Le professeur nous a demandé si nous avions compris la leçon.',
    hint: 'Avions compris est le plus-que-parfait après si.',
  ),
  DictationItem(
    id: 'd8i3',
    grade: GradeLevel.eight,
    stream: FrenchStream.immersion,
    text: 'Elle s\u2019est levée tôt pour ne pas manquer son autobus.',
    hint: 'S\u2019est levée est un verbe pronominal au passé composé.',
  ),
  DictationItem(
    id: 'd8i4',
    grade: GradeLevel.eight,
    stream: FrenchStream.immersion,
    text: 'Ils ont décidé de rester parce qu\u2019il faisait trop froid dehors.',
    hint: 'Parce que donne la raison, faisait est l\u2019imparfait.',
  ),
  DictationItem(
    id: 'd8i5',
    grade: GradeLevel.eight,
    stream: FrenchStream.immersion,
    text: 'Si nous partons maintenant, nous arriverons avant la nuit.',
    hint: 'Si avec le présent, puis le futur simple, arriverons.',
  ),
  DictationItem(
    id: 'd8i6',
    grade: GradeLevel.eight,
    stream: FrenchStream.immersion,
    text: 'Je ne connais personne qui parle japonais dans mon école.',
    hint: 'Ne, personne veut dire aucun être humain.',
  ),
];
