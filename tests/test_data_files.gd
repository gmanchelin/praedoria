extends GutTest
## Cohérence entre les fichiers de data/ : une race ou un trait mal orthographié dans un deck
## passerait sinon inaperçu (la créature perdrait ses traits sans erreur).

const DECK_PATHS: Array[String] = [
	"res://data/deck_batrachians.csv", "res://data/deck_birds.csv", "res://data/deck_bandits.csv",
]
const TOKENS_PATH: String = "res://data/tokens.csv"
const RACES_PATH: String = "res://data/races.csv"
const TRAITS_PATH: String = "res://data/traits.csv"
const ALLEGIANCES_PATH: String = "res://data/allegiances.csv"
## GDD, Anatomie des cartes : au survol de l'allégeance, une infobulle donne 2 ou 3 lignes de lore.
const MAX_LORE_LINES: int = 3
const TERRAINS_PATH: String = "res://data/terrains.csv"
const SCENARIOS_PATH: String = "res://data/scenarios.csv"
const COMMANDERS_PATH: String = "res://data/commanders.csv"


func test_every_race_used_by_a_card_or_a_token_is_described_in_races_csv() -> void:
	var described: Array[String] = []
	for race: RaceData in _load_races():
		described.append(race.race_name)
	for card: CardData in _load_cards_and_tokens():
		if card.race != "":
			assert_has(described, card.race, "%s : race absente de %s" % [card.id, RACES_PATH])


func test_every_trait_of_a_card_a_token_or_a_race_is_described_in_traits_csv() -> void:
	var loader := TraitLoader.new()
	var described: Array[String] = []
	for trait_data: TraitData in loader.load_file(TRAITS_PATH):
		described.append(trait_data.trait_name)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	for card: CardData in _load_cards_and_tokens():
		for trait_name: String in card.traits:
			assert_has(described, trait_name, "%s : trait absent de %s" % [card.id, TRAITS_PATH])
	for race: RaceData in _load_races():
		for trait_name: String in race.traits:
			assert_has(described, trait_name, "race %s : trait absent de %s" % [race.race_name, TRAITS_PATH])


func test_the_statuses_shown_by_a_marker_are_described_in_traits_csv() -> void:
	var described: Array[String] = []
	for trait_data: TraitData in TraitLoader.new().load_file(TRAITS_PATH):
		described.append(trait_data.trait_name)
	for status: String in [CardIds.POISONED_STATUS, CardIds.HEMORRHAGE_STATUS]:
		assert_has(described, status, "statut absent de %s" % TRAITS_PATH)


func test_every_allegiance_of_a_card_a_token_or_a_scenario_has_its_lore_in_allegiances_csv() -> void:
	var loader := AllegianceLoader.new()
	var described: Array[String] = []
	for allegiance: AllegianceData in loader.load_file(ALLEGIANCES_PATH):
		described.append(allegiance.allegiance_name)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	for card: CardData in _load_cards_and_tokens():
		if card.allegiance != "":
			assert_has(described, card.allegiance, "%s : allégeance absente de %s" % [card.id, ALLEGIANCES_PATH])
	for scenario: ScenarioData in ScenarioLoader.new().load_file(SCENARIOS_PATH):
		for side: ScenarioSide in scenario.sides:
			assert_has(described, side.allegiance, "%s : allégeance absente de %s" % [scenario.id, ALLEGIANCES_PATH])


func test_the_lore_of_an_allegiance_fits_in_three_lines_of_tooltip() -> void:
	for allegiance: AllegianceData in AllegianceLoader.new().load_file(ALLEGIANCES_PATH):
		var lines: PackedStringArray = CardGlossary.wrap_text(allegiance.lore).split("\n")
		assert_lte(lines.size(), MAX_LORE_LINES, "%s : lore trop long\n%s" % [allegiance.allegiance_name, "\n".join(lines)])


