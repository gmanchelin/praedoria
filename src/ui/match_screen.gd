class_name MatchScreen
extends Control
## L'écran du match : celui du POC, et depuis T44 les deux escarmouches contre les bandits (voir plus bas). Le plateau reste fixe, les Batraciens en bas. Par défaut, le joueur joue
## les Batraciens contre l'IA, qui joue les Oiseaux (T09) : on ne voit que la main du joueur. Avec
## l'argument --deux-joueurs, deux joueurs jouent sur le même écran (T08a) : on voit la main du joueur
## dont le moteur attend la décision, celle de l'autre face cachée.
##
## GDD : l'IA prend le même bref délai après chaque action du joueur, qu'elle ait une réponse ou non.
## Pendant ce délai, l'écran n'anime que la part de l'action du joueur qui précède toute réponse
## possible (la carte qui vole, la flèche de l'attaque) ; le reste attend la fin du délai : rien ne dit
## si le moteur attend l'IA. Elle passe sans délai, ce qui ne se voit pas ; avant chacune de ses
## autres actions, elle reprend ce délai, pour qu'on la voie jouer, et ne joue qu'une fois l'animation
## précédente finie.
##
## L'écran ne contient aucune règle : il affiche l'état du moteur et ne propose que les actions que le
## moteur énumère (ActionCatalog). Les clics les trient (ActionPicker) ; l'action choisie passe par
## l'API du match. Une carte qu'on ne peut pas jouer est grisée.
##
## L'écran est en pixel art, de 640×360 (T14, docs/ART.md) : chaque zone est à sa place (ScreenLayout,
## disposée en T20 d'après la maquette de Gabriel), sur le décor du terrain. Il est découpé en zones, une
## par script : les deux moitiés du plateau (BoardHalf), les deux mains (HandRow), les ressources et le
## compteur d'objectif de chaque joueur (PlayerCounters), le bandeau de phase, la consigne, l'aide et le
## bouton de fin de phase (PhaseBar), la zone de résolution (ResolutionZone), l'en-tête du match et ses
## boutons du journal et du menu (MatchHeader) et le panneau de droite (SidePanel), qui montre en grand
## la carte survolée et son texte complet. Chaque zone affiche ce que l'écran lui donne et lui remonte
## ses clics et ses survols par des signaux. L'écran les coordonne : il tient le match, les éléments
## choisis, les fenêtres (question de la réponse, Têtard du terrain, journal du combat, défausse, fin du
## match, menu…) et le tour de l'IA.
##
## Les fenêtres de décision (la question de la réponse, le Têtard que propose le terrain) s'ouvrent au
## milieu du plateau, après les animations : la souris passe autour d'elles (on survole encore les
## cartes pour les lire), mais tant qu'elles attendent, seuls leurs boutons répondent à la décision :
## les clics sur le plateau, les mains et la défausse ouverte ne jouent rien, la liste des actions à
## droite est vide et le bouton du bas est grisé. Restent libres ce qui ne joue rien : le survol, ouvrir
## une défausse pour la regarder, le journal, le menu (Échap). « Répondre » ferme la question : le joueur
## choisit son sort rapide comme avant (surbrillance, liste à droite, « Passer » en bas). Le Têtard se
## propose par « Accepter » (le joueur choisit ensuite son emplacement, comme avant, ou le refuse par le
## bouton du bas) ou « Refuser » (le même passe que le bouton du bas).
##
## Le clavier : Échap annule les éléments choisis ou ferme la fenêtre ouverte (le journal d'abord), sinon
## ouvre le menu ; F11 passe du plein écran à la fenêtre (WindowMode). Le clic droit annule aussi. La
## molette au-dessus du plateau fait défiler le texte de la carte du panneau de droite.
##
## Le panneau de droite a deux modes (T29) :
## - le survol : il montre la dernière carte survolée (un emplacement vide, un dos n'y changent rien) ;
## - le verrou : un clic sur une carte (main, plateau, commandant, zone de résolution, défausse) l'y
##   verrouille, même pendant les animations ou une fenêtre de décision : le survol d'autres cartes ne
##   change plus le panneau. Un clic qui joue ou choisit (une carte à jouer, un attaquant, une cible, une
##   carte de la fenêtre du Grand-Duc qu'il numérote) ne verrouille pas (T38) : on lit ensuite les cibles
##   au survol. Seul le clic qui n'a rien à faire verrouille : il sert à lire. Un liseré clair entoure la
##   carte verrouillée, un cadenas s'allume à côté de la carte zoomée. Le prochain clic hors du panneau de
##   droite (sur une autre carte, qui se verrouille à son tour, ou ailleurs), Échap ou le clic droit (après
##   les fenêtres et les éléments choisis, avant le menu) enlèvent le verrou, comme toute action jouée,
##   même depuis la liste du panneau de droite (T38) ; le panneau garde la carte jusqu'au prochain survol.
##   Le clic garde son effet habituel (choisir, jouer, cibler, ouvrir la défausse). La fenêtre du
##   Grand-Duc s'ouvre sans verrou : on lit ses cartes au survol.
## Le verrou suit la carte quand elle change de place à l'écran (la main se décale, la zone de résolution
## se redessine) ; une fois les animations finies, si elle n'est plus à l'écran (jouée, morte), il tombe, et
## le panneau la garde telle qu'il l'a montrée en dernier jusqu'au prochain survol. Un clic sur la race ou
## l'allégeance du texte épingle sa fenêtre (SidePanel) ; le prochain clic, où qu'il tombe, Échap ou le
## clic droit la relâchent.
##
## Au doigt (T30, TouchSettings) : Godot imite la souris avec le premier doigt, si bien que les boutons, les
## fenêtres et le survol (la carte sous le doigt s'affiche) marchent comme à la souris, et que l'appui du
## doigt enlève le verrou et relâche la fenêtre d'un nom comme un clic (_release_on_click). Une carte ne se
## joue que quand le doigt se lève : un toucher fait ce que fait un clic (son action, ou le verrou s'il n'a
## rien à faire) ; un appui long la verrouille sans rien jouer (_on_view_long_pressed), de quoi lire une
## carte adverse sans l'attaquer. Un doigt qui glisse ne joue rien ; sur le texte du panneau de droite, il
## le fait défiler. Un toucher sur un nom souligné épingle sa fenêtre. L'écran note, avant toutes ses zones,
## si le dernier pointeur est un doigt (TouchGesture.note) : les petits boutons de l'en-tête s'élargissent
## alors (TouchButton).
##
## Les événements que l'écran écoute (le journal du match et ceux du moteur) passent tous par un point
## d'entrée unique, _receive_event, qui les met dans la file d'animations (AnimationQueue, T15) avec
## l'image du match à leur instant (DisplayFrame). La file les anime un par un (MatchAnimator), dans
## l'ordre où le moteur les a émis ; pendant ce temps, les zones montrent l'image de l'étape en cours,
## jamais l'état final avant son heure, et le joueur ne peut rien jouer. La file vide, l'affichage se
## refait depuis l'état du moteur (_update_view).
##
## Une flèche (AttackArrow) relie chaque attaque à sa cible : elle suit la cible qui change de place,
## pointe la nouvelle cible d'un replay, et s'efface dès que l'attaque se joue à l'écran (le bond).
##
## Les sons (T16) passent par un SoundPlayer : il écoute les moments de la file d'animations (un son
## part à l'instant de son image, voir SoundTable), les boutons et le survol des cartes. L'écran choisit
## la musique : celle d'avant-combat sur l'écran d'avant-combat, celle du combat de son début au
## lancement du combat (elle boucle d'elle-même : à la fin, elle reprend au point fixé dans son
## import, loop_offset) ; le moment de la fin du match la remplace par le jingle de la victoire ou de la
## défaite. Une nouvelle partie reprend la musique du début. Les volumes de la musique et des effets se
## règlent dans le menu, et sont gardés dans settings_path.
##
## Chaque partie écrit son journal dans un fichier (MatchLogFile), dans log_directory : on peut la
## relire après coup pour retrouver une situation de jeu non voulue.
##
## L'écran titre (T31, TitleScreen) : le jeu lancé sans option s'ouvre sur lui, avec la musique
## d'avant-combat, qui continue sur l'avant-combat. « Nouvelle partie » mène à l'avant-combat contre l'IA,
## « À deux joueurs » lance aussitôt une partie à deux, chacun sous la transition de T19 ; « Réglages »
## ouvre les volumes et le plein écran ; « Quitter » ferme le jeu. Une option de la ligne de commande
## (--deux-joueurs, --seed=…) saute l'écran titre, comme les tests et les outils, qui posent l'écran
## eux-mêmes hors de la scène principale (opens_on_title le demande). Le menu (Échap) y ramène.
##
## L'escarmouche (T44 ; GDD, Escarmouche : les bandits). L'écran joue le scénario `scenario_id` : celui du
## POC par défaut, ou l'embuscade et l'attaque des bandits, choisis sur l'écran titre (« Nouvelle partie »
## ouvre le choix du combat) ou par --scenario=… ; « Nouvelle partie », dans le menu ou la fenêtre de fin,
## relance le même. Les cadres des cartes suivent les peuples du scénario (ImageLibrary.show_peoples) : les
## Bandits, qui n'ont pas encore d'images, prennent les cadres neutres. Ce qui change à l'écran :
## - les bandits n'ont pas de commandants : leur moitié du plateau n'a ni leurs emplacements, ni le bouton
##   Échanger (BoardHalf) ;
## - chaque créature qui volera à la fin de la prochaine phase de combat de son camp, si rien ne change,
##   porte la marque du voleur (CardFace.will_steal, lue dans le moteur : Match.will_steal ; CardView la
##   dessine, CardText la dit). Elle suit l'image de chaque étape de la file, comme le reste de la carte ;
## - le lettré (ligne de front) regarde la carte du dessus : la fenêtre du Grand-Duc la montre avec deux
##   boutons, « Laisser dessus » et « Mettre dessous » (DeckOrderPanel) ;
## - à la fin, la fenêtre dit l'or gagné ou perdu (SkirmishStakes), affiché sans être gardé.

## Une action vient d'être jouée par l'API du match (refusée si result.ok est faux).
signal action_performed(action: MatchAction, result: ActionResult)

