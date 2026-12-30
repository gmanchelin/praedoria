# Praedoria — instructions pour Claude

## Le projet

Praedoria est un jeu de cartes solo (TCG avec deckbuilding) très narratif, développé sous Godot.
Des peuples d'animaux anthropomorphes s'affrontent sur le continent de Praedoria. Chaque bataille impose
ses propres conditions de victoire, différentes pour chaque allégeance, selon le scénario.

**Objectif actuel : le POC.** Un seul match jouable : le Peuple du Grand-Étang, des batraciens (joueur),
contre le Peuple des Prédateurs Aériens, des oiseaux (IA), sur le terrain Marécage, scénario « L'invasion du Grand-Étang ». Pas de narration, pas d'art, pas de son.
La seule question du POC : un match avec objectifs asymétriques est-il fun ?

## Sources de vérité

- `docs/GDD.md` : toutes les règles du jeu (plateau, tour, combat, objectifs, commandants, terrain…).
- `data/` : les cartes (CSV exportés du tableau des decks).
- `docs/TICKETS.md` : le découpage du POC, à traiter dans l'ordre.

Si une règle est absente ou ambiguë dans le GDD : **ne pas inventer**. Écrire la question, proposer une
option par défaut, et attendre la validation avant de coder la règle.

## Stack

- Godot 4 (version exacte : voir `project.godot`), **GDScript typé statiquement** partout.
- Tests : GUT 9.7.1, dans `tests/`. Aucune version de GUT ne vise encore Godot 4.8 : la 9.7.1
  (branche `godot_4_7`) fonctionne. À mettre à jour quand une version pour 4.8 sortira.
- Lancer les tests en ligne de commande, depuis la racine du projet :
  `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`
  Code de sortie 0 si tous les tests passent, 1 sinon. Le message « GUT 0.0.0 is now available »
  en fin de sortie est un faux positif de la vérification de mise à jour : l'ignorer.
