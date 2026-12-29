extends GutTest
## EffectRegistry : chaque carte à effet des decks de data/ (ceux du POC, et celui des bandits d'une
## escarmouche, T42) a son effet programmé, et chaque effet programmé correspond à une carte (T05b).

const DECK_PATHS: Array[String] = [
	"res://data/deck_batrachians.csv", "res://data/deck_birds.csv", "res://data/deck_bandits.csv",
]


func test_every_card_with_an_effect_text_has_a_programmed_effect() -> void:
	var missing: Array[String] = []
	for card: CardData in _all_cards():
		if card.effect_text != "" and EffectRegistry.effect_of(card.id) == null:
			missing.append(card.id)
	assert_eq_deep(missing, [] as Array[String])


func test_every_programmed_effect_belongs_to_a_card_with_an_effect_text() -> void:
	var ids_with_text: Array[String] = []
	var ids_without_text: Array[String] = []
	for card: CardData in _all_cards():
		if card.effect_text != "":
			ids_with_text.append(card.id)
		else:
			ids_without_text.append(card.id)
	var unexpected: Array[String] = []
	for id: String in ids_without_text:
		if EffectRegistry.effect_of(id) != null:
			unexpected.append(id)
	assert_eq_deep(unexpected, [] as Array[String])
	assert_gt(ids_with_text.size(), 0, "les decks ont des cartes à effet")


func test_activated_abilities_are_on_creatures_and_artifacts_only() -> void:
	for card: CardData in _all_cards():
		var effect: CardEffect = EffectRegistry.effect_of(card.id)
		if effect != null and effect.is_activated_ability():
			assert_false(card.is_spell(), "%s : un sort n'a pas de capacité « Engager : »" % card.id)


## Par l'accès commun (CommanderData.effect_on) : les effets fixes des commandants du POC, et ceux de
## l'équipement de départ des héros (T47).
func test_every_commander_has_an_effect_on_each_line() -> void:
	var missing: Array[String] = []
	for commander: CommanderData in MatchFixture.commanders():
		if commander.effect_on(Board.Line.FRONT) == null:
			missing.append("%s (front)" % commander.id)
		if commander.effect_on(Board.Line.BACK) == null:
			missing.append("%s (arrière)" % commander.id)
	assert_eq_deep(missing, [] as Array[String])


func test_every_equipment_has_a_programmed_effect() -> void:
	var missing: Array[String] = []
	for item: EquipmentData in EquipmentLoader.new().load_file(MatchFixture.EQUIPMENT_PATH):
		if EffectRegistry.equipment_effect_of(item.id) == null:
			missing.append(item.id)
	assert_eq_deep(missing, [] as Array[String])


func _all_cards() -> Array[CardData]:
	var cards: Array[CardData] = []
	for path: String in DECK_PATHS:
		cards.append_array(CardLoader.new().load_file(path))
	return cards
