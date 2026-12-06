# French Tutor build notes

## v1.3.0 (2026-12-06): sessions, companion skills, party bosses, arcade theme, resume

Version 1.3.0, versionCode 6. Code commit 0422b0a on main.

### What shipped

- Every skill now runs as a session of exactly 10 exercises with a finish screen. Phrases, Verbes, and Dictée draw shuffled runs of 10 from the profile pool, cycling reshuffled copies for small pools and avoiding immediate repeats when the pool has at least two items. Progress reads as X sur 10. A finished run counts as a finished set; perfect means all 10 correct, and for Dictée all 10 clean. The finish screen shows the score over 10, Recommencer starts a fresh run, and a boss card appears there when a battle is ready.
- Lecture builds exactly 10 questions grouped by passage. The tapped passage starts the session, further passages fill the run to 10, and the last passage is trimmed. Each question is checked on its own with the passage card above it. Answers record immediately. A passage counts finished, and perfect only when its full question set was included and every included answer for it was correct. Vocab from session passages is marked introduced.
- Écriture runs 10 short rounds. Each round uses a shuffled checkable prompt with a rotating target. The boy writes two to three sentences. Session checks are target, capital start, end mark, and at least two sentences. Battle writing keeps the original three checks. A fully passed session round counts as a correct answer for battle capture with skill ecriture. A qualified round with target passed, at least two sentences, and changed text counts toward paragraph accomplishments without double counting battle credit.
- Vocabulaire keeps word list browsing. Réviser now starts a 10 question definition quiz. The pool prefers introduced and not known words, then introduced words, then all profile words. Each round shows four definitions. A correct pick marks the word known and counts for battle capture with skill vocabulaire. A wrong pick counts as incorrect for the run.
- Boss battles now use the earning skill. Practice answers record their skill. The shared answer path stores sprite_lastSkill for counting practice answers and stores sprite_battleEarningSkill when a correct counting answer reaches the battle threshold. Battle answers never set last skill or earning skill. A win clears earning skill. A loss keeps it. Battle rounds all draw from the earning skill when known. The skillOrder test seam still overrides sourcing. When no earning skill is known, the old six skill rotation remains as the migration fallback.
- Battle presentation now has pick, versus, fight, and result phases. The versus intro slides both sprites in, scales the VS badge in, shows boss tier and name, and names the earning skill when known. It auto advances after about 1.8 seconds. Passer and tapping the intro advance at once. Attack sequences run about 1.2 seconds, signature attacks about 1.5 seconds. The attacker lunges, the defender flashes and shakes, the arena shakes, damage rises, HP drains to the settled value, and Passer settles the round immediately. Next stays disabled while animating. The loser faints before the result screen. The winner hops on the result screen. Unlock celebrations still queue to the finish.
- Sprite art keeps the same 16 by 16 grids, designs, names, and rarities. The painter now supersamples each cell 3 by 3, smooths convex corners by shape, draws a bold near black outline, adds cel shading from the upper left, dark seams where palette colours meet, rim light in the sprite glow colour, bright glow cores with halos, and a rarity scaled aura pulse. Per sprite art is cached. Silhouettes keep the dark look with outline and smoothing. SpriteAnimState covers idle, attack, hurt, faint, and victory. Idle loops bob, breathing scale, blink, and aura pulse. Collection owned sprites, detail view, and unlock dialog use the new animation. Unlock uses victory then idle.
- The visual system is now a dark arcade theme in lib/theme.dart. Palette: background 0xFF0B0F1A, panel 0xFF161E33, panel alt 0xFF1E2A47, panel deep 0xFF10172A, neon cyan 0xFF37F2E2, neon blue 0xFF40C4FF, neon violet 0xFFB26BFF, gold 0xFFFFD23E, green 0xFF69F0AE, red 0xFFFF5252, orange 0xFFFF8A3D, text 0xFFF4F7FF, muted 0xFFB9C4DE, border 0xFF2E3D63. Rarity accents: Commun steel 0xFF9FB2CC, Rare neon blue 0xFF40C4FF, Épique violet 0xFFB26BFF, Légendaire gold 0xFFFFD23E. Home puts the companion front and centre with Points and Série propre meters, a prominent boss card, resume cards, and six game world skill cards with progress rings. Practice keeps exercise text on solid high contrast panels with large text, 48dp targets, session progress, companion reactions, skill and swap controls, and clear Dictée controls. Collection uses rarity glow cards, animated owned sprites, dark locked silhouettes with French hints, game meter stat bars, and the existing stats English toggle. The animated background is one shared RepaintBoundary widget with capped particles and static paint when animations are disabled.
- Auto save writes after answered exercises, points changes, unlocks, companion swaps, boss results, party changes, and snapshot boundaries. Session snapshots store skill, exercise ids or lecture question refs or writing targets, index, score, clean count, lecture results, and choice seed. Battle snapshots store boss tier and stats, earning skill, party ids and PV, active index, boss PV, rounds, streak, shield charges, pools, and cursors. Restore happens only at exercise or round boundaries. An unchecked exercise returns fresh. Finishing clears the session snapshot. Starting a new session replaces the saved one, and home asks before replacing a different skill session. Quitting a battle asks for confirmation, records no loss, keeps the battle available with the same earning skill, and clears the battle snapshot. Corrupt or stale snapshots clear and start fresh. Settings shows Progression enregistrée with lastSavedAt.
- Settings keeps grade, stream, and voice speed controls, shows the saved line, and adds Recommencer la progression. Restart clears earned sprites, points, clean streak, boss wins and tier, battle counters and earning skill, skill progress, known words, practice days, companion, snapshots, and accomplishments. It keeps profile setup, grade, stream, voice speed, and the stats English display preference. The confirm button stays disabled until the boy types RECOMMENCER. Cancel always leaves progress intact.

