// Paragraph writing prompts.
// Curriculum grounding: Ontario FSL, Core French 2013, strand D.
// D1.1 decide purpose and audience, D1.2 write in a form for that purpose,
// D2.1 gather and organize ideas, D2.2 draft and revise, D2.3 produce a
// polished text, D2.4 reflect on the writing process.
// Grade 7 forms: postcard, letter, poster, description.
// Grade 8 forms: opinion letter, biography, travel journal, news article,
// argumentative essay, mystery story, blog.

import '../models.dart';

const List<WritingPrompt> writingPrompts = [
  // Grade 7, Core French
  WritingPrompt(
    id: 'w7c1',
    grade: GradeLevel.seven,
    stream: FrenchStream.core,
    title: 'Une carte postale de vacances',
    genre: 'Carte postale',
    situation:
        'Tu es en vacances au bord de la mer. Écris une carte postale à un ami pour lui raconter tes vacances.',
    minSentences: 4,
    targets: ['Utilise le passé composé deux fois', 'Dis où tu es et ce que tu fais', 'Termine par une salutation'],
    helpWords: ['la plage', 'le soleil', 'nager', 'jouer', 'content', 'super'],
  ),
  WritingPrompt(
    id: 'w7c2',
    grade: GradeLevel.seven,
    stream: FrenchStream.core,
    title: 'Décris ton meilleur ami',
    genre: 'Description',
    situation:
        'Décris ton meilleur ami ou ta meilleure amie. Parle de son apparence, de sa personnalité et de ce que vous aimez faire ensemble.',
    minSentences: 4,
    targets: ['Accorde les adjectifs avec les noms', 'Utilise au moins trois adjectifs', 'Dis pourquoi c\u2019est ton ami'],
    helpWords: ['gentil', 'drôle', 'grand', 'sportif', 'aimable', 'souriant'],
  ),
  WritingPrompt(
    id: 'w7c3',
    grade: GradeLevel.seven,
    stream: FrenchStream.core,
    title: 'Les règles de la classe',
    genre: 'Affiche avec des règles',
    situation:
        'Écris une affiche pour ta classe avec trois règles importantes. Pour chaque règle, explique pourquoi elle est importante.',
    minSentences: 3,
    targets: ['Utilise il faut et un infinitif', 'Donne une raison avec parce que', 'Écris des phrases complètes'],
    helpWords: ['écouter', 'respecter', 'aider', 'travailler', 'important', 'ensemble'],
  ),
  WritingPrompt(
    id: 'w7c4',
    grade: GradeLevel.seven,
    stream: FrenchStream.core,
    title: 'Une lettre de conseils',
    genre: 'Lettre',
    situation:
        'Ton ami est triste parce qu\u2019il a perdu son match de soccer. Écris-lui une lettre avec trois conseils pour se sentir mieux.',
    minSentences: 4,
    targets: ['Utilise tu devrais deux fois', 'Commence par une salutation', 'Termine par une salutation'],
    helpWords: ['ne t\u2019inquiète pas', 'tu peux', 'essaie', 'la prochaine fois', 'courage'],
  ),
  // Grade 7, French Immersion
  WritingPrompt(
    id: 'w7i1',
    grade: GradeLevel.seven,
    stream: FrenchStream.immersion,
    title: 'Une journée mémorable',
    genre: 'Récit',
    situation:
        'Raconte une journée que tu n\u2019oublieras jamais. Décris le décor, ce qui s\u2019est passé, et comment tu te sentais.',
    minSentences: 5,
    targets: ['Utilise l\u2019imparfait pour le décor', 'Utilise le passé composé pour les actions', 'Utilise d\u2019abord, ensuite, enfin'],
    helpWords: ['soudain', 'tout à coup', 'ensuite', 'enfin', 'heureux', 'surpris'],
  ),
  WritingPrompt(
    id: 'w7i2',
    grade: GradeLevel.seven,
    stream: FrenchStream.immersion,
    title: 'Mon opinion sur le sport',
    genre: 'Paragraphe d\u2019opinion',
    situation:
        'Penses-tu que le sport est important à l\u2019école? Donne ton opinion et deux raisons pour l\u2019appuyer.',
    minSentences: 4,
    targets: ['Commence par je pense que', 'Donne deux raisons avec parce que', 'Utilise le présent'],
    helpWords: ['la santé', 'l\u2019équipe', 'apprendre', 'important', 'selon moi', 'd\u2019abord'],
  ),
  WritingPrompt(
    id: 'w7i3',
    grade: GradeLevel.seven,
    stream: FrenchStream.immersion,
    title: 'Un festival dans ma ville',
    genre: 'Description',
    situation:
        'Décris un festival qui a lieu dans ta ville ou dans ta région. Parle des activités, de la nourriture et de l\u2019ambiance.',
    minSentences: 5,
    targets: ['Utilise le superlatif une fois', 'Décris avec des adjectifs accordés', 'Utilise le présent'],
    helpWords: ['la musique', 'délicieux', 'animé', 'les visiteurs', 'chaque année', 'célèbre'],
  ),
  WritingPrompt(
    id: 'w7i4',
    grade: GradeLevel.seven,
    stream: FrenchStream.immersion,
    title: 'Une lettre à un ami',
    genre: 'Lettre',
    situation:
        'Ton ami a un problème, il se dispute souvent avec son frère. Écris-lui une lettre pour l\u2019aider, avec trois conseils.',
    minSentences: 5,
    targets: ['Utilise tu devrais ou il faut', 'Commence par une salutation', 'Utilise le passé composé une fois'],
    helpWords: ['écouter', 'parler', 'calmement', 'ensemble', 'comprendre', 'patience'],
  ),
  // Grade 8, Core French
  WritingPrompt(
    id: 'w8c1',
    grade: GradeLevel.eight,
    stream: FrenchStream.core,
    title: 'Une lettre d\u2019opinion',
    genre: 'Lettre d\u2019opinion',
    situation:
        'Écris une lettre au directeur de ton école pour donner ton opinion. Les élèves devraient-ils avoir plus de temps de récréation? Explique ton opinion.',
    minSentences: 5,
    targets: ['Donne ton opinion clairement', 'Appuie ton opinion avec deux raisons', 'Utilise le conditionnel une fois'],
    helpWords: ['selon moi', 'je crois que', 'parce que', 'de plus', 'en conclusion'],
  ),
  WritingPrompt(
    id: 'w8c2',
    grade: GradeLevel.eight,
    stream: FrenchStream.core,
    title: 'La biographie d\u2019un héros',
    genre: 'Biographie',
    situation:
        'Choisis une personne que tu admires et écris sa biographie. Parle de sa vie, de ce qu\u2019elle a fait et de pourquoi tu l\u2019admires.',
    minSentences: 5,
    targets: ['Utilise le passé composé trois fois', 'Utilise le plus-que-parfait une fois', 'Dis pourquoi tu admires cette personne'],
    helpWords: ['né', 'célèbre', 'aider', 'courageux', 'inspirer', 'réussir'],
  ),
  WritingPrompt(
    id: 'w8c3',
    grade: GradeLevel.eight,
    stream: FrenchStream.core,
    title: 'Mon journal de voyage',
    genre: 'Journal de voyage',
    situation:
        'Tu viens de visiter une nouvelle ville. Écris une page de ton journal de voyage pour raconter ce que tu as vu et ce que tu as aimé.',
    minSentences: 5,
    targets: ['Utilise le passé composé trois fois', 'Décris un lieu avec des adjectifs', 'Dis ce que tu as préféré'],
    helpWords: ['visiter', 'magnifique', 'découvrir', 'goûter', 'se promener', 'souvenir'],
  ),
  WritingPrompt(
    id: 'w8c4',
    grade: GradeLevel.eight,
    stream: FrenchStream.core,
    title: 'Un article de journal',
    genre: 'Article de nouvelles',
    situation:
        'Écris un court article de journal sur un événement à ton école, par exemple un tournoi de sport ou un spectacle. Dis qui, quoi, où et quand.',
    minSentences: 5,
    targets: ['Dis qui, quoi, où et quand', 'Utilise le passé composé', 'Écris des phrases claires et courtes'],
    helpWords: ['hier', 'les élèves', 'gagner', 'le public', 'applaudir', 'fier'],
  ),
  // Grade 8, French Immersion
  WritingPrompt(
    id: 'w8i1',
    grade: GradeLevel.eight,
    stream: FrenchStream.immersion,
    title: 'Les écrans, pour ou contre?',
    genre: 'Texte d\u2019opinion',
    situation:
        'Les jeunes passent-ils trop de temps devant les écrans? Écris un texte d\u2019opinion avec ton point de vue, des arguments et une conclusion.',
    minSentences: 6,
    targets: ['Présente ton opinion dès le début', 'Donne deux arguments avec des exemples', 'Termine par une conclusion'],
    helpWords: ['selon moi', 'd\u2019une part', 'd\u2019autre part', 'il est important de', 'en conclusion'],
  ),
  WritingPrompt(
    id: 'w8i2',
    grade: GradeLevel.eight,
    stream: FrenchStream.immersion,
    title: 'Le début d\u2019un mystère',
    genre: 'Histoire',
    situation:
        'Écris le début d\u2019une histoire mystérieuse. Un soir, ton personnage trouve une porte qu\u2019il n\u2019avait jamais vue. Que se passe-t-il?',
    minSentences: 6,
    targets: ['Utilise l\u2019imparfait pour le décor', 'Utilise le passé composé pour les actions', 'Crée du suspense avec soudain ou tout à coup'],
    helpWords: ['soudain', 'tout à coup', 'silencieux', 'curieux', 'sombre', 'bizarre'],
  ),
  WritingPrompt(
    id: 'w8i3',
    grade: GradeLevel.eight,
    stream: FrenchStream.immersion,
    title: 'Mon blogue sur les médias',
    genre: 'Blogue',
    situation:
        'Écris un billet de blogue sur les médias sociaux. Parle de ce que tu aimes, de ce qui t\u2019inquiète, et donne un conseil aux jeunes de ton âge.',
    minSentences: 6,
    targets: ['Utilise le conditionnel pour un conseil', 'Donne ton opinion avec des exemples', 'Utilise le présent et le passé composé'],
    helpWords: ['partager', 'prudence', 'en ligne', 'les amis', 'réfléchir', 'positif'],
  ),
  WritingPrompt(
    id: 'w8i4',
    grade: GradeLevel.eight,
    stream: FrenchStream.immersion,
    title: 'Une entrevue imaginée',
    genre: 'Entrevue',
    situation:
        'Imagine que tu interviews un athlète célèbre. Écris trois questions et ses réponses, puis un court paragraphe pour présenter cette personne.',
    minSentences: 6,
    targets: ['Écris trois questions complètes', 'Utilise le discours rapporté une fois', 'Présente la personne avec le passé composé'],
    helpWords: ['entraînement', 'défi', 'rêve', 'effort', 'champion', 'conseil'],
  ),
];
