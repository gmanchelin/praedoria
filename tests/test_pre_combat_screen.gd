extends GutTest
## PreCombatScreen (T10) : avant le match, l'écran présente au joueur la prédiction de l'Oracle sur
## l'objectif adverse, sa condition de victoire, qui joue en premier, ses commandants (qu'il peut
## échanger) et ceux de l'adversaire. Tout vient des données du scénario.

const BATRACHIANS: int = 0
const BIRDS: int = 1
const SEED: int = 42

var factory: MatchFactory
var setup: MatchSetup
var pre_combat: PreCombatScreen
var launches: int = 0


func before_each() -> void:
	factory = MatchFactory.new()
	setup = factory.create_poc_setup(SEED)
	assert_not_null(setup, ", ".join(factory.errors))
	pre_combat = PreCombatScreen.new()
	add_child_autofree(pre_combat)
	launches = 0
	pre_combat.launch_requested.connect(func() -> void: launches += 1)
	pre_combat.show_setup(setup, factory.scenario, factory.terrain, BATRACHIANS)


func test_the_screen_presents_the_scenario_and_its_seed() -> void:
	assert_true(pre_combat.visible)
	assert_eq(pre_combat.title_text(), "L'invasion du Grand-Étang — Marécage")


## La prédiction de l'Oracle sur l'objectif adverse, chiffres compris, en italique et entre guillemets,
## à côté de son portrait.
func test_the_oracle_predicts_the_opponent_objective() -> void:
	var prediction: String = "Les serres ne quitteront pas l’étang avant d’avoir fauché 8 des nôtres."
	assert_eq(pre_combat.oracle_text(), "« %s »" % prediction)
	assert_true(pre_combat.is_oracle_text_italic())
	assert_not_null(pre_combat.portrait())
	assert_eq(pre_combat.portrait().get_size(), Vector2(64, 64))


## Le portrait de l'Oracle est celui de data/images/portraits/crapaud_oracle.png (T37), pas une image
## provisoire.
func test_the_oracle_shows_his_portrait_from_the_portraits_folder() -> void:
	assert_false(ImageLibrary.is_placeholder(pre_combat.portrait()), "le portrait de l'Oracle existe")
	assert_same(pre_combat.portrait(), ImageLibrary.portrait("crapaud_oracle", ImageLibrary.BATRACHIANS))


func test_the_player_reads_his_victory_condition_in_plain_words() -> void:
	assert_eq(pre_combat.objective_heading(), "Votre condition de victoire : Contenir l'invasion")
	assert_eq(pre_combat.objective_text(), factory.scenario.sides[BATRACHIANS].objective_description())
	assert_string_contains(pre_combat.objective_text(), "3 compteurs Paix = victoire.")


func test_the_screen_says_who_plays_first() -> void:
	assert_eq(pre_combat.first_player_text(), "Peuple des Prédateurs Aériens joue en premier.")


## Chaque commandant (T22) : son nom, puis l'effet de la ligne de front et celui de la ligne arrière,
## toujours dans cet ordre, chacun après le nom de sa ligne.
func test_the_player_sees_his_commanders_and_their_effects() -> void:
	var texts: Array[String] = pre_combat.own_commander_texts()
	assert_eq(texts.size(), 2)
	assert_eq(texts[0], "\n".join([
		"Torita, Shogun Kaeru",
		"Ligne de front : Engager : invoquez un jeton Têtard 0/0 (1 PV), ou détruisez un jeton Têtard pour piocher une carte.",
		"Ligne arrière : Engager : vos Batraciens en jeu gagnent +1/+1 jusqu'à votre prochain tour.",
	]))
	assert_eq(texts[1], "\n".join([
		"Litoria, Prêtresse du Grand-Étang",
		"Ligne de front : Engager : piochez une carte, puis défaussez une carte.",
		"Ligne arrière : Engager : soignez 2 PV à l'une de vos créatures.",
	]))


## T22 : l'effet de la ligne où commence chaque commandant est en blanc, l'autre en gris ; l'échange les
## inverse.
func test_the_effect_of_the_starting_line_is_white_and_the_other_grey() -> void:
	assert_eq(_effect_colors(pre_combat.own_commander_colors()[0]), [PixelTheme.TEXT, PixelTheme.TEXT_MUTED], "le commandant de front")
	assert_eq(_effect_colors(pre_combat.own_commander_colors()[1]), [PixelTheme.TEXT_MUTED, PixelTheme.TEXT], "le commandant arrière")
	assert_eq(_effect_colors(pre_combat.opponent_commander_colors()[0]), [PixelTheme.TEXT, PixelTheme.TEXT_MUTED])
	assert_eq(_effect_colors(pre_combat.opponent_commander_colors()[1]), [PixelTheme.TEXT_MUTED, PixelTheme.TEXT])
	pre_combat.swap_commanders()
	assert_string_starts_with(pre_combat.own_commander_texts()[1], "Torita")
	assert_eq(_effect_colors(pre_combat.own_commander_colors()[1]), [PixelTheme.TEXT_MUTED, PixelTheme.TEXT], "Torita, passé derrière")