## Les Batraciens (joueur 0) en bas, les Oiseaux (joueur 1) en haut.
const BOTTOM_PLAYER: int = 0
const TOP_PLAYER: int = 1
## GDD, Quand jouer un sort rapide : la question posée quand le joueur a un sort rapide jouable.
const RESPONSE_QUESTION: String = (
	"Votre adversaire vient d'effectuer une action pour laquelle vous avez une réponse en main."
	+ " Voulez-vous répondre ?"
)
## La même question, quand l'action est une attaque : elle dit qui attaque qui.
const ATTACK_RESPONSE_QUESTION: String = "%s. Vous avez une réponse en main : voulez-vous répondre ?"
## Pendant la pioche et la fin de tour, personne ne vient d'agir : la question change de mots. Elle
## commence par le texte du bandeau de phase (« Tour 8 · Grand-Étang · Pioche »), que la fenêtre cache
## au milieu du plateau (T20).
const PHASE_WINDOW_QUESTION: String = (
	"%s : vous avez un sort rapide jouable à ce moment du tour. Voulez-vous le jouer ?"
)
## Les boutons des fenêtres de décision (la question de la réponse, le Têtard), dans leur fenêtre
## compacte.
const RESPONSE_BUTTON_SIZE: Vector2i = Vector2i(72, 20)
## Le Têtard que propose le terrain (GDD, Terrain : Marécage) : la question, avec le nom du terrain.
const TOKEN_QUESTION: String = "Le %s vous propose un Têtard. Acceptez-le pour choisir son emplacement, ou refusez-le."
const TOKEN_BUTTONS: Array[String] = ["Accepter", "Refuser"]
## L'aide, tant qu'une fenêtre de décision attend sa réponse.
const DECISION_WINDOW_HINT: String = "Répondez à la question au milieu du plateau."
## La consigne (ce que le moteur attend), avec le nom du peuple qui décide. Le joueur la lit pour agir :
## contre l'IA, chacune tient dans sa boîte étroite, à gauche du plateau, sans défiler (T20, vérifié par
## test_match_screen_windows avec les noms les plus longs). La réponse n'y redit pas l'attaque : la
## question du milieu du plateau la dit avec les places, puis la flèche la montre et le journal la nomme.
const INSTRUCTION_COMBAT: String = "%s : attaquez, changez de ligne, activez un artéfact ou terminez la phase."
const INSTRUCTION_MAIN: String = (
	"%s : invoquez, lancez un sort, activez une capacité ou un commandant, ou terminez la phase."
)
const INSTRUCTION_RESPOND: String = "%s peut répondre avec un sort rapide, ou passer."
const INSTRUCTION_PHASE_WINDOW: String = "%s peut jouer un sort rapide, ou passer."
## Le Têtard du terrain : proposé dans sa fenêtre (le peuple, puis le terrain), puis accepté.
const INSTRUCTION_TOKEN_OFFERED: String = "%s : acceptez ou refusez le Têtard du %s."
const INSTRUCTION_TOKEN_PLACE: String = "%s : choisissez l'emplacement du Têtard, ou refusez-le."
## L'attaquant (son nom et sa place), puis le peuple qui choisit.
const INSTRUCTION_NEW_TARGET: String = "L'attaque de %s est rejouée : %s choisit sa cible, ou y renonce."
const INSTRUCTION_HAND_DISCARD: String = "%s défausse jusqu'à %d cartes en main : encore %d."
const INSTRUCTION_EFFECT_DISCARD: String = "%s choisit la carte à défausser."
const INSTRUCTION_DECK_ORDER: String = (
	"%s remet les cartes regardées sur son deck : choisissez leur ordre dans la fenêtre."
)
## T44, le lettré : la carte regardée reste dessus, ou va dessous.
const INSTRUCTION_DECK_TOP: String = "%s regarde la carte du dessus de son deck : dessus ou dessous, dans la fenêtre."
## T48, Œil vif : une des cartes regardées reste dessus, l'autre va dessous.
const INSTRUCTION_DECK_KEEP_ONE: String = (
	"%s regarde les cartes du dessus de son deck : une dessus, l'autre dessous, dans la fenêtre."
)
## Contre l'IA, pendant son délai, puis le temps de ses animations.
const INSTRUCTION_AI_THINKING: String = "%s réfléchit…"
const INSTRUCTION_AI_PLAYED: String = "%s a joué."
const INSTRUCTION_OVER: String = "Le match est terminé."
## Le titre de la fenêtre de fin de match, en grand (Jacquard 12).
const VICTORY_TITLE: String = "Victoire"
const DEFEAT_TITLE: String = "Défaite"
const DRAW_TITLE: String = "Match nul"
## T44, la fin d'une escarmouche : l'or gagné ou perdu (SkirmishStakes), puis d'où il vient. Le signe moins
## est le vrai (U+2212), que porte la police de secours.
const GOLD_GAINED_TEXT: String = "+%d or"
const GOLD_LOST_TEXT: String = "−%d or"
const GOLD_VICTORY_DETAIL: String = "%d or pour la victoire, −%d par Butin volé : %d."
const GOLD_DEFEAT_DETAIL: String = "Les bandits repartent avec votre or."
const GOLD_NOT_KEPT_TEXT: String = "Pour l'essai, cet or s'affiche sans être gardé."
## La question « Que voulez-vous faire ? » : ses boutons, et la hauteur au-delà de laquelle la liste
## défile.
const CHOICE_SEPARATION: int = 2
const CHOICE_TEXT_MARGIN: int = 8
const CHOICE_SCROLLBAR_ROOM: int = 5
const CHOICE_LIST_MAX_HEIGHT: int = 200
const MENU_TITLE: String = "Menu"
const MENU_ITEMS: Array[String] = [
	"Reprendre", "Nouvelle partie", "Écran titre", "Plein écran ou fenêtre (F11)", "Quitter le jeu",
]
const MENU_BUTTON_SIZE: Vector2i = Vector2i(150, 18)
## Rejouer une partie : godot --path . -- --seed=1234
const SEED_ARGUMENT: String = "--seed="
## Jouer à deux sur le même écran : godot --path . -- --deux-joueurs
const TWO_PLAYERS_ARGUMENT: String = "--deux-joueurs"
## T44, lancer un scénario sans passer par l'écran titre : godot --path . -- --scenario=embuscade
## L'id entier du scénario (data/scenarios.csv), ou son début : invasion, embuscade, attaque.
const SCENARIO_ARGUMENT: String = "--scenario="
## Les combats que propose l'écran titre, dans l'ordre de ses boutons.
const PLAYABLE_SCENARIOS: Array[String] = [
	MatchFactory.POC_SCENARIO, MatchFactory.AMBUSH_SCENARIO, MatchFactory.ATTACK_SCENARIO,
]
## T50 : le combat dont les héros se préparent depuis l'écran titre : l'embuscade, où rien ne se change plus
## une fois sur l'avant-combat.
const OUTFIT_SCENARIO: String = MatchFactory.AMBUSH_SCENARIO
## ai_player_index sans IA : deux joueurs sur le même écran.
const NO_AI: int = -1
## Le délai de l'IA, le même après chaque action du joueur (moins d'une seconde, GDD).
const AI_DELAY_SECONDS: float = 0.6
## Après une attaque de l'IA, son délai avant l'action suivante est un peu plus long : le temps de voir
## la flèche de l'attaque et ce qu'elle a fait. Il reste sous la seconde.
const AI_ATTACK_DELAY_SECONDS: float = 0.9
## Les événements du moteur que l'écran met dans la file d'animations. Pas decision_required : il dirait
## si le moteur attend l'IA ; ni deck_top_looked : il porte des cartes cachées.
const ANIMATED_EVENTS: Array[StringName] = [
	&"turn_started", &"phase_changed", &"card_drawn", &"deck_reshuffled", &"deck_reordered", &"deck_top_put_under",
	&"deck_top_kept", &"resources_changed",
	&"card_discarded", &"card_left_discard", &"entity_summoned", &"token_created", &"entity_destroyed",
	&"entity_tapped", &"entity_untapped", &"entity_moved", &"attack_declared", &"damage_dealt", &"attack_missed",
	&"attack_retargeted", &"attack_ended", &"spell_cast", &"spell_resolved", &"spell_fizzled", &"ability_activated",
	&"commander_activated", &"commander_untapped", &"commanders_swapped", &"entity_healed", &"entity_hemorrhaging",
	&"entity_poisoned", &"entity_stats_changed", &"combat_phase_ended", &"objective_progressed", &"turn_ended",
	&"match_ended",
]
## Après une action du joueur, contre l'IA : la file n'anime, pendant le délai de l'IA, que les étapes
## jusqu'au premier de ces événements. Juste après lui, le moteur peut donner la main à l'IA si elle a
## une réponse, ou poursuivre sans elle : la suite dirait laquelle (T09). Un passe ne montre rien.
const RESPONSE_POINT_EVENTS: Array[StringName] = [&"spell_cast", &"attack_declared", &"attack_retargeted", &"phase_changed"]
## Garde-fou : l'IA ne joue jamais autant d'actions d'affilée sans délai.
const MAX_AI_ACTIONS_AT_ONCE: int = 100
const MAX_RANDOM_SEED: int = 1000000
## Le dossier des journaux de partie. Sous Windows : %APPDATA%\Godot\app_userdata\Praedoria\journaux.
const LOG_DIRECTORY: String = "user://journaux"
## Les décisions où la liste des choix montre d'emblée toutes les actions possibles.
const LISTED_DECISIONS: Array[MatchState.Decision] = [
	MatchState.Decision.RESPOND, MatchState.Decision.PHASE_WINDOW, MatchState.Decision.TERRAIN_TOKEN,
	MatchState.Decision.NEW_ATTACK_TARGET, MatchState.Decision.HAND_DISCARD, MatchState.Decision.EFFECT_DISCARD,
]

var game: Match = null
var seed_value: int = 0
## T44 : le scénario que joue l'écran (data/scenarios.csv). À choisir avant que l'écran n'entre dans
## l'arbre, ou par start_scenario ; il vaut pour chaque nouvelle partie, jusqu'au prochain choix.
var scenario_id: String = MatchFactory.POC_SCENARIO
var match_log: MatchLog = null
var picker: ActionPicker = ActionPicker.new()
## Le joueur dont on voit la main : le joueur face à l'IA, ou, à deux, celui que le moteur attend.
var viewer_index: int = 0
## Le joueur que joue l'IA, ou NO_AI. À choisir avant que l'écran n'entre dans l'arbre ; il vaut pour
## chaque nouveau match.
var ai_player_index: int = TOP_PLAYER
## Le dossier où chaque partie écrit son journal ; vide, aucun fichier (les tests). À choisir avant que
## l'écran n'entre dans l'arbre ; il vaut pour chaque nouveau match.
var log_directory: String = LOG_DIRECTORY
## Le fichier du journal de la partie en cours, ou null.
var log_file: MatchLogFile = null
## L'échelle de temps des animations (AnimationSettings) : 0, tout est instantané (les tests). À choisir
## avant que l'écran n'entre dans l'arbre ; ensuite, par animation_queue().time_scale.
var animation_time_scale: float = AnimationSettings.TIME_SCALE
## Le fichier des réglages (volumes) ; vide, aucun n'est lu ni écrit (les tests). À choisir avant que
## l'écran n'entre dans l'arbre.
var settings_path: String = AudioSettings.DEFAULT_PATH
## L'écran s'ouvre sur l'écran titre (T31). Le jeu lancé sans option le fait de lui-même
## (launches_on_title) ; les tests et les outils, qui posent l'écran eux-mêmes, le demandent ici, avant
## que l'écran n'entre dans l'arbre. Sinon, l'écran s'ouvre sur une partie.
var opens_on_title: bool = false
## Ferme le jeu (le menu, l'écran titre). Un test le remplace : il fermerait la suite de tests.
var quit_game: Callable = _quit

var _factory: MatchFactory = MatchFactory.new()
## Les textes des races, des traits et des allégeances, rechargés à chaque match avec data/.
var _glossary: CardGlossary = CardGlossary.new()
var _names: Array[String] = []
## Le joueur a vu la question de la réponse et choisi de répondre : elle ne revient qu'après la
## prochaine action.
var _response_answered: bool = false
## Le joueur a accepté le Têtard du terrain : il choisit son emplacement, la question ne revient qu'après
## la prochaine action.
var _token_accepted: bool = false
## Le dernier message d'erreur, effacé au prochain clic utile.
var _notice: String = ""
## La fenêtre de fin de match s'est ouverte : fermée, elle laisse voir le plateau final.
var _end_shown: bool = false
## L'IA du match, ou null à deux joueurs. Un test peut la remplacer après start_new_match.
var ai: AiPlayer = null
var _ai_timer: Timer
## L'IA réfléchit (son délai court) : le joueur attend.
var _ai_thinking: bool = false
## Le délai de l'IA s'est écoulé pendant une animation : elle joue quand la file a fini.
var _ai_waiting_for_queue: bool = false
## La file d'animations, et les animations elles-mêmes (le calque des cartes qui volent).
var _queue: AnimationQueue
var _animator: MatchAnimator
## L'image du match que montrent les zones pendant les animations, ou null : elles suivent le moteur.
var _shown_frame: DisplayFrame = null
## L'image de la dernière étape jouée par la file, ou null.
var _last_frame: DisplayFrame = null
## Un compteur d'objectif progresse pendant l'événement qui le fait monter (une mort…) : son étape, et
## sa ligne du journal, passent après celle de cet événement.
var _deferred_steps: Array[AnimationStep] = []
## Les compteurs d'objectif de la dernière image prise hors d'un report : l'étape de l'événement qui
## fait monter un compteur les montre encore (le compteur monte à l'écran après elle).
var _counters_before_progress: Array[int] = []
## Pourquoi l'IA ne peut plus jouer (un bug), ou vide.
var _ai_failure: String = ""

## Les deux mains, dans l'ordre des joueurs.
var _hand_rows: Array[HandRow] = []
## Les ressources et le compteur d'objectif de chaque joueur, dans l'ordre des joueurs.
var _counters: Array[PlayerCounters] = []
## Les deux moitiés du plateau, dans l'ordre des joueurs.
var _board_halves: Array[BoardHalf] = []
var _phase_bar: PhaseBar
var _side_panel: SidePanel
var _header: MatchHeader
var _resolution_zone: ResolutionZone
var _backdrop: TextureRect
var _response_panel: ModalPanel
var _response_label: Label
var _token_panel: ModalPanel
var _token_label: Label
## Le journal du combat en entier (le bouton du journal de l'en-tête).
var _log_panel: LogPanel
var _discard_panel: DiscardPanel
var _deck_order_panel: DeckOrderPanel
## L'écran d'avant-combat, et la configuration du match qu'il présente avant de le lancer.
var _pre_combat: PreCombatScreen
## T50 : l'écran d'équipement, la tenue des héros gardée tant que le jeu reste ouvert, et le MatchSetup
## que l'écran d'équipement règle : celui du combat présenté, ou une tenue hors combat (l'écran titre).
var _equipment: EquipmentScreen
var _outfit: HeroOutfit = HeroOutfit.new()
var _equipment_setup: MatchSetup = null
var _setup: MatchSetup = null
## L'écran titre (T31), et le joueur que joue l'IA quand on y choisit « Nouvelle partie » (celui choisi
## avant l'entrée dans l'arbre ; à deux joueurs, les Oiseaux).
var _title: TitleScreen
var _solo_ai_index: int = TOP_PLAYER
var _end_panel: ModalPanel
var _end_title: Label
var _end_label: Label
## T44 : l'or d'une escarmouche (cachés pour un autre match), et la phrase qui dit d'où il vient.
var _end_gold: Label
var _end_gold_detail: Label
## Le menu (Échap) : reprendre, nouvelle partie, l'écran titre, plein écran, les volumes, quitter.
var _menu_panel: ModalPanel
var _volume_controls: VolumeControls
## La question « Que voulez-vous faire ? », quand les éléments cliqués désignent plusieurs actions.
var _choice_panel: ModalPanel
var _choice_scroll: ScrollContainer
var _choice_box: VBoxContainer
var _choice_actions: Array[MatchAction] = []
## Le lanceur de chaque sort de la zone de résolution (l'événement spell_cast) : sa carte prend le cadre
## de son peuple.
var _casters: Dictionary[CardInstance, int] = {}
## L'élément survolé, que montre le panneau de droite : une carte, un commandant, une pile, des
## compteurs. Son texte suit l'état du match.
var _hovered: Control = null
## T29 : ce qui est verrouillé dans le panneau de droite (une carte, la fiche d'un commandant), ou null ; et
## la vue où il s'est vu en dernier (le liseré s'y dessine).
var _locked_content: Object = null
var _locked: Control = null
var _attack_arrow: AttackArrow
## L'attaque que montre la flèche tant qu'elle n'est pas finie : son attaquant et sa cible, ou null.
var _arrow_attacker: CardInstance = null
var _arrow_target: CardInstance = null
## L'attaque que montre encore la flèche qui s'efface : elle disparaît si une autre carte prend sa place.
var _arrow_shown_attacker: CardInstance = null
var _arrow_shown_target: CardInstance = null
var _sound: SoundPlayer
## Les effets de T19 : l'ambiance du terrain (sous les zones), les particules du combat (sous les
## animations), la transition entre les écrans (au-dessus de tout).
var _ambience: TerrainAmbience
var _particles: ParticleLayer
var _transition: ScreenTransition