- Lancer le jeu : `godot --path .`. Il s'ouvre sur l'écran titre (T31) : Nouvelle partie (contre
  l'IA ; depuis T44, elle fait choisir le combat : l'invasion du Grand-Étang, le match du POC contre les
  Oiseaux, ou l'une des deux escarmouches contre les bandits ; puis l'avant-combat ; T50 : le bouton Équipement y prépare les héros), À deux joueurs (le
  match du POC), Réglages (volumes, plein écran) et Quitter ; le menu (Échap) y ramène. Le jeu s'ouvre dans une fenêtre de
  1280×720, centrée ; F11 ou le menu (Échap) passe en plein écran. À deux sur le même écran :
  `godot --path . -- --deux-joueurs`. La graine s'affiche à l'écran ; pour rejouer une partie :
  `godot --path . -- --seed=1234`. Lancer directement un scénario contre l'IA (T44) :
  `godot --path . -- --scenario=embuscade` (ou `attaque`, `invasion` : l'identifiant du scénario ou son
  début). Ces trois options sautent l'écran titre, comme les tests et les
  outils (ils posent l'écran eux-mêmes, hors de la scène principale ; `opens_on_title` le demande).
- Chaque partie écrit son journal complet dans `user://journaux` (sous Windows :
  `%APPDATA%\Godot\app_userdata\Praedoria\journaux`), un fichier par partie nommé avec sa date et sa
  graine (en jeu, le bouton du journal, en haut à droite, affiche le même journal depuis le premier
  tour). Pour étudier une situation de jeu signalée par Gabriel, lire d'abord ce fichier. Les tests
  de l'écran mettent `log_directory` à vide pour ne pas y écrire, et `animation_time_scale` à 0 : les
  animations y durent zéro, l'écran a rattrapé le moteur dès l'action jouée, sans attendre une image, et
  leurs moments sont tout de même annoncés (seul `tests/test_match_screen_animations.gd` anime en
  temps réel). Ils mettent aussi `settings_path` à vide : ni lecture ni écriture des volumes du joueur
  (`user://reglages.cfg`). Sans carte son, les tests audio tournent avec le pilote factice : ils lisent
  le journal des sons lancés (`SoundPlayer.played`, signal `sound_started`) au lieu d'écouter.
- Simulation IA contre IA (équilibrage) :
  `godot --headless --path . -s res://src/ai/simulate.gd -- --parties=1000 --graine=1`.
  Elle affiche le taux de victoire par allégeance et les graines des matchs nuls (code de sortie 1
  s'il y a un nul ou une partie en erreur). Comptez environ 4 minutes pour 1 000 parties. Avec
  `--sans-terrain`, le scénario se joue sans son terrain, pour mesurer les deux decks seuls. Avec
  `--scenario=embuscade_des_bandits` ou `--scenario=attaque_des_bandits` (T43), elle joue une escarmouche
  au lieu du match du POC : le bilan donne en plus les parties de plus de 16 tours, la répartition des
  durées, les plus longues avec leur graine, et le Butin moyen lors d'une victoire du joueur. Dans une
  escarmouche (T49), `--equipement=commandant:ligne:objet,…` et `--maitrises=commandant:maitrise[:ligne],…`
  changent la tenue des héros (`SimulationOutfit` ; ligne : `front` ou `arriere` ; objet : un id de
  `data/equipment.csv`, ou `vide`), par exemple `--equipement=heros_guerrier:front:epee_de_fer
  --maitrises=heros_lettre:feinte:arriere` ; le bilan dit ce que portent les héros et combien de fois
  chaque effet de commandant a servi par partie (aussi avec `--statistiques`). Une option inconnue arrête
  la simulation.
- Captures de l'écran (contrôle visuel, sans souris) : `godot --path . -s res://tools/capture_ecran.gd --
  --dossier=C:/chemin/vers/dossier` (option `--etats=debut,survol,…` pour n'en prendre que
  certains). Elle joue des situations types (depuis T31 : `titre`, l'écran titre et son ambiance,
  `titre_reglages`, sa fenêtre des réglages ; avant-combat, début, milieu de partie, survol, texte long,
  statuts, attaque, réponse, choix, défausse, fenêtre du Grand-Duc, fin, menu Échap avec les volumes ;
  depuis T20 : `tetard`, la fenêtre du Têtard, `echange`, le bouton Échanger, `couchees`, des cartes
  engagées côte à côte, `journal`, la fenêtre du journal ; depuis T21 : `planche_cartes`, chaque genre
  de carte des deux peuples, mini et zoomée, debout et couchée, avec ses statuts, sur une planche de
  1000×508 ; depuis T30 : `t30_accueil_tactile`, le texte d'accueil d'un écran tactile,
  `t30_zones_tactiles`, les zones de toucher du journal et du menu tracées en magenta, `t30_appui_long`,
  un appui long au doigt sur un ennemi pendant un combat ; depuis T50 : `t50_titre_equipement`, le bouton
  Équipement du choix du combat, `t50_equipement`, l'écran d'équipement, `t50_choix_en_cours`, un emplacement
  choisi, `t50_equipement_change`, `t50_refus`, la raison d'un refus, `t50_maitrises`,
  `t50_avant_combat_attaque` et `t50_avant_combat_embuscade`, l'avant-combat des héros équipés ; depuis T38 : `t38_main_choisie`, une carte de
  la main choisie, sans verrou, `t38_attaquant_cible`, un attaquant choisi et sa cible lue au survol ; depuis T44, l'escarmouche :
  `t44_titre_combats`, le choix du combat, `t44_avant_combat_embuscade` et `t44_avant_combat_attaque`,
  `t44_debut_embuscade`, `t44_voleur`, des voleurs marqués, `t44_voleur_texte`, `t44_heros`, le coût d'un
  héros, `t44_lettre`, la fenêtre du lettré, `t44_butin`, le détail du compteur, `t44_fin_victoire` et
  `t44_fin_defaite`, la fin et son or) et enregistre chacune en taille native et en ×3 (`_x3.png`, la taille vue en 1080p). Elle a besoin d'un écran : pas de `--headless` (sa fenêtre
  s'ouvre un instant ; l'image vient du viewport, pas de l'écran).
- Captures des animations (T15), même usage : `godot --path . -s res://tools/capture_animations.gd --
  --dossier=C:/chemin/vers/dossier` (`--etats=pioche,invocation,ia,sort,attaque,ia_film`). Elle prend
  l'écran en pleine animation (carte en vol, bond, impact en rafale, chiffre, mort, compteur, poison),
  filme le premier tour de l'IA (`ia_film`) et affiche la durée de chaque scène. `--etats=partie`
  (seulement sur demande, 2 à 3 minutes) joue une partie entière contre l'IA à la vitesse du jeu et
  vérifie, à chaque fois que la file se vide, que l'écran montre l'état du moteur (avec
  `--scenario=embuscade` ou `attaque` : une escarmouche entière, T44 ; T50 : `--etats=t50_partie_equipee`
  la joue après avoir changé l'équipement et les maîtrises des héros par l'écran d'équipement). Les effets de T19 :
  `poison_bulles` (le poison frappe, des bulles montent), `plumes` (`plumes_coup` : un Oiseau blessé,
  `plumes_mort` : un Oiseau tué), `ambiance` (lucioles et brume, une image toutes les 0,5 s) et
  `transitions` (avant-combat → match, match → fenêtre de fin, nouvelle partie, filmées image par image ;
  T31 : `transition_titre`, l'écran titre qui se défait sur l'avant-combat).
  T20 : `couchee` (une attaque entre cartes engagées : le bond, le coup et la mort d'une carte couchée).
  T21 : `statuts_animes` (la carte zoomée d'une créature empoisonnée et en hémorragie, image par image).
  T23, le pivot d'une carte qui s'engage ou se dégage, filmé image par image : `pivot_attaque` (et
  `pivot_attaque_fenetre`, la fenêtre de l'OS en plein pivot), `pivot_debout` (début du tour),
  `pivot_ia`, `pivot_mort` (le Troubadour, qui y reprend son ancienne capacité : il paie son dernier
  PV et meurt couché), `pivot_ligne` (changement de ligne), `pivot_commandant`.
- Trace des sons (T16), pour vérifier sans écouter qu'un son part au bon instant : ajouter
  `--trace-sons` aux arguments du jeu ou d'un outil (`godot --path . -- --trace-sons`, ou après
  `--etats=partie`). Chaque moment d'animation et chaque son lancé s'écrivent dans la console, préfixés
  `[sons]`, avec l'heure en secondes ; un moment muet est noté `(muet)`. Les outils de capture coupent
  le bus Master : la trace s'écrit quand même. Mesurer les fichiers (durée, crête, intensité) :
  `python -I -B tools/audio/mesurer.py data/audio/sfx/*.wav data/audio/*.ogg` (ffmpeg et numpy).
- GUT ignore sans échouer un fichier de test qui ne compile pas : `tests/test_test_suite.gd` fait
  alors échouer la suite (il ne peut pas se surveiller lui-même : vérifier le nombre de scripts).
- À chaque push, GitHub Actions lance les tests et une simulation de 100 parties
  (`.github/workflows/tests.yml`) ; une pull request affiche le statut de son dernier commit.
- `project.godot` traite toute déclaration non typée comme une erreur (hors addons).
- Après avoir ajouté un script avec `class_name`, lancer `godot --headless --path . --import` pour que
  Godot enregistre la classe avant les tests.
- Les CSV de `data/` sont lus par notre code, pas par Godot : chaque CSV a un fichier `.csv.import`
  qui contient `importer="keep"`. Sinon Godot l'importe comme une table de traductions et génère des
  fichiers `.translation` parasites.

## Architecture

```
src/
  core/      Moteur de match : règles pures, aucun Node, aucune dépendance à l'UI
    effects/ Effets de cartes, enregistrés par id de carte
    objectives/ Conditions de victoire (une classe par type d'objectif)
  data/      Chargement des cartes et des scénarios depuis data/
  ai/        IA adverse (joue via la même API que le joueur)
  ui/        Scènes et scripts d'affichage, qui lisent l'état du moteur
data/        Cartes (CSV), scénarios, équipements
  fonts/     Polices pixel et leurs licences (CREDITS.md)
  images/    Images du jeu, retrouvées par leur nom (docs/ART.md, sections 2 et 7)
  audio/     Musiques et jingles (.ogg), bruitages (sfx/*.wav), crédits de chaque fichier (CREDITS.md)
tests/       Tests GUT, un fichier par module du moteur
tools/       Outils de développement : captures de l'écran et des animations ; art/ : les scripts
             qui dessinent les images (README.md) ; audio/ : fabriquer et mesurer les sons
docs/        GDD.md, TICKETS.md, ART.md
```

Règles d'architecture, non négociables :

1. **Le moteur (`src/core/`) ne connaît pas l'UI.** Classes `RefCounted`, pas de `Node`. Il doit pouvoir
   jouer un match complet en mode headless : c'est ce qui permettra les tests et, plus tard, les
   simulations IA contre IA pour l'équilibrage.
2. **Toute action passe par une API unique** (ex. `match.play_card(...)`, `match.attack(...)`). Le
   joueur humain (via l'UI) et l'IA utilisent la même.
3. **Le moteur émet des événements** (carte jouée, dégâts infligés, créature tuée, fin de phase…).
   Les objectifs et l'UI écoutent ces événements ; ils ne fouillent pas l'état. L'UI peut lire l'état
   pour l'afficher ; ce qui arrive (dégâts, morts, compteurs) lui vient des événements. Les effets
   de cartes, eux, sont appelés par le moteur à des moments précis des règles (« fin de votre
   tour », « quand elle tue au combat »…), pour garder un ordre de résolution déterministe ; ils
   agissent sur le match par `EffectContext`.
4. **Aléatoire déterministe** : un RNG avec graine (mélange du deck, etc.), pour des tests et des
   simulations reproductibles.
5. **Pas de nombres magiques** : les constantes de règles (ressources max 10, main max 8, main de
   départ 5, 3 emplacements par ligne, deck de 30) vivent dans un seul fichier de configuration.
6. **Les cartes sont des données.** Les stats viennent de `data/`. Chaque carte a un `id` stable en
   snake_case ; ses effets sont codés dans `src/core/effects/` et retrouvés par cet id.

L'équipement (T47 ; GDD, L'équipement et les maîtrises). Un commandant du POC a deux effets fixes ; un
héros porte deux équipements, un par ligne (`data/equipment.csv`, `EquipmentData`, effets enregistrés
par id d'équipement dans `EffectRegistry`). L'effet d'un commandant, son texte et son coût se lisent
sur lui, par un seul accès pour le moteur, l'IA et l'écran : `CommanderData.effect_on(ligne)`,
`effect_text_on`, `effect_cost_on` ; jamais par son id. Le choix se fait avant le match, dans
`MatchSetup` (`equip`, `unequip`, `swap_equipment`, `wear`, `available_equipment`…), qui garde les
règles : un objet n'est posé qu'une fois, une embuscade refuse tout changement d'avant-combat. Le
match copie ses commandants à sa création.

L'écran du match (`src/ui/match_screen.gd`, `MatchScreen`) coordonne des zones, une par script :
`board_half.gd` (une moitié du plateau, avec le bouton Échanger entre ses deux commandants),
`hand_row.gd` (une main), `player_counters.gd` (ressources et compteur d'objectif d'un joueur),
`phase_bar.gd` (le bandeau de phase entre les deux camps, la consigne et l'aide dans la colonne de
gauche, le bouton principal en bas à gauche) et `side_panel.gd` (panneau de droite). Par-dessus tout,
sauf la transition, `title_screen.gd` (l'écran titre, T31 : sa fenêtre et ses réglages centrés sur la
dalle, `ScreenLayout.TITLE_WINDOW`, son propre décor et sa propre ambiance ; l'écran l'écoute ; T44 : « Nouvelle partie » y ouvre le
choix du combat, un bouton par scénario de `MatchScreen.PLAYABLE_SCENARIOS`). Les zones
affichent ce que l'écran leur donne et lui remontent les clics par des signaux ; l'écran garde le
match, la sélection, les fenêtres et le tour de l'IA. Tout événement que l'écran écoute passe par
`MatchScreen._receive_event`, qui le distribue aux zones : c'est là que se branche la file
d'animations.

La disposition (T20, d'après `docs/maquettes/ecran_combat_2026-12-20.png`) : le plateau au centre de
l'eau, la zone de résolution à sa gauche à mi-hauteur entre les camps, la consigne au-dessus d'elle et
l'aide en dessous, les compteurs de chaque joueur à gauche de son côté, la main de l'IA et l'en-tête en
haut, la main du joueur en bas. Les fenêtres de décision (répondre ou passer, le Têtard du terrain :
Accepter, puis l'emplacement ; Refuser, le même passe que le bouton du bas) s'ouvrent au milieu du
plateau une fois la file d'animations vide, compactes, sans l'assombrir : la souris passe autour
d'elles (on survole encore les cartes), mais tant qu'elles attendent, seuls leurs boutons décident (le
plateau, les mains, la liste des actions à droite et le bouton du bas ne jouent rien ; le journal, le
menu et la défausse à regarder restent libres). Une carte engagée est couchée, tournée d'un quart de
tour dans le sens horaire (`CardView.is_lying`, `ScreenLayout.lying_transform`) : animations,
flèche d'attaque et particules suivent son rectangle couché (`CardView.card_rect`). Depuis T23, elle se
couche et se redresse en pivotant, par la file d'animations (`CardView.pivot`, 3 angles en 0,15 s :
`AnimationSettings.PIVOT_SECONDS`, `PIVOT_STEPS`) ; son rectangle est déjà le rectangle final.

L'écran est en pixel art (T14) : 640×360 pixels natifs, agrandis d'un facteur entier par Godot
(`project.godot` : stretch `viewport`, `integer`, filtre `Nearest`). Le jeu s'ouvre dans une fenêtre de
1280×720 (×2), centrée ; F11 ou le menu passe en plein écran (×3 en 1080p, bandes noires si l'écran
n'est pas un multiple) et revient à la fenêtre (`window_mode.gd`). Ses autres zones :
`resolution_zone.gd` (zone de résolution), `match_header.gd` (en-tête, et ses deux boutons carrés à
icône : le journal et le menu), `text_box.gd` (boîte de texte qui défile par lignes entières ; ses
liens `[url=...]` sont soulignés d'un pixel et suivis sous la souris par `text_links.gd`, le
RichTextLabel les reçoit sans balises : rien à cliquer, pas de main au pointeur), `glossary_popup.gd`
(la petite fenêtre d'un nom survolé : la race et l'allégeance de la ligne du type d'une carte, T22 ;
dernier enfant du panneau de droite, sous le menu et les écrans posés par-dessus), les fenêtres
`modal_panel.gd`, `discard_panel.gd`, `deck_order_panel.gd`, `log_panel.gd` (le journal du
combat en entier ; Échap le referme avant d'ouvrir le menu, la fin du match aussi). Les cartes :
`card_view.gd` (mini-carte 40×56 dans son emplacement 44×60), `big_card_view.gd` (carte zoomée 120×168,
et ses marqueurs de statut animés à l'échelle de temps de la file), `card_face.gd` (ce qu'une carte
montre : genre et cadre, coût, stats et leur couleur, icônes de statut) et `card_text.gd` (son texte
complet, pour le panneau de droite, et le type et la race sur une ou deux lignes). Elles suivent
l'anatomie de la bible (`docs/ART.md` section 6, T21) : les cadres n'ont aucune case peinte, les vues
posent celles des stats que la carte a.

- **Les positions** vivent dans un seul fichier, `screen_layout.gd` (`ScreenLayout`) : aucune zone ne
  code un rectangle en dur. Depuis T20, le gabarit d'origine (`data/images/gabarits/make_gabarits.py`)
  ne les suit plus. Le décor du Marécage (`tools/art/interface/decor_marecage.py` : `COLS`, `BOARD`,
  `RESOLUTION`) et l'ambiance (`ParticleSettings.AMBIENCE_EXCLUDED`, `MARECAGE_MIST`) recopient la
  dalle et la pierre : si le plateau bouge, régénérer le décor et suivre ces rectangles.
- **Les images sont des données** : `image_library.gd` (`ImageLibrary`) les retrouve par leur nom dans
  `data/images/` (cadres, dos, icônes, compteurs, décor, `cartes/<id>.png`, `portraits/<id>.png`…).
  Une image qui manque est remplacée par une image provisoire de la bonne taille, dessinée par
  `placeholder_art.gd` ; un PNG déposé et pas encore importé se lit quand même, mais un PNG déjà importé
  puis redessiné garde son ancienne image tant que `godot --headless --path . --import` n'a pas tourné.
- **Les polices** (`pixel_theme.gd`, `PixelTheme`, qui construit aussi le thème des contrôles) : m5x7
  pour le texte, monogram extended en secours (’ – — … −, serrée comme m5x7), Jacquard 12 pour les
  grands titres, toujours à leur taille native (16 px, 21 px). Une ligne de texte fait 11 px, même
  quand elle contient un signe du secours.

Les animations (T15). Le moteur résout tout d'un coup ; l'écran rejoue ses événements un par un :

- **La file** (`animation_queue.gd`, `AnimationQueue`) : `_receive_event` y pousse chaque événement
  (`AnimationStep`) avec l'image du match à cet instant (`display_frame.gd`, `DisplayFrame` : mains,
  plateaux, faces des cartes, compteurs). Pendant qu'elle joue, les zones montrent l'image de l'étape
  animée, jamais l'état final avant son heure ; le joueur n'a aucune action ; l'IA attend qu'elle soit
  vide. File vide, l'écran se recale sur le moteur. Le compteur d'objectif, que le moteur fait monter
  pendant l'événement qui le rapporte (une mort), est animé juste après lui.
- **Les animations** (`match_animator.gd`, `MatchAnimator`) : le calque au-dessus du plateau et des
  mains. Elles font voler des copies des cartes (`CardView`), par pixels entiers ; `floating_text.gd`
  pour les chiffres qui montent.
- **Les réglages** (`animation_settings.gd`, `AnimationSettings`) : toutes les durées et amplitudes, et
  l'échelle de temps (`TIME_SCALE`). `MatchScreen.animation_time_scale` règle celle d'un écran ; à 0,
  chaque animation dure zéro.
- **Les moments**, pour les sons et les particules : `screen.animation_queue().moment_reached` émet un
  `AnimationMoment` (`animation_moment.gd`) au moment voulu de chaque animation : son nom (`impact`,
  `card_landed`, `death_start`, `counter_pulse`, `phase_slide`, `poison_tick`, `card_drawn`,
  `spell_cast`, `heal`, `card_tapped`, `card_untapped`, `match_ended`… : la liste est en tête du fichier), son rectangle à l'écran
  (pixels natifs), la carte (null si elle est cachée), le joueur, le montant et le type de dégâts. Les
  mêmes moments, dans le même ordre, à toute échelle de temps, 0 comprise.

Le son (T16). Le moteur n'en sait rien : tout est dans `src/ui/`.

- **La table** (`sound_table.gd`, `SoundTable`) : la seule qui relie un moment d'animation à un son
  (`MOMENT_SOUNDS`, et `SILENT_MOMENTS` pour les moments muets par choix ; un test exige que chaque
  moment d'`AnimationMoment` soit dans l'une ou l'autre) et un son à son fichier (`FILE_NAMES`). Les sons
  du combat partent donc de la file, à l'instant de leur image (le coup à `impact`, jamais au bond) ; la
  fin du match (`match_ended`) joue le jingle du joueur humain (à deux : la victoire).
- **Le lecteur** (`sound_player.gd`, `SoundPlayer`, enfant de l'écran) : branché sur
  `moment_reached` (`play_moment`), il joue aussi le son des boutons (à l'appui) et du survol des
  cartes ; l'écran ne fait que choisir la musique (avant-combat, puis combat ; une nouvelle partie la
  reprend du début). Bus Musique (une seule piste à la fois, le jingle coupe la musique de combat) et
  Effets (une réserve fixe de lecteurs, créée une fois). `sound_library.gd` retrouve les fichiers : un
  son qui manque laisse son moment muet, avec un seul avertissement.
- **Les réglages** (`audio_settings.gd`, `AudioSettings`) : les volumes Musique et Effets (0 à 10),
  réglés dans le menu Échap (`volume_controls.gd`), appliqués aussitôt et gardés dans
  `user://reglages.cfg` ; et toutes les constantes du mixage : volume propre de chaque son, variation de
  hauteur, plafond de voix par son, intervalle minimal du survol et de la pioche, rafales qui
  s'adoucissent (T28 : la donne de départ fait quatre sons de pioche de plus en plus doux, pas dix).
- **Ajouter un son** : déposer le fichier dans `data/audio/sfx/` (ou `data/audio/` pour une musique),
  lancer l'import, le créditer dans `data/audio/CREDITS.md` (source, auteur, licence), l'ajouter à
  `SoundTable.Sound` et `FILE_NAMES`, puis le relier à son moment dans `MOMENT_SOUNDS`. Une musique de
  fond boucle par son import (`loop=true`) ; un jingle ou un effet, non.

Les particules et les transitions (T19), dans `src/ui/particles/` et `src/ui/screen_transition.gd` ;
tous leurs nombres, durées, couleurs et zones dans un seul fichier, `particle_settings.gd`
(`ParticleSettings`) :

- **Les particules du combat** (`particle_layer.gd`, `ParticleLayer`) : des plumes quand un Oiseau est
  blessé ou tué, des bulles vertes quand le poison frappe ou prend (et de loin en loin au repos). Elles
  naissent des moments de la file (`moment_reached`), jamais des événements du moteur. Une particule
  (`particle.gd`) est une image d'une planche de `data/images/particules/` (`particle_sprites.gd`,
  dessinées par `tools/art/particules.py`), posée à un pixel entier et dessinée pixel par pixel : ni
  rotation, ni agrandissement. Le calque est au-dessus du plateau et des mains, sous les animations,
  le panneau de droite et les fenêtres.
- **Les zones protégées** (`protected_area.gd`, `ProtectedArea`) : les cases des cartes (coût, portée,
  statuts, stats), la main, les compteurs, les boutons, les textes, la zone de résolution, le panneau
  de droite. Aucune particule, aucune luciole, aucune brume n'y dessine un pixel.
- **L'ambiance du terrain** (`terrain_ambience.gd`, `TerrainAmbience`) : sur le Marécage, des lucioles
  et des nappes de brume (une trame fixe à l'écran qui éclaircit l'eau du décor d'un ton), juste
  au-dessus du décor et sous toutes les zones, hors de la dalle du plateau et de la pierre de
  résolution.
- **Les transitions** (`screen_transition.gd`, `ScreenTransition`) : avant-combat → match, match →
  fenêtre de fin (une fois la file vide), nouvelle partie ; depuis T31, écran titre → avant-combat ou
  partie à deux, et menu → écran titre. L'écran change aussitôt, de façon synchrone ;
  une capture de l'écran d'avant, posée par-dessus tout, se défait par blocs de 8 pixels alignés sur la
  grille et arrête les entrées pendant ce temps.
- À l'échelle de temps 0 (les tests de l'écran), rien de tout cela ne naît ni ne se dessine ; en
  headless, l'écran ne se capture pas : pas de transition (les tests donnent eux-mêmes la capture,
  `snapshot_source`).

Le jeu au doigt (T30), sans rien changer à la souris. Godot émule la souris (réglage par défaut) : un
doigt posé envoie d'abord un clic émulé (`device` = `InputEvent.DEVICE_ID_EMULATION`), qui suffit aux
boutons, au survol et au déverrouillage, puis l'`InputEventScreenTouch`. Les durées et distances sont
dans `touch_settings.gd` (`TouchSettings` : appui long 0,5 s, 6 pixels natifs de tremblement admis).

- **Le geste** (`touch_gesture.gd`, `TouchGesture`) : une vue le nourrit de ses événements tactiles
  (`handle`) ; il émet `tapped` au lever du doigt (un toucher fait ce que fait un clic, au lever) et
  `long_pressed` quand le doigt reste posé, rien quand il glisse. Les cartes (`CardView`,
  `BigCardView`) et les liens (`TextLinks`) ignorent le clic émulé et répondent au geste ; leur
  `long_pressed` remonte jusqu'à `MatchScreen._on_view_long_pressed`, qui verrouille la carte (T29)
  sans aucune action. Les compteurs donnent leur détail au toucher. `TouchGesture.note`, appelé par
  `MatchScreen._input`, retient si le dernier pointeur était un doigt (`finger_active`).
- **Les boutons de 16×16** (`touch_button.gd`, `TouchButton`) : le journal et le menu de l'en-tête
  gardent leur dessin, mais au doigt leur zone de toucher grandit (`ScreenLayout.LOG_BUTTON_TOUCH`,
  `MENU_BUTTON_TOUCH`, 26×30).
- **Le texte glissé au doigt** (`touch_scroll.gd`, `TouchScroll`, posé sur chaque `TextBox` et sur
  le journal du panneau de droite) : il défile par lignes entières, sans inertie. Il débranche le
  défilement natif au doigt du RichTextLabel (par pixels, avec inertie), que la barre de défilement
  branche sur le `gui_input` du texte en entrant dans l'arbre. La défausse suit le doigt qui glisse
  sur ses cartes, au pixel entier, comme la poignée de son ascenseur (`DiscardPanel._scroll_with_finger`,
  qui écoute la zone des cartes) : `CardView` n'accepte donc pas les événements tactiles, ils doivent
  remonter.
- Les tests (`tests/test_touch.gd`) poussent le clic émulé puis l'événement tactile par
  `Viewport.push_input`, comme Godot les envoie.

L'écran d'équipement (T50 ; GDD, L'équipement et les maîtrises), `equipment_screen.gd`
(`EquipmentScreen`), posé par `MatchScreen` au-dessus de l'avant-combat et de l'écran titre :

- **Deux clics** : un emplacement d'un héros (une ligne, ou sa maîtrise), puis l'objet ou la maîtrise,
  des boutons larges (`choice_row.gd`, `ChoiceRow` : un nom, une note, un texte en toutes lettres). Un
  objet libre se pose, un objet porté ailleurs s'échange, « Retirer » vide l'emplacement ; une technique
  se propose une fois par ligne. L'écran ne garde aucune règle ni aucun texte de règle : tout passe par
  `MatchSetup` (`equip`, `swap_equipment`, `unequip`, `set_mastery`, `clear_mastery`), et un refus
  affiche la raison que rend le moteur. Ce sont des boutons : la souris, le doigt et le clavier.
- **D'où il s'ouvre** : le bouton « Équipement » de l'avant-combat (`PreCombatScreen`), proposé quand le
  joueur a des héros qui portent des équipements et que le scénario laisse en changer ; en embuscade, la
  raison du moteur prend sa place, et l'avant-combat montre seulement ce que les héros portent. Et le
  bouton « Équipement » du choix du combat, sur l'écran titre : on y règle la tenue hors combat, sur un
  `MatchSetup` à part (`MatchScreen.open_title_equipment`), avant une embuscade. Le match du POC, aux
  commandants à effets fixes, n'a pas de bouton.
- **La tenue gardée** (`hero_outfit.gd`, `HeroOutfit`, dans `MatchScreen`) : retenue à la fermeture de
  l'écran d'équipement, remise à chaque nouveau `MatchSetup` (`wear`, puis les maîtrises), tant que le jeu
  reste ouvert. Aucun fichier.

## Conventions

- Fichiers en `snake_case.gd`, classes en `PascalCase` avec `class_name`.
- Noms de code en anglais ; textes affichés au joueur en français.
- Une fonction = une responsabilité ; les règles du GDD se retrouvent lisiblement dans le code.

## Méthode de travail

- Les tickets suivent l'ordre de `docs/TICKETS.md`. Des tickets qui ne touchent pas les mêmes
  fichiers peuvent avancer en parallèle, chacun sur sa branche et dans son propre worktree.
- Chaque règle implémentée a son test. Les critères d'acceptation du ticket deviennent des tests.
- Avant de terminer un ticket : tous les tests passent.
- **Un ticket = un commit**, message au format `T03: combat de base`.
- Ne jamais modifier `docs/GDD.md` ni `data/` sans le demander.
- À la fin d'un ticket : résumer ce qui a été fait, les choix pris, et les questions de règles restées
  ouvertes.

## Branches

- `main` : la version définitive, sanctuarisée. `develop` : ce qui marche vraiment. `epic/poc` : tout
  le POC.
- Chaque ticket a sa branche, tirée de `epic/poc` : `feature/T01-chargement-cartes`,
  `feature/T02-deroulement-tour`…
- Ticket terminé (tous les tests passent) : pousser la branche, ouvrir une pull request vers
  l'epic, lancer `/code-review` et corriger ce qu'il trouve, puis merger depuis le terminal sans
  attendre (`gh pr merge --squash --delete-branch`), avec un message au format `T03: combat de base`.
- **Gabriel ne relit pas le code.** Claude pousse et merge dans une epic sans attendre de
  validation. Les critères « contrôle par Gabriel » des tickets se vérifient quand il joue l'epic,
  avant son merge dans `develop`.
- **Tout merge dans `develop` ou dans `main` attend la confirmation de Gabriel.**
- Stratégie de merge :
  - feature → epic : squash. L'epic garde un commit par ticket.
  - epic → develop : pas de squash (merge `--no-ff`). `develop` garde l'historique complet de tous
    les développements et fait foi.
  - develop → main : squash. `main` ne reçoit que des commits propres, une sorte de versionnage.
    Après chaque squash, `main` est mergée dans `develop` pour que les historiques ne divergent pas.
- Fin du POC : `epic/poc` est mergée dans `develop` quand tout marche.
- Ne jamais commiter directement sur `main` ni sur `develop`.