### Boss peg and party balance

- Peg selection ranks earned sprites by Puissance, which is Force plus Défense plus PV. The peg is the third strongest earned sprite. With fewer than three earned, the peg is the weakest earned. With none earned, nextBoss falls back to the weakest catalog Commun so it cannot crash.
- Boss derivation uses tier equals wins plus 1 and escalation equals 1.05 to the power tier minus 1. expectedDamagePerRound measures damage over 400 rounds at 14 correct per 20 with signature streak rules. Boss PV equals max(20, round(expectedDamagePerRound(peg.force) * 55 * escalation)). Party rounds equal 55 / 0.85. Target enemy damage equals pegHp * 3.0 / (0.3 * partyRounds), where pegHp is playerMaxHp(peg.pv). Boss attack equals max(4, round(targetEnemyDamage * 120 / (120 - peg.defense) * escalation)). Constants: pegReferenceRounds 55, pegPartyDamageRatio 0.85, pegPartyTakenFactor 3.0, bossEscalationPerTier 1.05.
- Party battles allow up to three sprites. The companion leads by default. The lead can change on the pick screen. Each party member keeps its own battle PV. A fainted sprite cannot re enter. The battle is lost only when every party member has fainted. Between settled rounds the boy can swap the active fighter. The active fighter stats drive damage, defense, and the skill button. Simulation swaps before a round when active PV ratio is under 25 percent to the strongest standing member, and after faint to the strongest standing member.
- Peg tuning compared taken factors 2.2, 2.5, 2.89, 3.2, 3.6, then 3.0 and 3.2 at tiers 1, 3, 5, and 8 across weak3, commons, commonRare, noLegend, and full collections. Factor 3.0 was chosen. At tier 1 with factor 3.0, top3 wins in weak3, commons, commonRare, noLegend, and full. Peg plus next two wins narrowly in commons with 40/366 party HP left, commonRare 40/507, noLegend 48/672, and full 77/861. Solo peg loses in all samples. Perfect top3 wins. Escalation bites: noLegend top3 wins tiers 1, 3, and 5, then loses tier 8 with 79 percent boss damage. Full top3 wins tiers 1 and 3, then loses tier 5 with 80 percent boss damage and tier 8 with 66 percent boss damage. Commons top3 wins tier 1 and loses tier 3 with 91 percent boss damage. Factor 3.2 was rejected as a bit harder. Factor 3.6 was rejected because full top3 loses tier 1.
- Picker verdicts stay solo simulations at 70 percent: Favori for a solo win, Combat égal when at least 35 percent of boss PV is removed before losing, else Désavantagé.