func _ready() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	if arguments.has(TWO_PLAYERS_ARGUMENT):
		ai_player_index = NO_AI
	var asked_scenario: String = scenario_from_arguments(arguments)
	if asked_scenario != "":
		scenario_id = asked_scenario
	if ai_player_index != NO_AI:
		_solo_ai_index = ai_player_index
	_build_layout()
	if opens_on_title or launches_on_title(get_tree().current_scene == self, arguments):
		open_title()
	else:
		start_new_match(_initial_seed())


## Le jeu se ferme, ou l'écran quitte l'arbre : le fichier du journal se ferme avec lui.
func _exit_tree() -> void:
	_close_log_file()
	# Les cadres des cartes reviennent aux peuples du POC : ils ne suivent que le match affiché.
	ImageLibrary.show_peoples()


## Le jeu s'ouvre-t-il sur l'écran titre ? Oui quand l'écran est la scène principale (le jeu lancé
## normalement), sauf si la ligne de commande demande une partie (--deux-joueurs, --seed=…,
## --scenario=…) : elle commence aussitôt.
static func launches_on_title(is_main_scene: bool, arguments: PackedStringArray) -> bool:
	if not is_main_scene:
		return false
	for argument: String in arguments:
		if argument == TWO_PLAYERS_ARGUMENT or argument.begins_with(SEED_ARGUMENT):
			return false
		if argument.begins_with(SCENARIO_ARGUMENT):
			return false
	return true


## T44 : le scénario que demande la ligne de commande (--scenario=…), ou vide. On donne son id entier,
## ou son début (« embuscade » : l'embuscade des bandits) ; un nom inconnu est gardé tel quel : l'écran
## dira que ce scénario n'existe pas.
static func scenario_from_arguments(arguments: PackedStringArray) -> String:
	for argument: String in arguments:
		if not argument.begins_with(SCENARIO_ARGUMENT):
			continue
		var asked: String = argument.trim_prefix(SCENARIO_ARGUMENT)
		for playable: String in PLAYABLE_SCENARIOS:
			if asked != "" and playable.begins_with(asked):
				return playable
		return asked
	return ""


## L'écran titre (T31) : le match en cours s'arrête, la musique d'avant-combat repart du début.
func open_title() -> void:
	_reset_screen(true)
	_ambience.show_terrain("")
	_title.remember_scenario(scenario_id)
	_title.open()
	_sound.play_music(SoundTable.Sound.PRE_COMBAT_MUSIC)


func title_screen() -> TitleScreen:
	return _title


func is_title_open() -> bool:
	return _title.visible


## Monte un nouveau match du scénario de l'écran (scenario_id) avec cette graine. Contre l'IA, l'écran d'avant-combat le présente
## d'abord, et le joueur le lance (launch_combat) ; à deux joueurs, il se lance aussitôt. La musique
## repart du début, sauf `keep_music` : celle de l'écran titre continue sur l'avant-combat.
func start_new_match(new_seed: int, keep_music: bool = false) -> void:
	seed_value = new_seed
	_reset_screen(not keep_music)
	_setup = _factory.create_setup(scenario_id, new_seed)
	if _setup == null:
		_show_failure("Impossible de monter le match :\n" + "\n".join(_factory.errors))
		return
	# T50 : les héros arrivent avec ce que le joueur leur a fait porter (même en embuscade).
	var worn: ActionResult = _outfit.apply_to(_setup)
	if not worn.ok:
		push_warning("La tenue gardée est refusée : %s" % worn.reason)
	ImageLibrary.show_peoples(_people_names())
	_backdrop.texture = ImageLibrary.backdrop(_terrain_id())
	_ambience.show_terrain(_terrain_id())
	_particles.clear()
	if ai != null:
		_pre_combat.show_setup(_setup, _factory.scenario, _factory.terrain, _human_index())
		_sound.play_music(SoundTable.Sound.PRE_COMBAT_MUSIC)
	else:
		launch_combat()


## T44 : monte un nouveau match de ce scénario ; il devient celui de l'écran (« Nouvelle partie » le
## relance).
func start_scenario(new_scenario_id: String, new_seed: int, keep_music: bool = false) -> void:
	scenario_id = new_scenario_id
	start_new_match(new_seed, keep_music)


# --- L'écran d'équipement (T50) ----------------------------------------------------------------------


func equipment_screen() -> EquipmentScreen:
	return _equipment


func is_equipment_open() -> bool:
	return _equipment.visible


## La tenue des héros, gardée d'un combat à l'autre tant que le jeu reste ouvert.
func hero_outfit() -> HeroOutfit:
	return _outfit


## « Équipement », sur l'avant-combat : le joueur règle la tenue de ses héros pour le combat présenté.
## Le moteur refuse tout changement en embuscade : l'avant-combat n'y propose pas le bouton.
func open_equipment() -> void:
	if _setup == null or game != null or not _pre_combat.is_equipment_offered():
		return
	_equipment_setup = _setup
	_set_focus_under_equipment(false)
	_equipment.open(_setup, _human_index(), _backdrop.texture)


## « Équipement », sur l'écran titre : le joueur règle la tenue de ses héros hors combat, où l'on change
## librement (GDD, Quand changer). C'est par là qu'on se prépare à une embuscade. La tenue se règle sur
## un MatchSetup à part, qui ne sert à aucun match : celui de l'embuscade, avec ses héros ; l'écran
## d'équipement dit au moteur qu'on est hors combat (`out_of_combat`).
func open_title_equipment() -> void:
	if not _title.visible:
		return
	var factory := MatchFactory.new()
	var outfit_setup: MatchSetup = factory.create_setup(OUTFIT_SCENARIO, 0)
	if outfit_setup == null:
		push_warning("Impossible de préparer l'équipement : %s" % ", ".join(factory.errors))
		return
	var worn: ActionResult = _outfit.apply_to(outfit_setup)
	if not worn.ok:
		push_warning("La tenue gardée est refusée : %s" % worn.reason)
	_equipment_setup = outfit_setup
	_set_focus_under_equipment(false)
	_equipment.open(outfit_setup, RulesConfig.PLAYER_COUNT - 1 - _solo_ai_index, _title.backdrop().texture, true)


## L'écran d'équipement couvre l'avant-combat ou l'écran titre, qui restent affichés dessous : tant qu'il
## est ouvert, le clavier ne doit pas atteindre leurs boutons (Tab puis Entrée lancerait le combat sous
## lui).
func _set_focus_under_equipment(enabled: bool) -> void:
	var behavior: Control.FocusBehaviorRecursive = (
		Control.FOCUS_BEHAVIOR_INHERITED if enabled else Control.FOCUS_BEHAVIOR_DISABLED
	)
	_pre_combat.focus_behavior_recursive = behavior
	_title.focus_behavior_recursive = behavior


## L'écran d'équipement se referme : la tenue réglée est gardée pour les combats suivants, et
## l'avant-combat montre ce que les héros portent maintenant.
func _on_equipment_closed() -> void:
	_set_focus_under_equipment(true)
	if _equipment_setup == null:
		return
	_outfit.remember(_equipment_setup)
	var for_this_match: bool = _equipment_setup == _setup
	_equipment_setup = null
	if for_this_match and _pre_combat.visible:
		_pre_combat.show_setup(_setup, _factory.scenario, _factory.terrain, _human_index())
	elif _title.visible:
		_title.focus_equipment()


## Le nom du peuple de chaque camp du scénario monté, dans l'ordre des joueurs.
func _people_names() -> Array[String]:
	var names: Array[String] = []
	for side: ScenarioSide in _factory.scenario.sides:
		names.append(side.people)
	return names


## Remet l'écran à zéro avant une partie ou l'écran titre : plus de match, d'IA, d'animation, de
## fenêtre ni d'avant-combat ; la musique s'arrête si `stop_music`.
func _reset_screen(stop_music: bool) -> void:
	_response_answered = false
	_token_accepted = false
	_end_shown = false
	_notice = ""
	_ai_timer.stop()
	if stop_music:
		_sound.stop_music()
	_ai_thinking = false
	_ai_waiting_for_queue = false
	_queue.clear()
	_animator.clear()
	_deferred_steps.clear()
	_counters_before_progress.clear()
	_shown_frame = null
	_last_frame = null
	_ai_failure = ""
	_close_log_file()
	_attack_arrow.clear()
	_arrow_attacker = null
	_arrow_target = null
	_arrow_shown_attacker = null
	_arrow_shown_target = null
	_casters.clear()
	_hovered = null
	_set_lock_marker(_locked, false)
	_locked = null
	_locked_content = null
	ai = AiPlayer.new(ai_player_index) if ai_player_index != NO_AI else null
	_sound.ai_player_index = ai_player_index
	_side_panel.reset()
	_log_panel.clear()
	var panels: Array[ModalPanel] = [
		_response_panel, _token_panel, _log_panel, _discard_panel, _end_panel, _choice_panel, _deck_order_panel,
		_menu_panel,
	]
	for panel: ModalPanel in panels:
		panel.close()
	# La consigne du match passé ne reste pas affichée pendant la donne du nouveau.
	_phase_bar.show_instruction("")
	game = null
	_setup = null
	_pre_combat.visible = false
	_title.close()
	# T50 : un écran d'équipement resté ouvert se referme sans rien retenir.
	_equipment_setup = null
	_equipment.close()


## Lance le match présenté, dans la configuration choisie avant le combat.
func launch_combat() -> void:
	# T50 : pas sous l'écran d'équipement, qui règle encore ce match.
	if _setup == null or game != null or _equipment.visible:
		return
	_pre_combat.visible = false
	game = Match.new(_setup)
	_glossary.set_data(_factory.traits, _factory.races, _factory.allegiances)
	_names = _people_names()
	match_log = MatchLog.new(game, _names)
	_listen_to_events()
	var title: String = _factory.scenario.display_name
	if _factory.terrain != null:
		title += " — " + _factory.terrain.display_name
	_header.show_lines(_header_lines())
	_open_log_file(title)
	_sound.play_music(SoundTable.Sound.BATTLE_MUSIC)
	game.start()
	if ai != null:
		_play_ai(false)
	else:
		_play_queue()


## Clique l'élément de cette clé (ActionKeys), comme à la souris. Rend vrai si le clic a joué ou choisi
## quelque chose (une action, un élément choisi ou annulé), faux s'il n'y avait rien à faire.
func click_key(key: String) -> bool:
	if game == null or game.state.is_over() or _ai_thinking or is_animating():
		return false
	var before: Array[String] = picker.selected.duplicate()
	var action: MatchAction = picker.click(key)
	if action != null:
		perform(action)
		return true
	var useful: bool = picker.selected != before or picker.is_selected(key)
	_notice = "" if useful else "Rien à faire avec cet élément maintenant."
	_update_view()
	var undecided: Array[MatchAction] = picker.undecided_actions()
	if undecided.is_empty():
		_choice_panel.close()
	else:
		_open_choice(undecided)
	return useful


## Joue cette action du joueur par l'API du match, puis l'anime ; la file vide, l'écran montre le nouvel
## état. Contre l'IA, pendant son délai, l'écran n'anime que ce qui précède toute réponse possible,
## qu'elle ait à décider ou non. Rien ne se joue pendant une animation.
func perform(action: MatchAction) -> void:
	if game == null or _ai_thinking or is_animating():
		return
	var first_step: int = _queue.pending_count()
	var result: ActionResult = action.perform(game)
	_notice = "" if result.ok else result.reason
	_response_answered = false
	_token_accepted = false
	_flush_deferred_steps()
	if result.ok and ai != null and not game.state.is_over():
		_queue.hold_from(_steps_shown_during_ai_delay(action, first_step))
		_hold_view_for_ai()
	_play_queue()
	# T38 : une action jouée enlève le verrou, d'où qu'elle vienne (un clic, la liste du panneau de droite,
	# une fenêtre) ; on lit ensuite les cartes au survol. Les actions de l'IA ne passent pas par ici.
	if result.ok:
		unlock()
	action_performed.emit(action, result)


