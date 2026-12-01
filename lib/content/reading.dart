// Reading comprehension passages.
// Curriculum grounding: Ontario FSL, Core French 2013, strand C (Reading)
// and strand D (Writing), and French Immersion 2001.
// Grade 7 Core: short simple texts, friendship and holidays.
// Grade 7 Immersion: longer texts, festivals and sport, richer vocabulary.
// Grade 8 Core: news article and blog, opinion and information.
// Grade 8 Immersion: travel journal and argumentative text, longer and
// more complex, with reported speech and connectors.

import '../models.dart';

const List<ReadingPassage> readingPassages = [
  // Grade 7, Core French
  ReadingPassage(
    id: 'r7c1',
    grade: GradeLevel.seven,
    stream: FrenchStream.core,
    title: 'Mon meilleur ami',
    kind: 'Texte descriptif',
    text: "Mon meilleur ami s'appelle Lucas. Il a douze ans et il habite dans ma rue. Nous allons à la même école et nous sommes dans la même classe. Lucas est gentil et drôle. Il aime le soccer et la musique. Chaque jour, après l'école, nous jouons au soccer dans le parc. Le samedi, nous allons à la bibliothèque pour choisir des livres. Lucas est fidèle. Quand je suis triste, il m'écoute et il me fait rire. L'amitié, c'est très important pour moi.",
    mcQuestions: [
      McQuestion(
        question: 'Quel âge a Lucas?',
        options: ['Onze ans', 'Douze ans', 'Treize ans', 'Dix ans'],
        answerIndex: 1,
        explanationEnglish: 'Lucas is twelve. The text says, Il a douze ans.',
      ),
      McQuestion(
        question: 'Où jouent les deux amis après l\u2019école?',
        options: ['À la maison', 'Dans le parc', 'À la piscine', 'Au cinéma'],
        answerIndex: 1,
        explanationEnglish: 'They play in the park after school. The text says, nous jouons au soccer dans le parc.',
      ),
      McQuestion(
        question: 'Que font-ils le samedi?',
        options: ['Ils jouent au hockey', 'Ils vont à la bibliothèque', 'Ils regardent la télévision', 'Ils font du vélo'],
        answerIndex: 1,
        explanationEnglish: 'On Saturday they go to the library to choose books.',
      ),
    ],
    shortQuestions: [
      ShortQuestion(
        question: 'Décris Lucas en deux mots du texte.',
        keywords: ['gentil', 'drôle', 'fidèle'],
        explanationEnglish: 'The text calls Lucas gentil, drôle, and fidèle. Any two of those words are right.',
      ),
      ShortQuestion(
        question: 'Que fait Lucas quand son ami est triste?',
        keywords: ['écoute', 'rire', 'écouter'],
        explanationEnglish: 'When his friend is sad, Lucas listens and makes him laugh. The text says, il m’écoute et il me fait rire.',
      ),
    ],
    vocabIds: ['v_amitie', 'v_fidele', 'v_partager', 'v_rire'],
  ),
  ReadingPassage(
    id: 'r7c2',
    grade: GradeLevel.seven,
    stream: FrenchStream.core,
    title: 'Mes vacances à la plage',
    kind: 'Récit',
    text: "L'été dernier, je suis allé à la plage avec ma famille. Nous avons pris l'autobus très tôt le matin. Le soleil brillait et le ciel était bleu. J'ai nagé dans les vagues et j'ai construit un château de sable. Ma sœur a trouvé un beau coquillage sur la plage. Le soir, nous avons mangé une glace et nous avons regardé le coucher du soleil. C'était une journée magnifique.",
    mcQuestions: [
      McQuestion(
        question: 'Comment la famille est-elle allée à la plage?',
        options: ['En voiture', 'En autobus', 'À pied', 'En train'],
        answerIndex: 1,
        explanationEnglish: 'They took the bus very early in the morning.',
      ),
      McQuestion(
        question: 'Qu\u2019a trouvé la sœur sur la plage?',
        options: ['Un coquillage', 'Un poisson', 'Un ballon', 'Un livre'],
        answerIndex: 0,
        explanationEnglish: 'His sister found a beautiful shell on the beach.',
      ),
      McQuestion(
        question: 'Qu\u2019ont-ils mangé le soir?',
        options: ['Une pizza', 'Un sandwich', 'Une glace', 'Un gâteau'],
        answerIndex: 2,
        explanationEnglish: 'In the evening they ate an ice cream and watched the sunset.',
      ),
    ],
    shortQuestions: [
      ShortQuestion(
        question: 'Qu\u2019a fait le narrateur dans les vagues?',
        keywords: ['nagé', 'nager'],
        explanationEnglish: 'He swam in the waves. The text says, J’ai nagé dans les vagues.',
      ),
      ShortQuestion(
        question: 'Comment était la journée, selon le texte?',
        keywords: ['magnifique', 'belle', 'super'],
        explanationEnglish: 'The day was magnificent. The last sentence says, C’était une journée magnifique.',
      ),
    ],
    vocabIds: ['v_plage', 'v_baigner', 'v_sable', 'v_coquillage'],
  ),
  // Grade 7, French Immersion
  ReadingPassage(
    id: 'r7i1',
    grade: GradeLevel.seven,
    stream: FrenchStream.immersion,
    title: 'Le festival de la musique',
    kind: 'Texte descriptif',
    text: "Chaque année, au mois de juillet, notre ville organise un grand festival de musique. Des musiciens de partout au Canada viennent jouer sur la scène principale. L'an dernier, j'y suis allé avec mes amis. D'abord, nous avons écouté un groupe de rock. Ensuite, nous avons visité les kiosques de nourriture et nous avons goûté des plats de différents pays. La foule était joyeuse et tout le monde dansait. Le soir, le ciel s'est rempli de lumières pendant le concert final. C'était le plus beau festival de l'été.",
    mcQuestions: [
      McQuestion(
        question: 'Quand a lieu le festival?',
        options: ['Au mois de juin', 'Au mois de juillet', 'Au mois d\u2019août', 'Au mois de septembre'],
        answerIndex: 1,
        explanationEnglish: 'The festival takes place in July.',
      ),
      McQuestion(
        question: 'Qu\u2019ont-ils fait après le concert de rock?',
        options: ['Ils sont rentrés à la maison', 'Ils ont visité les kiosques de nourriture', 'Ils ont joué au soccer', 'Ils ont regardé un film'],
        answerIndex: 1,
        explanationEnglish: 'After the rock concert they visited the food stalls and tasted dishes from different countries.',
      ),
      McQuestion(
        question: 'Comment était la foule?',
        options: ['Triste', 'Fatiguée', 'Joyeuse', 'Silencieuse'],
        answerIndex: 2,
        explanationEnglish: 'The crowd was joyful and everyone was dancing.',
      ),
    ],
    shortQuestions: [
      ShortQuestion(
        question: 'D\u2019où viennent les musiciens du festival?',
        keywords: ['canada', 'partout'],
        explanationEnglish: 'The musicians come from all over Canada. The text says, de partout au Canada.',
      ),
      ShortQuestion(
        question: 'Qu\u2019est-ce qui a rempli le ciel le soir?',
        keywords: ['lumières', 'lumière'],
        explanationEnglish: 'The sky filled with lights during the final concert.',
      ),
    ],
    vocabIds: ['v_festival', 'v_foule', 'v_kiosque', 'v_animer'],
  ),
  ReadingPassage(
    id: 'r7i2',
    grade: GradeLevel.seven,
    stream: FrenchStream.immersion,
    title: 'Le match de hockey',
    kind: 'Récit',
    text: "Samedi dernier, notre équipe de hockey jouait la finale du tournoi. Il pleuvait dehors, mais la patinoire était pleine de supporters. Au premier tiers, nous perdions par deux buts. Pendant la pause, notre entraîneur nous a dit de ne pas abandonner. Au troisième tiers, j'ai marqué un but magnifique. Puis, à trente secondes de la fin, notre gardien a arrêté la rondelle. Nous avons gagné en prolongation. Tout le monde criait de joie.",
    mcQuestions: [
      McQuestion(
        question: 'Quel match jouait l\u2019équipe samedi dernier?',
        options: ['Un match amical', 'La finale du tournoi', 'Un entraînement', 'Un match de soccer'],
        answerIndex: 1,
        explanationEnglish: 'The team was playing the tournament final.',
      ),
      McQuestion(
        question: 'Que faisait le narrateur quand il a marqué?',
        options: ['Il gardait le but', 'Il a marqué un but', 'Il regardait le match', 'Il parlait à l\u2019entraîneur'],
        answerIndex: 1,
        explanationEnglish: 'He scored a beautiful goal in the third period.',
      ),
      McQuestion(
        question: 'Comment l\u2019équipe a-t-elle gagné?',
        options: ['Aux tirs de barrage', 'En prolongation', 'Par forfait', 'Au premier tiers'],
        answerIndex: 1,
        explanationEnglish: 'They won in overtime, after the goalie stopped the puck.',
      ),
    ],
    shortQuestions: [
      ShortQuestion(
        question: 'Qu\u2019a dit l\u2019entraîneur pendant la pause?',
        keywords: ['abandonner', 'pas abandonner', 'ne pas abandonner'],
        explanationEnglish: 'The coach told them not to give up. The text says, ne pas abandonner.',
      ),
      ShortQuestion(
        question: 'Qui a arrêté la rondelle à la fin du match?',
        keywords: ['gardien'],
        explanationEnglish: 'The goalie stopped the puck thirty seconds from the end.',
      ),
    ],
    vocabIds: ['v_rondelle', 'v_gardien', 'v_marquer', 'v_prolongation'],
  ),
  // Grade 8, Core French
  ReadingPassage(
    id: 'r8c1',
    grade: GradeLevel.eight,
    stream: FrenchStream.core,
    title: 'Le tournoi de soccer',
    kind: 'Article de nouvelles',
    text: "Hier, le tournoi de soccer de notre école s'est terminé par une belle victoire. L'équipe des Aigles a gagné la finale contre l'équipe des Lions par trois buts à deux. Le match a eu lieu sur le terrain de l'école devant plus de deux cents supporters. L'arbitre a sifflé le début du match à dix heures. À la mi-temps, le pointage était égal. Puis, en deuxième demie, Sarah a marqué deux buts pour son équipe. Les supporters ont applaudi très fort. Le directeur a remis le trophée à la capitaine de l'équipe. Les Aigles participeront au tournoi régional le mois prochain.",
    mcQuestions: [
      McQuestion(
        question: 'Quel était le pointage final du match?',
        options: ['Deux à un', 'Trois à deux', 'Quatre à trois', 'Un à zéro'],
        answerIndex: 1,
        explanationEnglish: 'The final score was three goals to two for the Eagles.',
      ),
      McQuestion(
        question: 'Qui a marqué deux buts en deuxième demie?',
        options: ['Le directeur', 'L\u2019arbitre', 'Sarah', 'La capitaine'],
        answerIndex: 2,
        explanationEnglish: 'Sarah scored two goals in the second half.',
      ),
      McQuestion(
        question: 'Que va faire l\u2019équipe le mois prochain?',
        options: ['Jouer un match amical', 'Participer au tournoi régional', 'Prendre des vacances', 'Changer d\u2019entraîneur'],
        answerIndex: 1,
        explanationEnglish: 'Next month the team will play in the regional tournament.',
      ),
    ],
    shortQuestions: [
      ShortQuestion(
        question: 'Devant combien de supporters le match a-t-il eu lieu?',
        keywords: ['deux cents', '200'],
        explanationEnglish: 'More than two hundred supporters watched the match.',
      ),
      ShortQuestion(
        question: 'Qui a remis le trophée à la capitaine?',
        keywords: ['directeur'],
        explanationEnglish: 'The principal gave the trophy to the captain.',
      ),
    ],
    vocabIds: ['v_tournoi', 'v_arbitre', 'v_supporter', 'v_victoire'],
  ),
  ReadingPassage(
    id: 'r8c2',
    grade: GradeLevel.eight,
    stream: FrenchStream.core,
    title: 'Mon blogue, les réseaux sociaux',
    kind: 'Blogue',
    text: "Bonjour à tous, bienvenue sur mon blogue. Aujourd'hui, je veux parler des réseaux sociaux. J'aime beaucoup partager des photos avec mes amis et leur envoyer des messages. C'est une bonne façon de rester en contact. Mais il faut aussi faire attention. Il ne faut jamais publier son adresse ou son mot de passe. Il faut réfléchir avant de publier une photo. Si tu n'es pas certain, demande à un adulte. Moi, j'essaie de passer moins d'une heure par jour sur mon téléphone. Et toi, combien de temps passes-tu en ligne chaque jour?",
    mcQuestions: [
      McQuestion(
        question: 'Qu\u2019aime l\u2019auteur sur les réseaux sociaux?',
        options: ['Jouer à des jeux', 'Partager des photos avec ses amis', 'Regarder des films', 'Acheter des vêtements'],
        answerIndex: 1,
        explanationEnglish: 'The author likes sharing photos with friends.',
      ),
      McQuestion(
        question: 'Que ne faut-il jamais publier?',
        options: ['Une photo de vacances', 'Son adresse ou son mot de passe', 'Un message à un ami', 'Une blague'],
        answerIndex: 1,
        explanationEnglish: 'You must never publish your address or your password.',
      ),
      McQuestion(
        question: 'Combien de temps l\u2019auteur essaie-t-il de passer par jour sur son téléphone?',
        options: ['Deux heures', 'Trois heures', 'Moins d\u2019une heure', 'Toute la journée'],
        answerIndex: 2,
        explanationEnglish: 'The author tries to spend less than one hour a day on the phone.',
      ),
    ],
    shortQuestions: [
      ShortQuestion(
        question: 'Que faut-il faire avant de publier une photo?',
        keywords: ['réfléchir', 'penser'],
        explanationEnglish: 'Think before you publish a photo. The text says, Il faut réfléchir avant de publier une photo.',
      ),
      ShortQuestion(
        question: 'À qui faut-il demander si on n\u2019est pas certain?',
        keywords: ['adulte'],
        explanationEnglish: 'If you are not sure, ask an adult.',
      ),
    ],
    vocabIds: ['v_reseau', 'v_publier', 'v_motdepasse', 'v_reflechir'],
  ),
  // Grade 8, French Immersion
  ReadingPassage(
    id: 'r8i1',
    grade: GradeLevel.eight,
    stream: FrenchStream.immersion,
    title: 'Journal de voyage à Québec',
    kind: 'Journal de voyage',
    text: "Jour un, Québec. Nous sommes arrivés en train ce matin et nous avons marché jusqu'à notre hôtel dans le Vieux-Québec. Les rues sont étroites et les maisons sont très vieilles, mais elles sont magnifiques. Cet après-midi, nous avons visité la Citadelle et nous avons regardé le fleuve Saint-Laurent depuis la terrasse. Le guide nous a dit que la ville avait été fondée en 1608. Ce soir, nous avons mangé dans un petit restaurant et j'ai goûté à la poutine pour la première fois. Demain, nous allons prendre le traversier pour visiter l'autre rive. Je suis très content de ce voyage.",
    mcQuestions: [
      McQuestion(
        question: 'Comment la famille est-elle arrivée à Québec?',
        options: ['En autobus', 'En voiture', 'En train', 'En avion'],
        answerIndex: 2,
        explanationEnglish: 'The family arrived in Quebec by train.',
      ),
      McQuestion(
        question: 'En quelle année la ville a-t-elle été fondée, selon le guide?',
        options: ['1508', '1608', '1708', '1808'],
        answerIndex: 1,
        explanationEnglish: 'The guide said the city was founded in 1608.',
      ),
      McQuestion(
        question: 'Qu\u2019ont-ils fait le soir?',
        options: ['Ils ont visité un musée', 'Ils ont mangé au restaurant', 'Ils ont fait du magasinage', 'Ils sont rentrés à l\u2019hôtel'],
        answerIndex: 1,
        explanationEnglish: 'In the evening they ate in a small restaurant.',
      ),
    ],
    shortQuestions: [
      ShortQuestion(
        question: 'Qu\u2019ont-ils regardé depuis la terrasse?',
        keywords: ['fleuve', 'saint-laurent', 'saint laurent'],
        explanationEnglish: 'From the terrace they looked at the Saint Lawrence River.',
      ),
      ShortQuestion(
        question: 'Que vont-ils faire demain?',
        keywords: ['traversier', 'autre rive'],
        explanationEnglish: 'Tomorrow they will take the ferry to the other shore.',
      ),
    ],
    vocabIds: ['v_vieuxquebec', 'v_citadelle', 'v_terrasse', 'v_fleuve'],
  ),
  ReadingPassage(
    id: 'r8i2',
    grade: GradeLevel.eight,
    stream: FrenchStream.immersion,
    title: 'Les écrans et les jeunes',
    kind: 'Texte d\u2019opinion',
    text: "Aujourd'hui, presque tous les jeunes ont un téléphone ou une tablette. Les écrans sont partout, à l'école et à la maison. D'une part, ils sont utiles. On peut chercher des informations, parler avec ses amis et apprendre de nouvelles choses. D'autre part, ils peuvent devenir un problème. Quand on passe trop de temps devant un écran, on dort moins bien et on a plus de difficulté à se concentrer. Les devoirs prennent plus de temps et on bouge moins. Selon moi, il faut trouver un équilibre. Les écrans ne sont pas mauvais en eux-mêmes, mais il faut apprendre à les utiliser avec prudence. Une heure ou deux par jour, c'est assez. Après, il vaut mieux sortir, lire ou jouer dehors.",
    mcQuestions: [
      McQuestion(
        question: 'Selon le texte, quel est un avantage des écrans?',
        options: ['On dort mieux', 'On peut apprendre de nouvelles choses', 'On bouge plus', 'On fait ses devoirs plus vite'],
        answerIndex: 1,
        explanationEnglish: 'Screens are useful because you can learn new things.',
      ),
      McQuestion(
        question: 'Quel problème le texte mentionne-t-il?',
        options: ['On mange moins bien', 'On a plus de difficulté à se concentrer', 'On parle moins français', 'On dépense trop d\u2019argent'],
        answerIndex: 1,
        explanationEnglish: 'Too much screen time makes it harder to concentrate.',
      ),
      McQuestion(
        question: 'Quelle est l\u2019opinion de l\u2019auteur?',
        options: ['Il faut interdire tous les écrans', 'Il faut trouver un équilibre', 'Les écrans ne servent à rien', 'Les jeunes devraient passer plus de temps en ligne'],
        answerIndex: 1,
        explanationEnglish: 'The author thinks we must find a balance.',
      ),
    ],
    shortQuestions: [
      ShortQuestion(
        question: 'Combien de temps par jour l\u2019auteur trouve-t-il assez?',
        keywords: ['heure ou deux', 'une heure', 'deux heures'],
        explanationEnglish: 'One or two hours a day is enough, says the author.',
      ),
      ShortQuestion(
        question: 'Que vaut-il mieux faire après le temps d\u2019écran?',
        keywords: ['sortir', 'lire', 'jouer'],
        explanationEnglish: 'After screen time, it is better to go out, read, or play outside.',
      ),
    ],
    vocabIds: ['v_ecran', 'v_concentration', 'v_equilibre', 'v_prudence'],
  ),
];