### Sprites, accomplishments, and skills

- The catalog now has 38 sprites and 38 accomplishments. Rarity counts are Commun 9, Rare 11, Épique 9, Légendaire 9. Existing accomplishments were left intact. New sprites: Chat des toits, Commun, boss_win_1, hint, 44/32/40. Sanglier de cendre, Rare, correct_400, shield, 62/60/58. Libellule de nuit, Rare, boss_tier_3, hint, 58/46/52. Hibou des archives, Rare, perfect_3_skills, hint, 56/52/54. Tigre de foudre, Épique, correct_500, walkthrough, 84/66/72. Golem de racine, Épique, boss_tier_5, mend, 78/88/80. Vipère de lune, Épique, correct_750, walkthrough, 82/70/74. Licorne de brume, Légendaire, days_14, walkthrough combo, 94/88/94. Dragon de cristal, Légendaire, correct_1000, walkthrough combo, 98/92/96. Reine des tempêtes, Légendaire, boss_tier_8, shield, 95/90/95. Sphinx des étoiles, Légendaire, perfect_6_skills, walkthrough combo, 93/94/97. Griffon de glace, Légendaire, days_30, mend, 96/86/93. The implemented new sprite spread is 1 Commun, 3 Rare, 3 Épique, 5 Légendaire.
- Skill names: extraAttempt is Deuxième chance in French and Second Chance in English. hint is Indice du gardien and Guardian Hint. shield is Bouclier d’ombre and Shadow Shield. walkthrough is Guide pas à pas and Step Guide. mend is Soin de la forêt and Forest Mend.
- Skill mapping by rarity. Commun: Loup d'ombre extraAttempt; Corbeau de nuit hint; Serpent d'épines extraAttempt; Champignon venin hint; Chouette du vide hint; Renard de braise extraAttempt; Chauve-souris lame extraAttempt; Crapaud des marais hint; Chat des toits hint. Rare: Loup de fer shield; Corbeau tempête hint; Chevalier maudit shield; Dragon de braise hint; Chouette spectre hint; Serpent de venin shield; Renard lame hint; Ours des cavernes shield; Sanglier de cendre shield; Libellule de nuit hint; Hibou des archives hint. Épique: Dragon tempête walkthrough; Alpha d'ombre mend; Chevalier d'obsidienne mend; Corbeau de guerre walkthrough; Serpent royal walkthrough; Dragon d'épines mend; Tigre de foudre walkthrough; Golem de racine mend; Vipère de lune walkthrough. Légendaire: Dragon du vide walkthrough combo; Roi des ombres walkthrough combo; Phénix noir mend; Cerf de minuit shield; Licorne de brume walkthrough combo; Dragon de cristal walkthrough combo; Reine des tempêtes shield; Sphinx des étoiles walkthrough combo; Griffon de glace mend.
- Points economy replaces per battle and per session skill limits. A clean answer is first try correct with no retry and no skill assistance on that exercise. Dictée clean for points means exact all words correct on first check. Écriture clean means fully passed on first submission. The bank earns 1 point at 3 clean in a row, a second point at 5, then the streak restarts at 0. No point is earned at 2. A wrong answer, a used retry, or a skill assisted answer breaks the streak. Shield and Mend do not assist answers, so later answers can still be clean. The bank persists in sprite_skillPoints and caps at 5. The streak persists in sprite_cleanStreak. Costs: Hint 1, Extra attempt 1, Shield 2, Mend 2, Walkthrough 3. Légendaire versions cost the same and do more: Hint gives two cues or removes two options, Extra attempt grants two charges, Shield blocks two hits, Mend restores 50 percent, and combo Walkthrough also arms one extra attempt. Extra attempt points are deducted on arming. An armed extra attempt expires unused if the round resolves correct, with no refund.
- Companion flow: SpriteService.companionSprite returns the stored companion while earned, else the strongest earned. setCompanion persists sprite_companion. Practice screens show CompanionBar with sprite reaction, skill button with cost, Points meter, Série propre meter, and swap button. Practice swap is allowed after an answer is checked and before advancing, or at session start before touch, assistance, or arming. It is blocked mid question. Battle swap is allowed after a round settles and is forced after active faint when party members remain. Shield and Mend companions in practice show the skill button disabled with Combat seulement.
- Walkthrough content is built in lib/skill_help.dart and redacts answers. Phrases walkthrough French begins: Cherche le sujet de la phrase. Le sujet dit de qui ou de quoi on parle. Cherche ensuite le verbe. Le verbe dit ce que le sujet fait ou ce qu’il est. Place le sujet et le verbe en premier, puis ajoute le reste des mots pour compléter l’idée. The rule line uses the focus explanation with the correct sentence redacted. The last step is: Relis ta phrase à voix haute. Elle doit sonner juste du début à la fin. Verbes walkthrough redacts the answer from hint text, including English hints that can contain the answer.