## Les animations n'ont pas fini : l'écran montre un instant passé du match, le joueur attend.
func is_animating() -> bool:
	return _queue.is_playing() or _queue.pending_count() > 0


## La file d'animations : son échelle de temps, ses étapes, et le signal moment_reached de ses
## animations (bruitages, particules).
func animation_queue() -> AnimationQueue:
	return _queue


## Le calque des animations (les cartes qui volent, les chiffres qui montent).
func animator() -> MatchAnimator:
	return _animator


func is_ai_thinking() -> bool:
	return _ai_thinking


## Termine tout de suite le délai de l'IA, sans l'attendre (les tests) : comme à la fin du délai, elle
## joue si le moteur l'attend, sinon le joueur reprend la main.
func finish_ai_thinking() -> void:
	if not _ai_thinking:
		return
	_ai_timer.stop()
	_on_ai_timer_timeout()


## Annule les éléments choisis, et la question « Que voulez-vous faire ? » si elle est ouverte.
func cancel_selection() -> void:
	_choice_panel.close()
	picker.cancel()
	_notice = ""
	if game != null:
		_update_view()


## Le joueur choisit de répondre : la question se ferme, il choisit son sort rapide.
func answer_response() -> void:
	_response_answered = true
	_response_panel.close()
	if game != null:
		_update_view()


func is_response_question_open() -> bool:
	return _response_panel.visible


## Le joueur accepte le Têtard du terrain : la question se ferme, il choisit son emplacement (les
## emplacements en surbrillance, ou la liste à droite).
func accept_token() -> void:
	_token_accepted = true
	_token_panel.close()
	if game != null:
		_update_view()


## Le joueur refuse le Têtard du terrain : le même passe que le bouton du bas.
func refuse_token() -> void:
	_token_panel.close()
	click_key(ActionKeys.PASS_BUTTON)


func is_token_question_open() -> bool:
	return _token_panel.visible


## La fenêtre du Têtard que propose le terrain.
func token_panel() -> ModalPanel:
	return _token_panel


func token_question_text() -> String:
	return _token_label.text


## Une fenêtre de décision est ouverte au milieu du plateau : la question de la réponse ou le Têtard.
func is_decision_window_open() -> bool:
	return _response_panel.visible or _token_panel.visible


## Ouvre le journal du combat, ou le referme (le bouton du journal de l'en-tête).
func toggle_log() -> void:
	_log_panel.toggle()


func is_log_open() -> bool:
	return _log_panel.visible


func log_panel() -> LogPanel:
	return _log_panel


func is_end_panel_open() -> bool:
	return _end_panel.visible


## La fenêtre où le joueur ordonne les cartes qu'il remet sur son deck.
func deck_order_panel() -> DeckOrderPanel:
	return _deck_order_panel


func pre_combat_screen() -> PreCombatScreen:
	return _pre_combat


func is_music_playing() -> bool:
	return _sound.is_music_playing()


## Les sons du jeu : la musique, les volumes, et les sons des moments de la file d'animations.
func sound_player() -> SoundPlayer:
	return _sound


## Les actions que propose la question « Que voulez-vous faire ? », vide si elle est fermée.
func choice_actions() -> Array[MatchAction]:
	if not _choice_panel.visible:
		return []
	return _choice_actions


## Répond à la question « Que voulez-vous faire ? » par cette action, si elle la propose.
func choose(action: MatchAction) -> void:
	if choice_actions().has(action):
		perform(action)


## Le message affiché après un clic qui ne mène à rien, ou une action refusée.
func notice_text() -> String:
	return _phase_bar.notice_text()


func response_question_text() -> String:
	return _response_label.text


## Ce que le moteur attend, en une phrase, sous le plateau.
func instruction_text() -> String:
	return _phase_bar.instruction_text()


## Le tour, le joueur actif et la phase, au-dessus de la consigne.
func phase_text() -> String:
	return _phase_bar.phase_text()


## Le journal du match, tel qu'il est affiché.
func log_text() -> String:
	return _side_panel.log_text()


## La vue d'un emplacement du plateau de ce joueur.
func slot_view(player_index: int, line: Board.Line, slot: int) -> CardView:
	return _board_halves[player_index].slot_view(line, slot)


## La flèche de l'attaque en cours, ou de la dernière, qui s'efface.
func attack_arrow() -> AttackArrow:
	return _attack_arrow


## La fenêtre de la question de la réponse.
func response_panel() -> ModalPanel:
	return _response_panel


## La durée du délai de l'IA en cours, ou du dernier.
func ai_delay_seconds() -> float:
	return _ai_timer.wait_time


## La main affichée de ce joueur : ses cartes si c'est le joueur attendu, leur dos sinon.
func hand_views(player_index: int) -> Array[CardView]:
	return _hand_rows[player_index].views()


func hand_row(player_index: int) -> HandRow:
	return _hand_rows[player_index]


## Les cartes affichées dans la zone de résolution.
func resolution_views() -> Array[CardView]:
	return _resolution_zone.views()


func resolution_zone() -> ResolutionZone:
	return _resolution_zone


## Le panneau de droite : la carte survolée, son texte, les actions et le journal.
func side_panel() -> SidePanel:
	return _side_panel


func phase_bar() -> PhaseBar:
	return _phase_bar


func header() -> MatchHeader:
	return _header


func board_half(player_index: int) -> BoardHalf:
	return _board_halves[player_index]


func counters(player_index: int) -> PlayerCounters:
	return _counters[player_index]


func discard_panel() -> DiscardPanel:
	return _discard_panel


func end_title_text() -> String:
	return _end_title.text


## La phrase de la fenêtre de fin, sous son titre.
func end_text() -> String:
	return _end_label.text


## T44 : l'or gagné ou perdu, dans la fenêtre de fin d'une escarmouche (« +30 or », « −25 or ») ; vide pour
## un autre match.
func end_gold_text() -> String:
	return _end_gold.text if _end_gold.visible else ""


## T44 : d'où vient cet or, et qu'il n'est pas gardé ; vide pour un autre match.
func end_gold_detail_text() -> String:
	return _end_gold_detail.text if _end_gold_detail.visible else ""


func end_panel() -> ModalPanel:
	return _end_panel


## Le texte de l'élément survolé, dans le panneau de droite.
func details_text() -> String:
	return _side_panel.details_text()


## Montre cet élément dans le panneau de droite, comme au survol de la souris : une carte, un
## commandant, une pile (CardView), une carte en grand (BigCardView), des compteurs (PlayerCounters).
## Pendant un verrou (T29), le panneau garde la carte verrouillée.
func hover(element: Control) -> void:
	_hovered = element
	_show_hovered()


## T29 : verrouille cet élément dans le panneau de droite, comme un clic : le survol d'autres cartes ne le
## change plus. Ce qui n'a rien à lire (un emplacement vide, un dos, une pile, des compteurs) ne se
## verrouille pas : le clic enlève seulement le verrou d'avant.
func lock(element: Control) -> void:
	if is_locked():
		_drop_lock()
	_hovered = element
	var content: Object = lock_content_of(element)
	if content != null:
		_locked = element
		_locked_content = content
		_side_panel.show_lock(true)
	_show_hovered()


## T29 : enlève le verrou ; le panneau garde la carte qu'il montre jusqu'au prochain survol.
func unlock() -> void:
	if _locked_content == null:
		return
	# La carte qui ne se voit plus (un instant, pendant une animation) reste dans le panneau telle quelle.
	_hovered = _find_locked_view()
	_drop_lock()
	_show_hovered()


func is_locked() -> bool:
	return _locked_content != null


## La vue de la carte verrouillée (le liseré s'y dessine), ou null.
func locked_view() -> Control:
	return _find_locked_view() if is_locked() else null


## Ce qu'un élément verrouillé garde dans le panneau : sa carte, la fiche de son commandant ; null s'il
## n'a rien à lire (un emplacement vide, le dos d'une carte cachée, une pile, des compteurs).
static func lock_content_of(element: Control) -> Object:
	if element == null or not is_instance_valid(element):
		return null
	var view: CardView = element as CardView
	if view != null:
		if view.mode == CardView.Mode.CARD:
			return view.card
		if view.mode == CardView.Mode.COMMANDER and view.commander != null:
			return view.commander.data
		return null
	var big: BigCardView = element as BigCardView
	if big != null and big.mode == BigCardView.Mode.CARD:
		return big.card
	return null


## Ouvre la défausse de ce joueur en grand, comme un clic sur sa pile.
func open_discard(player_index: int) -> void:
	if game == null:
		return
	var clickable: Dictionary[String, bool] = picker.clickable_keys()
	var highlight: Callable = func(key: String) -> CardView.Highlight: return _highlight_of(key, clickable)
	_discard_panel.show_discard(game, game.state.players[player_index], _names[player_index], highlight)


func open_menu() -> void:
	_volume_controls.refresh()
	_menu_panel.open()


func is_menu_open() -> bool:
	return _menu_panel.visible


## Les volumes de la musique et des effets, dans le menu.
func volume_controls() -> VolumeControls:
	return _volume_controls


func _input(event: InputEvent) -> void:
	TouchGesture.note(event)
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F11:
		WindowMode.toggle()
		get_viewport().set_input_as_handled()
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_release_on_click(click.position)
		return
	var right_click: bool = click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT
	var escape: bool = event.is_action_pressed("ui_cancel")
	if not right_click and not escape:
		return
	if _equipment.visible:
		_equipment.close()
	elif _title.visible:
		# L'écran titre n'a pas de menu : Échap ferme ses réglages ou son choix du combat, sans rien ouvrir.
		_title.close_settings()
		_title.close_scenarios()
	elif _menu_panel.visible:
		_menu_panel.close()
	elif _log_panel.visible:
		_log_panel.close()
	elif _choice_panel.visible:
		cancel_selection()
	elif _discard_panel.visible:
		_discard_panel.close()
	elif _side_panel.is_glossary_popup_pinned():
		_side_panel.release_glossary_popup()
	elif not picker.selected.is_empty():
		cancel_selection()
	elif is_locked():
		unlock()
	elif escape:
		open_menu()
	else:
		return
	get_viewport().set_input_as_handled()


## T29 : un clic du bouton gauche, avant d'aller à ce qu'il touche, relâche la fenêtre épinglée d'un nom,
## et enlève le verrou s'il tombe hors du panneau de droite (on y lit la carte verrouillée : son texte
## défile, ses noms se cliquent ; une action choisie dans sa liste, une fois jouée, l'enlève : perform).
## Puis le clic garde son effet : sur une carte, il la verrouille à son tour s'il n'a rien à y faire
## (T38) ; sur un nom, il épingle sa fenêtre.
func _release_on_click(where: Vector2) -> void:
	_side_panel.release_glossary_popup()
	if not _side_panel.get_global_rect().has_point(where):
		unlock()


## La molette au-dessus du plateau fait défiler le texte du panneau de droite (l'élément survolé, ou
## verrouillé).
func _gui_input(event: InputEvent) -> void:
	var wheel: InputEventMouseButton = event as InputEventMouseButton
	if wheel == null or not wheel.pressed:
		return
	if wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_side_panel.scroll_details(1)
		accept_event()
	elif wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
		_side_panel.scroll_details(-1)
		accept_event()


## Un nouvel état : de nouvelles actions, et la question « Que voulez-vous faire ? » est fermée.
## Pendant le délai de l'IA, le joueur n'a aucune action.
func _refresh() -> void:
	_choice_panel.close()
	if ai != null:
		viewer_index = _human_index()
	elif game.awaited_player() >= 0:
		viewer_index = game.awaited_player()
	var actions: Array[MatchAction] = []
	if not _ai_thinking:
		actions = ActionCatalog.legal_actions(game, viewer_index)
	picker = ActionPicker.new(actions, game)
	_update_view()


## Contre l'IA, le joueur joue l'autre camp.
func _human_index() -> int:
	return RulesConfig.PLAYER_COUNT - 1 - ai_player_index


## Après une action du joueur : l'IA prend son délai. Le joueur n'a plus d'action, et l'écran ne
## montre pas ce qui suit le premier point de réponse avant la fin du délai : qu'elle ait à décider ou
## non, il est le même.
func _hold_view_for_ai() -> void:
	_start_ai_delay()
	_choice_panel.close()
	_response_panel.close()
	_token_panel.close()
	picker = ActionPicker.new()
	_update_highlights()
	_update_bar()
	_update_choices()


func _start_ai_delay(seconds: float = AI_DELAY_SECONDS) -> void:
	_ai_thinking = true
	_ai_timer.start(seconds)


## La fin du délai : la file anime ce qu'elle retenait, puis l'IA joue si le moteur l'attend. Si une
## animation joue encore, l'IA attend qu'elle finisse.
func _on_ai_timer_timeout() -> void:
	if _queue.is_busy():
		_ai_waiting_for_queue = true
		return
	_ai_thinking = false
	_queue.release()
	_play_ai(true)