## GDD : les effets des deux commandants adverses, que l'Oracle ne révèle pas avant cet écran.
func test_the_player_sees_the_opponent_commanders_and_their_effects() -> void:
	assert_eq(pre_combat.opponent_heading(), "Commandants adverses : Peuple des Prédateurs Aériens")
	var texts: Array[String] = pre_combat.opponent_commander_texts()
	assert_eq(texts.size(), 2)
	assert_string_starts_with(texts[0], "Eprex, Seigneur des Serres\nLigne de front : Engager : l'une de vos créatures")
	assert_string_starts_with(texts[1], "Bubos, Grand-Duc Stratège\nLigne de front : Engager : regardez les 3 cartes")
	assert_string_contains(texts[1], "\nLigne arrière : Engager : une créature adverse a −1")


## Les commandants des deux camps commencent à la même hauteur, quelle que soit la longueur de la
## prédiction ou de l'objectif au-dessus.
func test_both_columns_of_commanders_start_at_the_same_height() -> void:
	await wait_process_frames(2)
	var tops: Array[float] = pre_combat.commander_tops()
	assert_eq(tops[0], tops[1])


func test_the_player_swaps_his_commanders_before_the_combat() -> void:
	pre_combat.swap_commanders()
	assert_eq(setup.front_commanders[BATRACHIANS].id, "pretresse_du_grand_etang")
	assert_eq(setup.back_commanders[BATRACHIANS].id, "general_batracien")
	assert_eq(setup.front_commanders[BIRDS].id, "seigneur_des_serres", "ceux de l'adversaire ne bougent pas")
	var texts: Array[String] = pre_combat.own_commander_texts()
	assert_string_starts_with(texts[0], "Litoria, Prêtresse du Grand-Étang\nLigne de front : Engager : piochez une carte")
	assert_string_starts_with(texts[1], "Torita, Shogun Kaeru\nLigne de front : Engager : invoquez")


## T41 : un scénario peut interdire l'échange avant le combat (une embuscade). Le bouton disparaît, et
## l'échange ne se fait pas même si on le demande.
func test_no_swap_is_offered_when_the_scenario_forbids_it() -> void:
	assert_true(pre_combat.is_swap_offered(), "le scénario du POC le permet")
	setup.pre_combat_swap_allowed = false
	pre_combat.show_setup(setup, factory.scenario, factory.terrain, BATRACHIANS)
	assert_false(pre_combat.is_swap_offered())
	pre_combat.swap_commanders()
	assert_eq(setup.front_commanders[BATRACHIANS].id, "general_batracien", "rien n'a bougé")
	assert_string_starts_with(pre_combat.own_commander_texts()[0], "Torita, Shogun Kaeru\n")


## T41 : un camp peut n'avoir aucun commandant (les bandits). L'écran s'affiche sans eux, et le dit
## (T44 : « Aucun commandant. »).
func test_a_side_without_commanders_is_shown_without_them() -> void:
	setup.front_commanders[BIRDS] = null
	setup.back_commanders[BIRDS] = null
	pre_combat.show_setup(setup, factory.scenario, factory.terrain, BATRACHIANS)
	assert_eq(pre_combat.opponent_commander_texts().size(), 0)
	assert_eq(pre_combat.own_commander_texts().size(), 2)
	assert_true(pre_combat.is_swap_offered())
	pre_combat.show_setup(setup, factory.scenario, factory.terrain, BIRDS)
	assert_eq(pre_combat.own_commander_texts().size(), 0)
	assert_false(pre_combat.is_swap_offered(), "rien à échanger")


func test_the_launch_button_starts_the_combat() -> void:
	pre_combat.launch()
	assert_eq(launches, 1)


## Au clavier, Entrée lance le combat : aucun bouton caché sous l'écran ne garde le focus.
func test_the_launch_button_has_the_keyboard_focus() -> void:
	assert_true(pre_combat.has_launch_focus())


## Si l'Oracle ne dit rien de l'objectif adverse, l'écran le donne en clair, comme dans un scénario
## facultatif : ici, vu des Prédateurs Aériens, qui jouent en premier.
func test_without_a_prediction_the_opponent_objective_is_given_in_plain_words() -> void:
	pre_combat.show_setup(setup, factory.scenario, factory.terrain, BIRDS)
	assert_eq(pre_combat.oracle_text(), factory.scenario.sides[BATRACHIANS].objective_description())
	assert_false(pre_combat.is_oracle_text_italic())
	assert_eq(pre_combat.objective_heading(), "Votre condition de victoire : Décimer l'ennemi")
	assert_eq(pre_combat.first_player_text(), "Vous jouez en premier.")
	assert_string_starts_with(pre_combat.own_commander_texts()[0], "Eprex, Seigneur des Serres\nLigne de front : ")


## Les couleurs des deux effets d'un commandant (ses lignes après son nom).
static func _effect_colors(colors: Array[Color]) -> Array[Color]:
	return colors.slice(1)