### Verification

- Local verification before push: flutter analyze reported no issues. Full flutter test passed 199 tests. Question banks were checked before commit with git diff --name-only -- lib/content and produced no output.
- CI for code commit 0422b0adec3d3ff33462ddcf250c26394f1463a1: Build APK run 47611696940 completed success. Deploy Web run 47611696954 completed success. Both workflows ran analyze and test successfully for that head.
- APK: ~/workspace/your_files/French-Writing-Tutor-v1.3.0.apk, 51,493,104 bytes, versionCode 6, versionName 1.3.0, package ca.jferron.frenchwritingtutor.french_writing_tutor. File SHA-256 d17988d97670a7947a97426922fa770867b1423aaf78063732373bd1bbf67074. Signer verification used apksigner from Android build tools 36.0.0 with JDK 17 on PATH. New APK verifies with APK Signature Scheme v2. Signer certificate SHA-256 is 956fdaa433992100d9666a94e1babf88d9670babcf1ba8d73111120de145e776. The v1.2.0 APK at ~/workspace/your_files/French-Writing-Tutor-v1.2.0.apk verifies with the same certificate SHA-256, same DN CN=Justin Ferron, OU=Family, O=Family, L=Carleton Place, ST=Ontario, C=CA, same RSA 2048 key.
- Web: https://jferron2010.github.io/jeremiahsfrenchtutor/ fetched with service status 200, though the Flutter shell has no extractable text. Deploy Web run 47611696954 deployed the Pages artifact for head 0422b0a. The deployed artifact main.dart.js is 2,954,535 bytes and contains sur 10, Continuer le combat, Recommencer la progression, and Combattre.
- Tests added or updated cover run builder cycles, 10 exercise sessions, earning skill capture and migration, battle sourcing, versus intro and skip settling, party faint and swap rules, peg simulations, points earning and spending, companion swap limits, skill effects, walkthrough answer absence, sprite art rendering in animation states, small phone screens at 360 by 640, snapshot resume for phrases, lecture, and battle, boundary restore, corrupt snapshot fallback, restart guard, and fresh start after restart.

### Still unverified on a real phone

- Install over v1.2.0 on Jeremiah phone and confirm saves carry forward.
- Battle feel: versus timing, attack and faint readability, party swap feel, damage number size, and whether Passer is easy to reach.
- Practice feel: companion swap timing, skill button clarity, points and streak meters, Dictée TTS with real French voice data, and on screen keyboard behaviour.
- Resume feel: close the app mid session and mid battle, reopen, and confirm Continuer and Continuer le combat restore at the next exercise or round.

## v1.2.0 (2026-12-05) — boss battles

Version 1.2.0, versionCode 5. Commit 8eb9726 on main.