## L'IA joue tant que le moteur l'attend. Passer ne se voit pas : elle passe aussitôt. Avant une
## action qui se voit, elle prend son délai, sauf s'il vient de s'écouler (`delay_spent`) ; un délai
## plus long si elle vient d'attaquer. Puis l'écran montre le nouvel état ; le joueur a la main si le
## moteur l'attend.
func _play_ai(delay_spent: bool) -> void:
	var spent: bool = delay_spent
	var delay: float = AI_DELAY_SECONDS
	var played: int = 0
	while not game.state.is_over() and game.awaited_player() == ai_player_index:
		if played == MAX_AI_ACTIONS_AT_ONCE:
			_stop_ai("elle a joué %d actions d'affilée" % played)
			break
		var action: MatchAction = ai.choose_action(game)
		if action == null:
			_stop_ai("elle n'a aucune action")
			break
		var seen: bool = action.kind != MatchAction.Kind.PASS
		if seen and not spent:
			_start_ai_delay(delay)
			break
		var result: ActionResult = action.perform(game)
		played += 1
		if seen:
			delay = AI_ATTACK_DELAY_SECONDS if _is_attack(action) else AI_DELAY_SECONDS
		action_performed.emit(action, result)
		if not result.ok:
			_stop_ai("« %s » refusée (%s)" % [ActionLabels.of(action, game), result.reason])
			break
		spent = spent and not seen
	if played > 0 and not _ai_thinking:
		# Elle ne réfléchit plus : le temps de ses animations, la consigne le dit, sans dire encore ce que
		# le moteur attend ensuite.
		_phase_bar.show_instruction(INSTRUCTION_AI_PLAYED % _names[ai_player_index])
	_play_queue()


static func _is_attack(action: MatchAction) -> bool:
	return action.kind in [MatchAction.Kind.ATTACK, MatchAction.Kind.CHOOSE_NEW_TARGET]


## L'IA ne peut plus jouer : un bug, que la simulation aurait dû trouver. L'écran le dit au lieu de
## rester figé ; une nouvelle partie reste possible.
func _stop_ai(reason: String) -> void:
	_ai_failure = "L'IA ne peut plus jouer : %s. C'est un bug à étudier (graine %d)." % [reason, seed_value]
	push_error(_ai_failure)
	if log_file != null:
		log_file.write_line(_ai_failure)


## Le fichier du journal de la partie qui commence : un en-tête (scénario, graine, IA, place des
## commandants choisie avant le combat, date), puis chaque ligne du journal, dès qu'elle arrive.
func _open_log_file(title: String) -> void:
	_close_log_file()
	if log_directory == "":
		return
	var started_at: Dictionary = Time.get_datetime_dict_from_system()
	var header: Array[String] = ["Praedoria — journal de partie", title, "Graine : %d" % seed_value]
	header.append("IA : %s" % _names[ai_player_index] if ai != null else "Deux joueurs sur le même écran")
	for player: PlayerState in game.state.players:
		if player.has_commanders():
			header.append("%s : %s (front), %s (arrière)." % [
				_names[player.index], player.commander_on(Board.Line.FRONT).data.display_name,
				player.commander_on(Board.Line.BACK).data.display_name,
			])
	header.append("Partie lancée le %s." % MatchLogFile.date_text(started_at))
	log_file = MatchLogFile.create(log_directory, seed_value, started_at, header)
	if log_file != null:
		match_log.line_added.connect(log_file.write_line)
		print("Journal de la partie : %s" % ProjectSettings.globalize_path(log_file.path))


func _close_log_file() -> void:
	if log_file != null:
		log_file.close()
		log_file = null


## L'affichage suit l'état du moteur ; pendant les animations, les zones montrent l'image de l'étape en
## cours (display_frame) et seuls les surbrillances, la consigne et les choix suivent.
func _update_view() -> void:
	if not is_animating():
		for player_index: int in RulesConfig.PLAYER_COUNT:
			_update_player(player_index)
		_resolution_zone.show_zone(game, _casters)
		_update_attack_arrow()
	_update_highlights()
	_update_bar()
	_update_choices()
	_update_panels()
	_show_hovered()


# --- Événements ------------------------------------------------------------------------------------


## L'écran écoute le journal du match et les événements du moteur qu'il anime (ANIMATED_EVENTS) : chaque
## émission passe par _receive_event. Le journal s'est abonné au moteur juste avant : il traduit chaque
## événement au moment où le moteur l'émet (une entité est nommée à sa place de ce moment), et sa ligne
## arrive à l'écran avant l'événement du moteur qui l'a produite.
func _listen_to_events() -> void:
	_listen(match_log.line_added)
	for event_name: StringName in ANIMATED_EVENTS:
		_listen(Signal(game.events, event_name))


## Chaque émission de ce signal passe par _receive_event, sous le nom du signal, avec ses arguments.
func _listen(source: Signal) -> void:
	source.connect(func(...args: Array) -> void: _receive_event(source.get_name(), args))


## Le point d'entrée unique des événements côté écran : chacun de ceux que l'écran écoute passe par ici,
## dans l'ordre où le moteur l'émet, et entre dans la file d'animations avec l'image du match à cet
## instant. La file ne joue qu'une fois l'action du moteur finie (_play_queue) : l'écran ne relit jamais
## un moteur au milieu d'une action.
func _receive_event(event: StringName, args: Array) -> void:
	var frame: DisplayFrame = null if event == &"line_added" else DisplayFrame.capture(game, _glossary)
	if frame != null and event != &"objective_progressed":
		_hold_counters_until_progress(frame)
	var step: AnimationStep = _queue.push(event, args, frame)
	if event == &"objective_progressed":
		_defer_with_its_log_line(step)
	elif event != &"line_added":
		_flush_deferred_steps()


## Le compteur d'objectif progresse pendant l'événement qui le fait monter, avant que l'écran ne le
## reçoive : son étape et sa ligne du journal attendent l'étape de cet événement (la créature meurt à
## l'écran, puis le compteur monte).
func _defer_with_its_log_line(step: AnimationStep) -> void:
	var pending: Array[AnimationStep] = _queue.pending()
	var index: int = pending.find(step)
	if index > 0 and pending[index - 1].is_log_line():
		_queue.take(pending[index - 1])
		_deferred_steps.append(pending[index - 1])
	_queue.take(step)
	_deferred_steps.append(step)


## L'image de l'événement qui a fait monter un compteur (reporté) montre ce compteur d'avant ; une
## autre image devient la référence des compteurs.
func _hold_counters_until_progress(frame: DisplayFrame) -> void:
	var held: bool = false
	for step: AnimationStep in _deferred_steps:
		if step.event == &"objective_progressed" and _counters_before_progress.size() == frame.objective_counters.size():
			var player_index: int = step.args[0]
			frame.objective_counters[player_index] = _counters_before_progress[player_index]
			held = true
	if not held:
		_counters_before_progress = frame.objective_counters.duplicate()


## Les étapes reportées rejoignent la file. Une fois montré, le compteur qui a progressé devient la
## valeur d'avant pour sa prochaine progression.
func _flush_deferred_steps() -> void:
	for step: AnimationStep in _deferred_steps:
		_queue.append(step)
		if step.event == &"objective_progressed":
			var player_index: int = step.args[0]
			if player_index < _counters_before_progress.size():
				_counters_before_progress[player_index] = step.args[1]
	_deferred_steps.clear()


## Joue la file d'animations. Pendant qu'elle joue, le joueur n'a aucune action.
func _play_queue() -> void:
	_flush_deferred_steps()
	if not _queue.is_instant() and _queue.is_busy() and not _queue.is_playing():
		_lock_input()
	_queue.play()


## Plus aucune action pour le joueur, le temps des animations.
func _lock_input() -> void:
	picker = ActionPicker.new()
	_choice_panel.close()
	_update_highlights()
	_update_bar()
	_update_choices()


## Contre l'IA, après cette action du joueur (ses étapes commencent à `first_step` dans la file) : le
## nombre d'étapes de la file que l'écran anime pendant le délai de l'IA. Toutes celles qui précèdent
## le premier point de réponse (RESPONSE_POINT_EVENTS), lui compris ; aucune pour un passe.
func _steps_shown_during_ai_delay(action: MatchAction, first_step: int) -> int:
	if action.kind == MatchAction.Kind.PASS:
		return first_step
	var pending: Array[AnimationStep] = _queue.pending()
	for index: int in range(first_step, pending.size()):
		if RESPONSE_POINT_EVENTS.has(pending[index].event):
			return index + 1
	return pending.size()


## Joue une étape de la file : la ligne du journal s'affiche, la flèche suit l'attaque, puis l'animation
## de l'événement (en un temps nul à l'échelle de temps 0).
func _play_step(step: AnimationStep) -> void:
	if step.frame != null:
		_last_frame = step.frame
	match step.event:
		&"line_added":
			_side_panel.add_log_line(step.args[0])
			_log_panel.add_line(step.args[0])
			return
		&"spell_cast":
			_casters[step.args[1]] = step.args[0]
		&"attack_declared", &"attack_retargeted":
			_aim_arrow(step.args[1], step.args[2], step.frame)
		&"attack_ended":
			_vanish_arrow()
	await _animator.animate(step)


## L'attaquant bondit, ou l'attaque est ratée : la flèche a fini de servir, elle s'efface vite (elle ne
## traverse pas les animations qui suivent ni le texte du bandeau).
func _on_animation_moment(moment: AnimationMoment) -> void:
	if moment.name in [AnimationMoment.ATTACK_LUNGE, AnimationMoment.ATTACK_MISSED]:
		_vanish_arrow()


## La flèche de l'attaque s'efface vite : l'attaque se joue, ou elle est finie.
func _vanish_arrow() -> void:
	_arrow_attacker = null
	_arrow_target = null
	_attack_arrow.vanish(_queue.seconds(AnimationSettings.ARROW_FADE_SECONDS))


## La file s'est arrêtée. Vide, l'écran rattrape le moteur ; retenue par la barrière (le délai de l'IA),
## l'écran montre l'image de la dernière étape jouée. Si le délai de l'IA s'est écoulé pendant les
## animations, elle joue après un court instant : que la barrière retienne la suite ou non (la suite
## n'existe que si l'IA n'a pas de réponse), le moment où elle joue est le même (T09).
func _on_queue_idle() -> void:
	if game == null:
		return
	if _queue.is_holding():
		if _last_frame != null:
			display_frame(_last_frame)
		_update_view()
	else:
		_shown_frame = null
		_last_frame = null
		_refresh()
	if _ai_waiting_for_queue:
		_ai_waiting_for_queue = false
		var pause: float = _queue.seconds(AnimationSettings.AI_PAUSE_AFTER_ANIMATION_SECONDS)
		if pause > 0.0:
			_ai_timer.start(pause)
		else:
			_on_ai_timer_timeout()


## Les zones montrent cette image du match (pendant les animations) : mains, plateau, compteurs, zone de
## résolution, bandeau de phase.
func display_frame(frame: DisplayFrame) -> void:
	_shown_frame = frame
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var player: PlayerState = frame.state.players[player_index]
		var objective_text: String = _factory.scenario.sides[player_index].objective_description()
		_counters[player_index].show_player(
			game, player, _names[player_index], objective_text, frame.objective_counters[player_index]
		)
		_hand_rows[player_index].show_hand(game, player, player_index == viewer_index)
		_board_halves[player_index].show_player(game, player, frame.faces)
	_resolution_zone.show_cards(game, frame.state.resolution_zone, _casters)
	_phase_bar.show_phase(frame.state, _names)
	_clear_misleading_arrow()
	_update_highlights()
	_show_hovered()


## L'image affichée, de nouveau (une animation a caché une carte le temps de son mouvement).
func redisplay() -> void:
	if _shown_frame != null:
		display_frame(_shown_frame)


## L'image du match que montrent les zones pendant les animations, ou null.
func shown_frame() -> DisplayFrame:
	return _shown_frame


## Ce que secoue la secousse de l'écran (une mort) : le décor, le plateau, les mains, les compteurs, le
## bandeau, la zone de résolution, les animations et la flèche.
func shaken_nodes() -> Array[Control]:
	var nodes: Array[Control] = [_backdrop, _ambience, _phase_bar, _resolution_zone, _particles, _animator, _attack_arrow]
	for player_index: int in RulesConfig.PLAYER_COUNT:
		nodes.append_array([_board_halves[player_index], _hand_rows[player_index], _counters[player_index]])
	return nodes


# --- Plateau ---------------------------------------------------------------------------------------


func _update_player(player_index: int) -> void:
	var player: PlayerState = game.state.players[player_index]
	var objective_text: String = _factory.scenario.sides[player_index].objective_description()
	_counters[player_index].show_player(game, player, _names[player_index], objective_text)
	_hand_rows[player_index].show_hand(game, player, player_index == viewer_index)
	_board_halves[player_index].show_player(game, player)


## Une attaque est déclarée, ou rejouée sur une nouvelle cible : la flèche part de l'attaquant vers elle,
## à leurs places de l'instant de l'événement (`frame`).
func _aim_arrow(attacker: CardInstance, target: CardInstance, frame: DisplayFrame) -> void:
	_arrow_attacker = attacker
	_arrow_target = target
	_arrow_shown_attacker = attacker
	_arrow_shown_target = target
	_attack_arrow.point(
		_frame_view_of(frame, attacker), _frame_view_of(frame, target), _queue.seconds(AnimationSettings.ARROW_SECONDS)
	)


