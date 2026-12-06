# French Tutor build notes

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