func test_the_race_and_the_token_of_every_terrain_are_described() -> void:
	var races: Array[String] = []
	for race: RaceData in _load_races():
		races.append(race.race_name)
	var tokens: Array[String] = []
	for token: CardData in TokenLoader.new().load_file(TOKENS_PATH):
		tokens.append(token.id)
	for terrain: TerrainData in _load_terrains():
		if terrain.bonus_race != "":
			assert_has(races, terrain.bonus_race, "%s : race absente de %s" % [terrain.id, RACES_PATH])
		if terrain.main_phase_token_id != "":
			assert_has(tokens, terrain.main_phase_token_id, "%s : jeton absent de %s" % [terrain.id, TOKENS_PATH])


## Chaque camp a le deck de son peuple. Un camp qui a des commandants (tous, sauf les bandits
## ordinaires d'une escarmouche) appartient à un peuple qui en a dans data/commanders.csv.
func test_the_terrain_and_the_peoples_of_every_scenario_are_described() -> void:
	var terrains: Array[String] = []
	for terrain: TerrainData in _load_terrains():
		terrains.append(terrain.id)
	var peoples: Array[String] = []
	for commander: CommanderData in CommanderLoader.new().load_file(COMMANDERS_PATH):
		peoples.append(commander.people)
	var loader := ScenarioLoader.new()
	var scenarios := loader.load_file(SCENARIOS_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	for scenario: ScenarioData in scenarios:
		assert_has(terrains, scenario.terrain_id, "%s : terrain absent de %s" % [scenario.id, TERRAINS_PATH])
		for side: ScenarioSide in scenario.sides:
			assert_true(MatchFactory.DECK_PATHS.has(side.people), "%s : pas de deck pour %s" % [scenario.id, side.people])
			if side.has_commanders():
				assert_has(peoples, side.people, "%s : peuple sans commandant dans %s" % [scenario.id, COMMANDERS_PATH])


## Seuls les bandits d'une escarmouche n'ont pas de commandants : tout autre camp sans commandants
## serait un oubli dans data/scenarios.csv.
func test_only_the_bandits_have_no_commanders() -> void:
	for scenario: ScenarioData in ScenarioLoader.new().load_file(SCENARIOS_PATH):
		for side: ScenarioSide in scenario.sides:
			if side.allegiance != CardIds.ROBBERS_ALLEGIANCE:
				assert_true(side.has_commanders(), "%s : %s n'a pas de commandants" % [scenario.id, side.people])


## Chaque deck de MatchFactory est vérifié par les tests de ce fichier.
func test_every_deck_of_the_factory_is_checked_here() -> void:
	for people: String in MatchFactory.DECK_PATHS:
		assert_has(DECK_PATHS, MatchFactory.DECK_PATHS[people], "le deck de %s n'est pas vérifié" % people)


func test_the_commanders_of_every_scenario_exist_and_belong_to_their_people() -> void:
	var commanders := CommanderLoader.new().load_file(COMMANDERS_PATH)
	for scenario: ScenarioData in ScenarioLoader.new().load_file(SCENARIOS_PATH):
		for side: ScenarioSide in scenario.sides:
			if not side.has_commanders():
				continue  # Un camp peut n'avoir aucun commandant (les bandits d'une escarmouche).
			for commander_id: String in [side.front_commander_id, side.back_commander_id]:
				var commander: CommanderData = CommanderLoader.find(commanders, commander_id)
				assert_not_null(commander, "%s : commandant « %s » absent de %s" % [scenario.id, commander_id, COMMANDERS_PATH])
				if commander != null:
					assert_eq(commander.people, side.people, "%s : %s commande un autre peuple" % [scenario.id, commander_id])


func _load_terrains() -> Array[TerrainData]:
	var loader := TerrainLoader.new()
	var terrains := loader.load_file(TERRAINS_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	return terrains


func _load_races() -> Array[RaceData]:
	var loader := RaceLoader.new()
	var races := loader.load_file(RACES_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	return races


func _load_cards_and_tokens() -> Array[CardData]:
	var cards: Array[CardData] = []
	var card_loader := CardLoader.new()
	for path: String in DECK_PATHS:
		cards.append_array(card_loader.load_file(path))
		assert_false(card_loader.has_errors(), "\n".join(PackedStringArray(card_loader.errors)))
	var token_loader := TokenLoader.new()
	cards.append_array(token_loader.load_file(TOKENS_PATH))
	assert_false(token_loader.has_errors(), "\n".join(PackedStringArray(token_loader.errors)))
	return cards