## Pendant les animations, la flèche qui s'efface disparaît dès qu'une autre carte prend la place qu'elle
## désigne (la ligne arrière a avancé).
func _clear_misleading_arrow() -> void:
	if not _attack_arrow.visible or _attack_arrow.is_pointing() or _arrow_shown_attacker == null:
		return
	if (
		_shows_another_card(_attack_arrow.from_view, _arrow_shown_attacker)
		or _shows_another_card(_attack_arrow.to_view, _arrow_shown_target)
	):
		_attack_arrow.clear()


## La vue de l'emplacement de cette entité dans cette image du match (ou dans le moteur, sans image), ou
## null si elle n'y est pas sur le plateau.
func _frame_view_of(frame: DisplayFrame, entity: CardInstance) -> CardView:
	if frame == null:
		return _board_view_of(entity)
	var place: BoardPlace = frame.place_of(entity)
	if place == null:
		return null
	return slot_view(frame.owner_of(entity), place.line, place.slot)


## Avec le plateau affiché, la flèche d'une attaque qui attend (une réponse, une nouvelle cible) suit
## l'attaquant et la cible là où ils sont (Repli dans le Grand-Étang…). Elle s'efface quand l'attaque se
## joue à l'écran (_vanish_arrow) : au bond de l'attaquant, à l'attaque ratée, ou à la fin de l'attaque.
func _update_attack_arrow() -> void:
	if _arrow_attacker == null:
		return
	_attack_arrow.follow(_board_view_of(_arrow_attacker), _board_view_of(_arrow_target))


## La carte a quitté le plateau, et une autre est sur sa dernière place (la ligne arrière a avancé) : la
## flèche qui s'attarderait là désignerait cette autre carte. Elle s'efface donc aussitôt.
static func _shows_another_card(view: Control, entity: CardInstance) -> bool:
	var card_view: CardView = view as CardView
	return card_view != null and card_view.card != null and card_view.card != entity


## La vue de l'emplacement où est cette entité, ou null si elle n'est plus sur le plateau.
func _board_view_of(entity: CardInstance) -> CardView:
	var place: BoardPlace = ActionLabels.place_of(game, entity)
	if place == null:
		return null
	return slot_view(game.owner_index_of(entity), place.line, place.slot)


## Les éléments qui ont une clé (la main du joueur affiché, les emplacements et les commandants) sont
## en surbrillance s'ils sont choisis ou cliquables ; une carte de la main qui ne peut rien faire est
## grisée.
func _update_highlights() -> void:
	var clickable: Dictionary[String, bool] = picker.clickable_keys()
	var viewer_hand: Array[CardView] = _hand_rows[viewer_index].keyed_views()
	var keyed_views: Array[CardView] = viewer_hand.duplicate()
	for half: BoardHalf in _board_halves:
		keyed_views.append_array(half.keyed_views())
	# Une fenêtre de décision attend sa réponse : les clics sur le plateau et la main ne jouent rien, rien
	# n'y est donc en surbrillance (la main reste éclaircie là où une carte peut servir).
	var framed: Dictionary[String, bool] = clickable
	if _is_decision_asked():
		framed = {}
	for view: CardView in keyed_views:
		view.set_highlight(_highlight_of(view.key, framed))
	for view: CardView in viewer_hand:
		var usable: bool = picker.is_source(view.key) or clickable.has(view.key) or picker.is_selected(view.key)
		view.set_dimmed(not usable)
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var any_clickable: bool = false
		for card: CardInstance in game.state.players[player_index].discard:
			any_clickable = any_clickable or clickable.has(ActionKeys.card(card))
		var highlight: CardView.Highlight = CardView.Highlight.CLICKABLE if any_clickable else CardView.Highlight.NONE
		_board_halves[player_index].discard_view().set_highlight(highlight)
	_update_swap_buttons(clickable)


## Le bouton d'échange des commandants n'apparaît qu'au joueur affiché, quand le moteur lui propose
## l'échange : pendant sa phase de combat, une fois par tour (T20). Le temps des animations et du délai de
## l'IA, qui retirent ses actions au joueur, il reste montré (mais ne se clique pas) tant que l'écran
## montre encore sa phase de combat : il ne clignote pas à chaque attaque.
func _update_swap_buttons(clickable: Dictionary[String, bool]) -> void:
	var offered: bool = clickable.has(ActionKeys.SWAP_BUTTON)
	var shown_state: MatchState = _shown_frame.state if _shown_frame != null else game.state
	var waiting: bool = (
		(is_animating() or _ai_thinking)
		and shown_state.phase == MatchState.Phase.COMBAT
		and shown_state.active_player_index == viewer_index
	)
	for player_index: int in RulesConfig.PLAYER_COUNT:
		var half: BoardHalf = _board_halves[player_index]
		var is_viewer: bool = player_index == viewer_index
		half.show_swap(is_viewer and (offered or (waiting and half.is_swap_shown())), is_viewer and offered)


func _highlight_of(key: String, clickable: Dictionary[String, bool]) -> CardView.Highlight:
	if key == "":
		return CardView.Highlight.NONE
	if picker.is_selected(key):
		return CardView.Highlight.SELECTED
	if clickable.has(key):
		return CardView.Highlight.CLICKABLE
	return CardView.Highlight.NONE


# --- Bandeau de phase et liste des choix -----------------------------------------------------------


## Pendant les animations, le bandeau montre la phase de l'image affichée (display_frame), et la consigne
## reste celle d'avant l'action (ou dit que l'IA réfléchit, puis qu'elle a joué) : elle ne dit pas l'état
## du moteur avant son heure (le match fini, la main rendue au joueur).
func _update_bar() -> void:
	var state: MatchState = game.state
	var animating: bool = is_animating()
	if not animating:
		var decider: String = ""
		if not state.is_over() and not _ai_thinking and viewer_index != state.active_player_index:
			decider = _names[viewer_index]
		_phase_bar.show_phase(state, _names, decider)
	if _ai_thinking or not animating:
		_phase_bar.show_instruction(_instruction())
	_phase_bar.show_notice(_notice)
	_phase_bar.show_buttons(picker, game)
	# Une fenêtre de décision attend sa réponse : ses boutons seuls y répondent.
	if _is_decision_asked():
		_phase_bar.disable_buttons()


## Ce que le moteur attend, en une phrase. Pendant le délai de l'IA, rien ne dit si le moteur
## l'attend : elle réfléchit, qu'elle ait une réponse ou non.
func _instruction() -> String:
	if ai != null and not game.state.is_over():
		if _ai_thinking:
			return INSTRUCTION_AI_THINKING % _names[ai_player_index]
		if game.awaited_player() == ai_player_index:
			return _ai_failure
	var who: String = _names[viewer_index]
	match game.awaited_decision():
		MatchState.Decision.PLAY:
			if game.state.phase == MatchState.Phase.COMBAT:
				return INSTRUCTION_COMBAT % who
			return INSTRUCTION_MAIN % who
		MatchState.Decision.RESPOND:
			return INSTRUCTION_RESPOND % who
		MatchState.Decision.PHASE_WINDOW:
			return INSTRUCTION_PHASE_WINDOW % who
		MatchState.Decision.TERRAIN_TOKEN:
			# Seul un terrain propose un jeton : il y en a donc un.
			if _is_token_asked():
				return INSTRUCTION_TOKEN_OFFERED % [who, _factory.terrain.display_name]
			return INSTRUCTION_TOKEN_PLACE % who
		MatchState.Decision.NEW_ATTACK_TARGET:
			return INSTRUCTION_NEW_TARGET % [ActionLabels.entity_name(game, game.pending_attacker(), viewer_index), who]
		MatchState.Decision.HAND_DISCARD:
			return INSTRUCTION_HAND_DISCARD % [who, RulesConfig.MAX_HAND_SIZE, game.pending_hand_discards()]
		MatchState.Decision.EFFECT_DISCARD:
			return INSTRUCTION_EFFECT_DISCARD % who
		MatchState.Decision.DECK_ORDER:
			if game.can_put_under_deck():
				return INSTRUCTION_DECK_TOP % who
			if game.keeps_one_on_top() and game.cards_to_put_back().size() > 1:
				return INSTRUCTION_DECK_KEEP_ONE % who
			return INSTRUCTION_DECK_ORDER % who
	return INSTRUCTION_OVER


## Que cliquer, sous la consigne, et les actions à choisir, dans le panneau de droite.
func _update_choices() -> void:
	var listed: Array[MatchAction] = []
	var hint: String = ""
	if game.state.is_over():
		pass # La consigne le dit déjà.
	elif _ai_thinking:
		pass # La consigne dit déjà que l'IA réfléchit.
	elif is_animating():
		pass # Le temps des animations, rien à cliquer.
	elif not picker.selected.is_empty():
		listed = picker.candidates()
		# Court : la consigne est au-dessus, dans la même boîte, et « Annuler » est sur le bouton.
		hint = "Cliquez une cible en surbrillance, ou recliquez l'élément choisi pour valider."
	elif _is_decision_asked():
		# Avant « Répondre » ou « Accepter », rien d'autre ne décide : ni la liste, ni le plateau.
		hint = DECISION_WINDOW_HINT
	elif LISTED_DECISIONS.has(game.awaited_decision()):
		listed = picker.actions
		hint = "Cliquez un élément en surbrillance, ou choisissez à droite."
	else:
		hint = "Cliquez une carte, une entité ou un commandant en surbrillance."
	_phase_bar.show_hint(hint)
	_side_panel.show_choices(listed, game)


## Les fenêtres attendent la fin des animations : la fin du match, la question de la réponse.
func _update_panels() -> void:
	if is_animating():
		return
	var state: MatchState = game.state
	if state.is_over():
		_response_panel.close()
		_token_panel.close()
		_deck_order_panel.close()
		if state.outcome == MatchState.Outcome.VICTORY:
			# T28 : la même phrase que le journal, à un joueur comme à deux.
			_end_label.text = MatchLog.victory_text(_names[state.winner_index])
			var lost: bool = ai != null and state.winner_index == ai_player_index
			_end_title.text = DEFEAT_TITLE if lost else VICTORY_TITLE
		else:
			_end_title.text = DRAW_TITLE
			_end_label.text = "Match nul : c'est un bug à étudier (graine %d)." % seed_value
		_show_end_gold()
		if not _end_shown:
			_end_shown = true
			# Le journal, au-dessus des autres fenêtres, cacherait la fin : il se rouvre ensuite (« Voir le
			# plateau »).
			_log_panel.close()
			_transition.dissolve(_queue.seconds(ParticleSettings.END_TRANSITION_SECONDS))
			_end_panel.open()
		return
	var decision: MatchState.Decision = game.awaited_decision()
	if _is_response_asked():
		_open_decision(_response_panel, _response_label, _response_question(decision), ScreenLayout.RESPONSE_WINDOW)
	else:
		_response_panel.close()
	_update_token_panel()
	_update_deck_order_panel(decision)


## T44 : la fenêtre de fin d'une escarmouche contre l'IA dit l'or gagné ou perdu (GDD, Enjeu ;
## SkirmishStakes) : l'adversaire du joueur détrousse, et le match a un vainqueur. Sinon, rien.
func _show_end_gold() -> void:
	var state: MatchState = game.state
	var loot: Objective = game.objective_of(ai_player_index) if ai != null else null
	var staked: bool = loot != null and loot.counts_thieves() and state.outcome == MatchState.Outcome.VICTORY
	_end_gold.visible = staked
	_end_gold_detail.visible = staked
	if not staked:
		return
	var won: bool = state.winner_index != ai_player_index
	var gold: int = SkirmishStakes.gold(won, loot.counter)
	_end_gold.text = (GOLD_GAINED_TEXT if gold >= 0 else GOLD_LOST_TEXT) % absi(gold)
	_end_gold.add_theme_color_override("font_color", PixelTheme.GOLD if gold >= 0 else PixelTheme.RED)
	var detail: String = GOLD_DEFEAT_DETAIL
	if won:
		detail = GOLD_VICTORY_DETAIL % [RulesConfig.SKIRMISH_VICTORY_GOLD, RulesConfig.SKIRMISH_GOLD_LOST_PER_LOOT, loot.counter]
	_end_gold_detail.text = detail + "\n" + GOLD_NOT_KEPT_TEXT


## Le joueur affiché peut répondre (à une action, ou dans une fenêtre de phase) et n'a pas encore choisi
## « Répondre » : la question est posée au milieu du plateau.
func _is_response_asked() -> bool:
	return (
		game.awaited_decision() in [MatchState.Decision.RESPOND, MatchState.Decision.PHASE_WINDOW]
		and not _ai_thinking and game.awaited_player() == viewer_index and not _response_answered
	)


## Le terrain propose son Têtard au joueur affiché, qui ne l'a pas encore accepté.
func _is_token_asked() -> bool:
	return (
		game.awaited_decision() == MatchState.Decision.TERRAIN_TOKEN and not _ai_thinking
		and game.awaited_player() == viewer_index and not _token_accepted
	)


## Une fenêtre de décision attend la réponse du joueur affiché (elle s'ouvre dès que la file
## d'animations est vide) : la question de la réponse ou le Têtard du terrain.
func _is_decision_asked() -> bool:
	return _is_response_asked() or _is_token_asked()


## Le terrain propose son Têtard au joueur affiché : la question s'ouvre au milieu du plateau, jusqu'à ce
## qu'il l'accepte (il choisit alors l'emplacement) ou la refuse.
func _update_token_panel() -> void:
	if _is_token_asked():
		var terrain: String = _factory.terrain.display_name if _factory.terrain != null else "terrain"
		_open_decision(_token_panel, _token_label, TOKEN_QUESTION % terrain, ScreenLayout.TOKEN_WINDOW)
	else:
		_token_panel.close()