### What shipped

- Boss battles: after every 10 correct answers a boss battle
  opens, offered at the next question boundary in every practice
  screen and from a battle card on the collection screen. The
  boy picks an earned sprite (default strongest, choice
  remembered) and fights one of 10 original boss sprites, then
  the final boss repeats with gentle scaling (HP plus 7 percent
  and attack plus 4 per win).
- Combat: one battle question per round, rotating across all six
  skills (phrases, verbes, dictée, lecture, vocabulaire,
  écriture) with the same answer mechanics and feedback as
  normal practice. Correct answers attack for damage from Force,
  with the signature move adding bonus damage on every third
  correct answer in a row. Wrong answers let the boss attack,
  reduced by Défense. Battle HP comes from the PV stat times 3.
- Balance, derived from the real stat ranges and verified by
  simulation tests at 70 percent accuracy: Boss 1 (60 HP, attack
  12) falls to any Commun sprite; Boss 5 (230 HP, attack 38)
  outlasts every Commun but falls to a mid Rare; Boss 7 (360 HP,
  attack 54) needs an Épique; Boss 10 (600 HP, attack 74) needs
  a tank Épique (Chevalier d'obsidienne) or a Légendaire.
- Rewards: wins tracked and shown on the collection screen; each
  win grants 5 progress credit toward the total correct
  milestones through the existing unlock logic. Defeat takes
  nothing away; a retry opens after 5 more correct answers.
  Battle answers record as real practice but never feed the next
  battle trigger. Writing rounds ask for one sentence meeting a
  checkable prompt target plus capital and end mark, checked
  with the existing target checks. Vocabulary rounds ask for the
  right definition from four choices and mark the word known on
  a correct pick.
- Storage: new sprite_battle keys with defaulted getters, so
  v1.1.0 saves load unchanged and the first battle needs 10
  fresh correct answers. French UI throughout; sprite picker
  stats follow the existing stats page translate toggle.
- Tests: 146 passing (100 existing plus 46 new: combat math,
  signature triggering, boss scaling thresholds, trigger
  counting, win and lose outcomes, save migration, boss art, no
  dash rule, writing round checks, and widget tests for every
  skill round, victory, defeat, and the collection entry point).
  Analyze clean.

### Still unverified on a real phone

- Battle feel: lunge and flash timing, damage number readability
  on a small screen, dictation rounds with real French voice
  data, and whether 10 correct answers between battles feels
  right to Jeremiah.

## v1.1.0 (2026-12-02) — collectible sprite gamification

Version 1.1.0, versionCode 4. Commits 1f3a5b6 (sprites) and 6bcd7b3
(stats pages and English toggle) on main.

### What shipped

- 26 original pixel sprites (16x16 grids drawn with CustomPaint, no
  image assets, fully offline). Theme: shadow forest beasts and dark
  magic creatures, edgy teenage boy direction: angular silhouettes,
  dark palettes with electric accents, glowing slit eyes, fangs,
  armor, horns, crowns; Légendaire sprites get a pixel glow halo.
  Rarity spread: Commun 8, Rare 8, Épique 6, Légendaire 4.
- Each sprite unlocks from one accomplishment (26 total). Stats are
  tracked in SharedPreferences under `sprite_` keys; existing
  progress keys and the Slow/Normal voice setting are untouched.
  Counters only grow: missing a day never takes anything away, and
  practice days count distinct days ever.
- Retroactive grants on first launch of v1.1.0: existing progress is
  seeded into sprite stats (correct answers from phrase, verb, and
  reading totals; finished and perfect sets; known words; practice
  days from the stored streak; reading and paragraph credit as lower
  bounds). Earned sprites are granted once and shown in a one time
  French summary ("Bonne nouvelle !") leading to the collection.
  Streak runs cannot be derived from old data and start counting at
  v1.1.0.
- Screens, all gamification text in simple French: home tile
  "Mes sprites : X sur 26" with the most recent unlock preview;
  collection grid (owned in color with name and rarity, locked as
  silhouettes with the French accomplishment hint); unlock dialog
  "Nouveau sprite !" queued after exercise feedback, one at a time;
  locked tap dialog "Sprite secret".
- Stats page (sprite detail): large animated sprite (gentle bob and
  glow pulse), French name, rarity, Force/Défense/PV bars with
  numbers (1 to 100), a Puissance total, the signature move
  ("Attaque spéciale") with a French description, then the earning
  accomplishment and the date earned. Stat totals ascend by rarity
  (average totals: Commun 114, Rare 166, Épique 228, Légendaire 280);
  distribution varies per sprite (tanks lean Défense/PV, strikers
  lean Force). Locked sprites hide stats and move.
- English toggle on the stats page only: "Translate to English" /
  "Traduire en français" button. English mode switches stat labels
  (Strength/Defense/HP), rarity labels (Common/Rare/Epic/Legendary),
  section labels, sprite and move names and descriptions,
  accomplishment text, and the earned date. The choice persists in
  SharedPreferences (`sprite_statsEnglish`), default French. The
  collection screen and unlock dialogs stay French.
- Paragraph counting cannot be farmed: a paragraph counts only when
  it meets the prompt minimum and its normalized text hash differs
  from the last counted text for that prompt.

### Accomplishments and sprites (final list)

Commun:
- first_correct: Loup d'ombre — first correct answer
- first_dictation: Corbeau de nuit — a dictation sentence with no wrong words
- first_sentence_set: Serpent d'épines — finish a sentence building set
- first_paragraph: Champignon venin — write a complete paragraph
- first_reading: Chouette du vide — finish a reading passage
- correct_10: Renard de braise — 10 correct answers total
- run_3: Chauve-souris lame — 3 correct in a row
- vocab_3: Crapaud des marais — know 3 vocabulary words

Rare:
- correct_50: Loup de fer — 50 correct total
- run_5: Corbeau tempête — 5 in a row
- perfect_dictation_set: Chevalier maudit — a perfect dictation set
- paragraphs_3: Dragon de braise — write 3 paragraphs
- reading_all: Chouette spectre — finish every passage in the current profile
- vocab_8: Serpent de venin — know 8 vocabulary words
- perfect_verb_set: Renard lame — a perfect conjugation set
- days_3: Ours des cavernes — practice on 3 different days

Épique:
- correct_150: Dragon tempête — 150 correct total
- run_10: Alpha d'ombre — 10 in a row
- paragraphs_5: Chevalier d'obsidienne — write 5 paragraphs
- reading_perfect: Corbeau de guerre — finish a passage with no error
- vocab_all: Serpent royal — know every word in the current profile
- perfect_sentence_set: Dragon d'épines — a perfect sentence building set

Légendaire:
- correct_300: Dragon du vide — 300 correct total
- complete_level: Roi des ombres — finish every set, every writing prompt, and every passage in the current profile
- perfect_dictation_3: Phénix noir — perfect dictation on 3 different sets
- days_10: Cerf de minuit — practice on 10 different days

Adaptations from the brief target list, driven by real content
(per profile: 8 sentences, 8 verbs, 6 dictations, 4 writing prompts,
2 reading passages, 10 to 12 words): reading_all means every passage
in the current profile (2 passages, so "3 passages" became
reading_all at Rare plus reading_perfect at Épique); vocabulary
thresholds are 3, 8, and all profile words (10/25/42 are not
reachable inside one profile); complete_level is scoped to the
current profile because a grade 8 student cannot see grade 7 sets.

### Sprite stats and moves

Force / Défense / PV (Puissance total), move name:

- Loup d'ombre (Commun): 48/30/42 (120), Griffe d'ombre
- Corbeau de nuit (Commun): 38/28/36 (102), Bec de nuit
- Serpent d'épines (Commun): 42/34/40 (116), Morsure d'épines
- Champignon venin (Commun): 30/44/48 (122), Nuage de spores
- Chouette du vide (Commun): 40/32/38 (110), Regard du vide
- Renard de braise (Commun): 46/30/40 (116), Queue de braise
- Chauve-souris lame (Commun): 44/26/34 (104), Aile lame
- Crapaud des marais (Commun): 34/40/50 (124), Langue du marais
- Loup de fer (Rare): 62/58/55 (175), Mâchoire de fer
- Corbeau tempête (Rare): 58/44/50 (152), Tempête de nuit
- Chevalier maudit (Rare): 60/66/58 (184), Lame maudite
- Dragon de braise (Rare): 66/48/56 (170), Souffle de braise
- Chouette spectre (Rare): 56/46/48 (150), Vol spectral
- Serpent de venin (Rare): 60/42/50 (152), Venin acide
- Renard lame (Rare): 64/44/48 (156), Bond tranchant
- Ours des cavernes (Rare): 58/62/68 (188), Coup de patte
- Dragon tempête (Épique): 82/64/72 (218), Foudre de tempête
- Alpha d'ombre (Épique): 86/68/74 (228), Hurlement alpha
- Chevalier d'obsidienne (Épique): 80/88/78 (246), Mur d'obsidienne
- Corbeau de guerre (Épique): 84/62/70 (216), Pluie de plumes
- Serpent royal (Épique): 82/70/76 (228), Couronne de venin
- Dragon d'épines (Épique): 84/72/74 (230), Forêt d'épines
- Dragon du vide (Légendaire): 98/90/95 (283), Souffle du vide
- Roi des ombres (Légendaire): 95/96/98 (289), Ordre des ombres
- Phénix noir (Légendaire): 96/84/92 (272), Flamme noire
- Cerf de minuit (Légendaire): 92/88/96 (276), Bois de minuit

### Verification

- Tests: 70 before, 100 after, all passing. New coverage: catalog
  shape and palette validity, accomplishment to sprite bijection,
  rarity counts, stats in range with ascending rarity averages,
  English content present, evaluation thresholds, no double grants,
  retroactive seeding, distinct day counting, paragraph anti-farm,
  unlock dialog, collection states, stats page in both languages,
  toggle persistence, locked sprites hide stats.
- flutter analyze: no issues.
- CI: Build APK run 47020374495 success, Deploy Web run 47020374407
  success (head 6bcd7b3).
- APK: ~/workspace/your_files/French-Writing-Tutor-v1.1.0.apk,
  50,493,148 bytes, versionCode 4, versionName 1.1.0. apksigner
  SHA-256 956fdaa433992100d9666a94e1babf88d9670babcf1ba8d73111120de145e776,
  matches the permanent release key.
- Web: index 200 at https://jferron2010.github.io/jeremiahsfrenchtutor/;
  live main.dart.js md5 b5a53c918938aee6d2ff6a257ac5d711 matches the
  local release build; bundle contains "Nouveau sprite",
  "Translate to English", and "Griffe d'ombre".
- Chromium drive from a local copy (phone viewport, semantics taps):
  setup, home tile at 0 sur 26, verb unlock dialog for Loup d'ombre,
  run of 3 unlock for Chauve-souris lame, collection with owned color
  sprites and locked silhouettes with French hints, stats page in
  French and English, locked sprite dialog. No console errors.
  Screenshots in screenshots-v110/ (v110-home, v110-unlock,
  v110-unlock-run, v110-collection, v110-collection-2, v110-detail,
  v110-detail-en, v110-locked). The dictation unlock could not be
  driven because headless Chromium would not start Flutter text
  editing through the semantics tree; that path is covered by unit
  and widget tests.
- Art review: the set reads edgy (dark angular heads, glowing slit
  eyes, fangs, armor, crowns, halos), not cute. Detached sparkle
  pixels on Dragon du vide, Dragon tempête, and Cerf de minuit were
  connected to the body so silhouettes stay clean.

### Not verified

- Real phone install (Family Link unknown sources step still applies).
- Real TTS audio quality and French voice data on device.
- Rendering from the live github.io origin in a browser (exact build
  driven from a local copy; live assets verified by md5).