## Ouvre une fenêtre de décision avec cette question : à son rectangle (`base`), ou plus haute si la
## question ne tient pas dans ses lignes, toujours centrée sur le plateau.
func _open_decision(panel: ModalPanel, label: Label, question: String, base: Rect2i) -> void:
	label.text = question
	var text_width: int = base.size.x - 2 * ScreenLayout.WINDOW_FRAME_CORNER
	var needed: int = (
		2 * ScreenLayout.WINDOW_FRAME_CORNER + PixelTheme.wrapped_height(question, text_width)
		+ 2 * ModalPanel.SEPARATION + RESPONSE_BUTTON_SIZE.y
	)
	needed += needed % 2
	panel.move_box(ScreenLayout.decision_window(Vector2i(base.size.x, maxi(base.size.y, needed))))
	panel.open()


## La question posée au joueur qui peut répondre : à une attaque, elle dit qui attaque qui.
func _response_question(decision: MatchState.Decision) -> String:
	if decision == MatchState.Decision.PHASE_WINDOW:
		return PHASE_WINDOW_QUESTION % _phase_bar.phase_text()
	var attack: String = _pending_attack_text()
	if attack == "":
		return RESPONSE_QUESTION
	return ATTACK_RESPONSE_QUESTION % attack


## L'attaque qui attend une réponse, vue par le joueur affiché : « Saigneur Milan (adverse, front 2)
## attaque Crapaud à Peau Toxique (arrière 2) » ; vide s'il n'y en a pas.
func _pending_attack_text() -> String:
	var attacker: CardInstance = game.pending_attacker()
	if attacker == null:
		return ""
	return "%s attaque %s" % [
		ActionLabels.entity_name(game, attacker, viewer_index),
		ActionLabels.entity_name(game, game.pending_attack_target(), viewer_index),
	]


## Le joueur ordonne les cartes qu'il regarde dans leur fenêtre, ouverte tant que le moteur attend
## cet ordre ; elle garde les numéros déjà choisis. Elle s'ouvre sur des cartes à lire, que son clic
## numérote : le verrou d'avant tombe (T29), le survol les montre dans le panneau de droite.
func _update_deck_order_panel(decision: MatchState.Decision) -> void:
	var ordering: bool = (
		decision == MatchState.Decision.DECK_ORDER and not _ai_thinking and game.awaited_player() == viewer_index
	)
	if not ordering:
		_deck_order_panel.close()
	elif not _deck_order_panel.visible:
		unlock()
		_deck_order_panel.show_cards(
			game, game.cards_to_put_back(), viewer_index, game.can_put_under_deck(), game.keeps_one_on_top()
		)


# --- Clics ----------------------------------------------------------------------------------------


func _on_view_clicked(view: CardView) -> void:
	if game == null:
		return
	# T29 : le clic verrouille la carte dans le panneau de droite, même pendant les animations ou une
	# fenêtre de décision (on la lit) ; puis il garde son effet habituel. T38 : s'il joue ou choisit
	# quelque chose, le verrou tombe aussitôt (on survole ensuite les cibles pour les lire).
	lock(view)
	if is_animating():
		return
	for player_index: int in RulesConfig.PLAYER_COUNT:
		if view == _board_halves[player_index].discard_view():
			open_discard(player_index)
			return
	# Une fenêtre de décision attend sa réponse : la souris passe autour d'elle pour lire les cartes, ses
	# clics ne jouent rien.
	if view.key == "" or is_decision_window_open():
		return
	if click_key(view.key):
		unlock()


func _on_discard_card_clicked(view: CardView) -> void:
	_discard_panel.close()
	lock(view)
	# Ouverte sous une fenêtre de décision, la défausse se regarde seulement.
	if is_decision_window_open():
		return
	if click_key(view.key):
		unlock()


## T38 : dans la fenêtre du Grand-Duc, le clic numérote la carte (un choix) : il ne la verrouille pas, et
## le verrou d'avant (un appui long) tombe. Le panneau la montre ; le survol montre les autres.
func _on_deck_order_card_clicked(view: BigCardView) -> void:
	unlock()
	hover(view)


## T30 : un doigt est resté posé sur une carte (main, plateau, commandant, zone de résolution, défausse,
## fenêtre du Grand-Duc) : elle se verrouille dans le panneau de droite, et rien ne se joue (on lit une carte
## adverse sans l'attaquer). Les fenêtres restent ouvertes.
func _on_view_long_pressed(view: Control) -> void:
	if game != null:
		lock(view)


func _on_view_hovered(view: Control) -> void:
	_sound.play_hover(view)
	hover(view)


## Le panneau de droite montre l'élément verrouillé (T29), sinon le dernier survolé, dans l'état du
## moment. La carte verrouillée qui ne se voit plus un instant (elle bondit, elle vole) reste dans le
## panneau telle quelle ; une fois les animations finies, si elle n'est plus à l'écran (jouée, morte), le
## verrou tombe et le panneau la garde telle qu'il l'a montrée en dernier, jusqu'au prochain survol.
func _show_hovered() -> void:
	if game == null:
		return
	if is_locked():
		var view: Control = _find_locked_view()
		_follow_lock(view)
		if view != null:
			_show_element(view)
		elif not is_animating():
			_drop_lock()
			_hovered = null
		return
	_show_element(_hovered)


## Montre cet élément dans le panneau de droite : une carte ou un commandant en grand avec son texte, une
## pile (la carte du dessus de la défausse), le détail des compteurs. Le dos d'une carte cachée et un
## emplacement vide n'y changent rien.
func _show_element(element: Control) -> void:
	if element == null or not is_instance_valid(element) or not element.is_inside_tree():
		return
	var view: CardView = element as CardView
	if view != null:
		_show_card_view(view)
		return
	var big: BigCardView = element as BigCardView
	if big != null and big.card != null:
		var text: String = CardText.of_card(game, big.card, _glossary, false)
		_side_panel.show_card(game, big.card, viewer_index, false, text)
		return
	var shown_counters: PlayerCounters = element as PlayerCounters
	if shown_counters != null:
		_side_panel.show_text_only(shown_counters.details_text())


## La vue qui montre ce qui est verrouillé : la dernière où il s'est vu s'il y est encore, sinon celle où
## il est maintenant (la main s'est décalée, la zone de résolution s'est redessinée, la créature a changé
## de ligne) ; null s'il ne se voit nulle part.
func _find_locked_view() -> Control:
	if _shows_locked_content(_locked):
		return _locked
	for view: Control in _lockable_views():
		if _shows_locked_content(view):
			return view
	return null


func _shows_locked_content(view: Control) -> bool:
	return view != null and is_instance_valid(view) and view.is_inside_tree() and lock_content_of(view) == _locked_content


## Les vues où une carte verrouillée peut se trouver : le plateau, les mains, la zone de résolution, et la
## défausse ou la fenêtre du Grand-Duc ouvertes.
func _lockable_views() -> Array[Control]:
	var views: Array[Control] = []
	for half: BoardHalf in _board_halves:
		for view: CardView in half.views():
			views.append(view)
	for hand: HandRow in _hand_rows:
		for view: CardView in hand.views():
			views.append(view)
	for view: CardView in _resolution_zone.views():
		views.append(view)
	if _discard_panel.visible:
		for view: CardView in _discard_panel.card_views():
			views.append(view)
	if _deck_order_panel.visible:
		for view: BigCardView in _deck_order_panel.card_views():
			views.append(view)
	return views


## Le liseré passe sur la vue où se voit la carte verrouillée ; il s'efface de la vue d'avant, et de la
## place qui un instant ne la montre pas.
func _follow_lock(view: Control) -> void:
	if view != _locked:
		_set_lock_marker(_locked, false)
		if view != null:
			_locked = view
	_set_lock_marker(_locked, view != null)


## Plus de verrou : ni liseré, ni cadenas.
func _drop_lock() -> void:
	_set_lock_marker(_locked, false)
	_locked = null
	_locked_content = null
	_side_panel.show_lock(false)


## Le liseré du verrou sur cette vue (une mini-carte ou une carte de la fenêtre du Grand-Duc).
static func _set_lock_marker(element: Control, locked: bool) -> void:
	if element == null or not is_instance_valid(element):
		return
	var view: CardView = element as CardView
	if view != null:
		view.set_locked(locked)
		return
	var big: BigCardView = element as BigCardView
	if big != null:
		big.set_locked(locked)


func _show_card_view(view: CardView) -> void:
	match view.mode:
		CardView.Mode.CARD:
			# La face de la vue, et pendant les animations le texte de l'image affichée : jamais l'état
			# du moteur avant son heure (les PV d'après le coup, la réponse cachée de l'IA).
			var text: String = view.details_text()
			if _shown_frame != null and view.in_play and _shown_frame.texts.has(view.card):
				text = _shown_frame.texts[view.card]
			_side_panel.show_card(game, view.card, view.owner_index, view.in_play, text, view.face())
		CardView.Mode.COMMANDER:
			_side_panel.show_commander(view.commander, view.commander_line, view.owner_index, view.details_text())
		CardView.Mode.PILE:
			if view.pile_top_visible and not view.pile_cards.is_empty():
				_side_panel.show_card(game, view.pile_cards[-1], view.owner_index, false, view.details_text())
			else:
				_side_panel.show_text_only(view.details_text())


## Le match n'a pas pu être monté : l'écran le dit, et ne propose plus rien.
func _show_failure(message: String) -> void:
	picker = ActionPicker.new()
	_side_panel.clear_choices()
	_phase_bar.disable_buttons()
	_header.show_lines([])
	_phase_bar.show_instruction(message)


func _on_pass_response() -> void:
	_response_panel.close()
	click_key(ActionKeys.PASS_BUTTON)


## L'en-tête du match : le scénario, puis le terrain et la graine.
func _header_lines() -> Array[String]:
	var place: String = _factory.terrain.display_name + " · " if _factory.terrain != null else ""
	return [_factory.scenario.display_name, "%sgraine %d" % [place, seed_value]]


## Le terrain du match, pour son décor ; vide sans terrain.
func _terrain_id() -> String:
	if _factory.terrain != null:
		return _factory.terrain.id
	return _factory.scenario.terrain_id if _factory.scenario != null else ""


static func _initial_seed() -> int:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(SEED_ARGUMENT):
			return argument.trim_prefix(SEED_ARGUMENT).to_int()
	return randi() % MAX_RANDOM_SEED


# --- Construction de l'écran ----------------------------------------------------------------------


## Chaque zone à sa place du gabarit, de l'arrière vers l'avant : le décor, le plateau, la zone de
## résolution, les mains, les compteurs, le bandeau de phase et la consigne, l'en-tête, le panneau de
## droite, puis les fenêtres.
func _build_layout() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = Vector2(ScreenLayout.SCREEN_SIZE)
	theme = PixelTheme.theme()
	clip_contents = true
	_backdrop = TextureRect.new()
	_backdrop.position = Vector2(ScreenLayout.BACKDROP_POSITION)
	_backdrop.size = Vector2(ScreenLayout.BACKDROP_SIZE)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.texture = ImageLibrary.backdrop(CardIds.SWAMP_TERRAIN)
	add_child(_backdrop)
	_ambience = TerrainAmbience.new(self)
	add_child(_ambience)
	_hand_rows.resize(RulesConfig.PLAYER_COUNT)
	_counters.resize(RulesConfig.PLAYER_COUNT)
	_board_halves.resize(RulesConfig.PLAYER_COUNT)
	_add_board_half(TOP_PLAYER, [Board.Line.BACK, Board.Line.FRONT], 0)
	_add_board_half(BOTTOM_PLAYER, [Board.Line.FRONT, Board.Line.BACK], 2)
	_resolution_zone = ResolutionZone.new(_glossary)
	_resolution_zone.card_hovered.connect(_on_view_hovered)
	_resolution_zone.card_clicked.connect(_on_view_clicked)
	_resolution_zone.card_long_pressed.connect(_on_view_long_pressed)
	add_child(_resolution_zone)
	for player_index: int in RulesConfig.PLAYER_COUNT:
		_add_hand_row(player_index)
	_add_counters(TOP_PLAYER, true)
	_add_counters(BOTTOM_PLAYER, false)
	_phase_bar = PhaseBar.new()
	_phase_bar.top_player_index = TOP_PLAYER
	_phase_bar.cancel_clicked.connect(cancel_selection)
	_phase_bar.key_clicked.connect(click_key)
	add_child(_phase_bar)
	_header = MatchHeader.new()
	_header.menu_requested.connect(open_menu)
	_header.log_requested.connect(toggle_log)
	add_child(_header)
	# Les particules passent au-dessus du plateau et des mains, sous les cartes qui volent et les chiffres.
	_particles = ParticleLayer.new(self)
	add_child(_particles)
	# Les cartes qui volent passent au-dessus du plateau et des mains, sous les fenêtres.
	_queue = AnimationQueue.new()
	_queue.time_scale = animation_time_scale
	_queue.player = _play_step
	_queue.idle.connect(_on_queue_idle)
	_queue.moment_reached.connect(_on_animation_moment)
	_queue.moment_reached.connect(_particles.on_moment)
	add_child(_queue)
	for hand: HandRow in _hand_rows:
		hand.animation_queue = _queue
	_animator = MatchAnimator.new(self, _queue, _glossary)
	add_child(_animator)
	_side_panel = SidePanel.new(_glossary)
	_side_panel.zoom().animation_queue = _queue
	_side_panel.action_chosen.connect(perform)
	add_child(_side_panel)
	_build_panels()
	# Sous les fenêtres, même la question de la réponse qui porte souvent sur cette attaque : au milieu du
	# plateau, son texte reste lisible, et la flèche se voit autour d'elle.
	_attack_arrow = AttackArrow.new()
	add_child(_attack_arrow)
	move_child(_attack_arrow, _response_panel.get_index())
	_pre_combat = PreCombatScreen.new()
	_pre_combat.launch_requested.connect(_launch_with_transition)
	_pre_combat.equipment_requested.connect(open_equipment)
	add_child(_pre_combat)
	_sound = SoundPlayer.new(settings_path)
	add_child(_sound)
	_queue.moment_reached.connect(_sound.play_moment)
	_build_menu()
	# L'écran titre couvre tout, le menu compris ; seule la transition passe devant lui.
	_title = TitleScreen.new(_sound, TerrainAmbience.new(self))
	_title.set_scenarios(PLAYABLE_SCENARIOS, _scenario_names(PLAYABLE_SCENARIOS))
	_title.new_match_requested.connect(_on_title_new_match)
	_title.two_players_requested.connect(_on_title_two_players)
	_title.quit_requested.connect(_request_quit)
	_title.equipment_requested.connect(open_title_equipment)
	add_child(_title)
	# T50 : l'écran d'équipement s'ouvre depuis l'avant-combat ou depuis l'écran titre : il les couvre tous deux.
	_equipment = EquipmentScreen.new()
	_equipment.closed.connect(_on_equipment_closed)
	add_child(_equipment)
	_transition = ScreenTransition.new()
	add_child(_transition)
	_ai_timer = Timer.new()
	_ai_timer.one_shot = true
	_ai_timer.timeout.connect(_on_ai_timer_timeout)
	add_child(_ai_timer)
	_sound.watch_buttons(self)


func _add_hand_row(player_index: int) -> void:
	var hand := HandRow.new(_glossary)
	hand.card_clicked.connect(_on_view_clicked)
	hand.card_hovered.connect(_on_view_hovered)
	hand.card_long_pressed.connect(_on_view_long_pressed)
	add_child(hand)
	_hand_rows[player_index] = hand


func _add_counters(player_index: int, at_top: bool) -> void:
	var shown := PlayerCounters.new(at_top)
	shown.hovered.connect(_on_view_hovered)
	add_child(shown)
	_counters[player_index] = shown


## La moitié du plateau de ce joueur, ses lignes de haut en bas à l'écran, à partir de cette rangée du
## gabarit.
func _add_board_half(player_index: int, lines: Array[Board.Line], first_row: int) -> void:
	var half := BoardHalf.new(lines, first_row, _glossary)
	half.view_clicked.connect(_on_view_clicked)
	half.view_hovered.connect(_on_view_hovered)
	half.view_long_pressed.connect(_on_view_long_pressed)
	half.swap_clicked.connect(click_key.bind(ActionKeys.SWAP_BUTTON))
	add_child(half)
	_board_halves[player_index] = half


func _build_panels() -> void:
	_response_panel = _decision_panel(ScreenLayout.RESPONSE_WINDOW)
	_response_label = _decision_text(_response_panel, ScreenLayout.RESPONSE_WINDOW)
	var response_buttons: Array[Button] = _response_panel.add_buttons(["Répondre", "Passer"], RESPONSE_BUTTON_SIZE)
	response_buttons[0].pressed.connect(answer_response)
	response_buttons[1].pressed.connect(_on_pass_response)
	_token_panel = _decision_panel(ScreenLayout.TOKEN_WINDOW)
	_token_label = _decision_text(_token_panel, ScreenLayout.TOKEN_WINDOW)
	var token_buttons: Array[Button] = _token_panel.add_buttons(TOKEN_BUTTONS, RESPONSE_BUTTON_SIZE)
	token_buttons[0].pressed.connect(accept_token)
	token_buttons[1].pressed.connect(refuse_token)
	_discard_panel = DiscardPanel.new(_glossary)
	_discard_panel.card_clicked.connect(_on_discard_card_clicked)
	_discard_panel.card_hovered.connect(_on_view_hovered)
	_discard_panel.card_long_pressed.connect(_on_view_long_pressed)
	add_child(_discard_panel)
	_end_panel = ModalPanel.new()
	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_override("font", PixelTheme.title_font())
	_end_title.add_theme_font_size_override("font_size", PixelTheme.BIG_TITLE_FONT_SIZE)
	_end_title.add_theme_color_override("font_color", PixelTheme.GOLD)
	_end_panel.content.add_child(_end_title)
	_end_label = _end_panel.add_text("")
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_gold = _end_panel.add_text("")
	_end_gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_gold.visible = false
	_end_gold_detail = _end_panel.add_text("")
	_end_gold_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_gold_detail.add_theme_color_override("font_color", PixelTheme.TEXT_MUTED)
	_end_gold_detail.visible = false
	var end_buttons: Array[Button] = _end_panel.add_buttons(["Voir le plateau", "Nouvelle partie"])
	end_buttons[0].pressed.connect(_end_panel.close)
	end_buttons[1].pressed.connect(_on_new_match_pressed)
	add_child(_end_panel)
	_choice_panel = ModalPanel.new("Que voulez-vous faire ?")
	_choice_scroll = ScrollContainer.new()
	_choice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_choice_panel.content.add_child(_choice_scroll)
	_choice_box = VBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", CHOICE_SEPARATION)
	_choice_scroll.add_child(_choice_box)
	_choice_panel.add_buttons(["Annuler"])[0].pressed.connect(cancel_selection)
	add_child(_choice_panel)
	_deck_order_panel = DeckOrderPanel.new(_glossary)
	_deck_order_panel.confirmed.connect(_on_deck_order_confirmed)
	_deck_order_panel.put_under_requested.connect(_on_deck_put_under_requested)
	_deck_order_panel.card_hovered.connect(_on_view_hovered)
	_deck_order_panel.card_clicked.connect(_on_deck_order_card_clicked)
	_deck_order_panel.card_long_pressed.connect(_on_view_long_pressed)
	add_child(_deck_order_panel)
	_log_panel = LogPanel.new()
	add_child(_log_panel)


## Une fenêtre de décision, compacte, posée au milieu du plateau à ce rectangle : sans voile (la question
## porte sur le plateau, qui reste lisible autour d'elle), elle laisse passer la souris autour de sa
## boîte.
func _decision_panel(rect: Rect2i) -> ModalPanel:
	var panel := ModalPanel.new()
	panel.place_at(rect, ScreenLayout.WINDOW_FRAME_CORNER)
	panel.set_dimmed(false)
	panel.let_mouse_through()
	add_child(panel)
	return panel


## Le texte de la question d'une fenêtre de décision ; ses boutons viendront en bas.
static func _decision_text(panel: ModalPanel, rect: Rect2i) -> Label:
	var label: Label = panel.add_text("", rect.size.x - 2 * ScreenLayout.WINDOW_FRAME_CORNER)
	panel.add_spacer()
	return label


## Le menu, au-dessus de tout (l'écran d'avant-combat compris, sous l'écran titre, qui n'en a pas) : une
## colonne de boutons, et les volumes de la musique et des effets avant « Quitter le jeu ».
func _build_menu() -> void:
	_menu_panel = ModalPanel.new(MENU_TITLE, Rect2i(Vector2i.ZERO, ScreenLayout.SCREEN_SIZE))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", ModalPanel.SEPARATION)
	_menu_panel.content.add_child(column)
	var actions: Array[Callable] = [
		_menu_panel.close, _on_new_match_pressed, _on_back_to_title_pressed, WindowMode.toggle, _request_quit,
	]
	for index: int in MENU_ITEMS.size():
		var button := Button.new()
		button.text = MENU_ITEMS[index]
		button.custom_minimum_size = Vector2(MENU_BUTTON_SIZE)
		button.pressed.connect(actions[index])
		column.add_child(button)
	_volume_controls = VolumeControls.new(_sound)
	column.add_child(_volume_controls)
	column.move_child(_volume_controls, column.get_child_count() - 2)
	add_child(_menu_panel)


func _quit() -> void:
	get_tree().quit()


## « Quitter », dans le menu ou sur l'écran titre.
func _request_quit() -> void:
	quit_game.call()


## L'ordre choisi dans la fenêtre : l'écran joue l'action du moteur qui remet les cartes ainsi.
func _on_deck_order_confirmed(order: Array[CardInstance]) -> void:
	for action: MatchAction in picker.actions:
		if action.kind == MatchAction.Kind.PUT_BACK_ON_DECK and action.order == order:
			perform(action)
			return


## T44, « Mettre dessous » : l'écran joue l'action du moteur qui met la carte regardée sous le deck.
func _on_deck_put_under_requested() -> void:
	for action: MatchAction in picker.actions:
		if action.kind == MatchAction.Kind.PUT_UNDER_DECK:
			perform(action)
			return


## La question « Que voulez-vous faire ? » : un bouton par action ; au-delà de la hauteur permise, la
## liste défile.
func _open_choice(actions: Array[MatchAction]) -> void:
	_choice_actions = actions
	for child: Node in _choice_box.get_children():
		_choice_box.remove_child(child)
		child.queue_free()
	var first_button: Button = null
	var height: int = 0
	for action: MatchAction in actions:
		var button := Button.new()
		button.text = ActionLabels.of(action, game)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var text_height: int = PixelTheme.wrapped_height(button.text, ScreenLayout.DIALOG_TEXT_WIDTH - CHOICE_TEXT_MARGIN)
		var button_height: int = text_height + int(PixelTheme.button_box("normal").get_minimum_size().y)
		button.custom_minimum_size = Vector2(ScreenLayout.DIALOG_TEXT_WIDTH, button_height)
		button.pressed.connect(choose.bind(action))
		_choice_box.add_child(button)
		height += button_height + CHOICE_SEPARATION
		if first_button == null:
			first_button = button
	_choice_scroll.custom_minimum_size = Vector2(
		ScreenLayout.DIALOG_TEXT_WIDTH + CHOICE_SCROLLBAR_ROOM, mini(height - CHOICE_SEPARATION, CHOICE_LIST_MAX_HEIGHT)
	)
	_choice_panel.open()
	# Le clavier ne doit pas presser, sous la question, un bouton cliqué avant elle.
	first_button.grab_focus()


func _on_new_match_pressed() -> void:
	_transition.dissolve(_queue.seconds(ParticleSettings.NEW_MATCH_TRANSITION_SECONDS))
	start_new_match(randi() % MAX_RANDOM_SEED)


## « Lancer le combat » : l'écran d'avant-combat se défait sur le plateau (T19), le match se lance.
func _launch_with_transition() -> void:
	_transition.dissolve(_queue.seconds(ParticleSettings.LAUNCH_TRANSITION_SECONDS))
	launch_combat()


## « Nouvelle partie », puis un combat, sur l'écran titre (T44) : il se défait sur l'avant-combat de ce
## scénario, contre l'IA, sur la même musique.
func _on_title_new_match(chosen_scenario: String) -> void:
	_transition.dissolve(_queue.seconds(ParticleSettings.TITLE_TRANSITION_SECONDS))
	ai_player_index = _solo_ai_index
	start_scenario(chosen_scenario, randi() % MAX_RANDOM_SEED, true)


## Le nom de chaque scénario, lu dans data/scenarios.csv, pour les boutons de l'écran titre ; son id s'il
## n'y est pas.
static func _scenario_names(scenario_ids: Array[String]) -> Array[String]:
	var scenarios: Array[ScenarioData] = ScenarioLoader.new().load_file(MatchFactory.SCENARIOS_PATH)
	var names: Array[String] = []
	for wanted: String in scenario_ids:
		var found: ScenarioData = ScenarioLoader.find(scenarios, wanted)
		names.append(found.display_name if found != null else wanted)
	return names


## « À deux joueurs » sur l'écran titre : il se défait sur le plateau d'une partie à deux, aussitôt
## lancée : le match du POC, comme avant T44.
func _on_title_two_players() -> void:
	_transition.dissolve(_queue.seconds(ParticleSettings.TITLE_TRANSITION_SECONDS))
	ai_player_index = NO_AI
	start_scenario(MatchFactory.POC_SCENARIO, randi() % MAX_RANDOM_SEED, true)


## « Écran titre », dans le menu : la partie s'arrête, l'écran titre revient sous la transition.
func _on_back_to_title_pressed() -> void:
	_transition.dissolve(_queue.seconds(ParticleSettings.TITLE_TRANSITION_SECONDS))
	open_title()


## La transition entre les écrans (T19).
func screen_transition() -> ScreenTransition:
	return _transition


## Les particules du combat et l'ambiance du terrain (T19).
func particle_layer() -> ParticleLayer:
	return _particles


func terrain_ambience() -> TerrainAmbience:
	return _ambience
