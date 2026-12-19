extends GutTest
## CardLoader : chargement des cartes d'un deck depuis data/.

const GRAND_ETANG_DECK_PATH: String = "res://data/deck_batrachians.csv"
const AERIAL_PREDATORS_DECK_PATH: String = "res://data/deck_birds.csv"

## Une créature valide ; chaque test d'erreur n'en change qu'une colonne.
const VALID_CREATURE: Dictionary[String, String] = {
	"id": "grenouille_test",
	"name": "Grenouille test",
	"copies": "1",
	"type": "Créature",
	"cost": "1",
	"attack": "1",
	"defense": "2",
	"hp": "2",
	"range": "1",
	"race": "Batracien",
	"allegiance": "Pacifistes",
	"traits": "",
	"effect": "",
}
const VALID_ARTIFACT_CHANGES: Dictionary[String, String] = {
	"type": "Artéfact biologique",
	"attack": "",
	"range": "",
	"race": "",
	"allegiance": "",
}
const VALID_SPELL_CHANGES: Dictionary[String, String] = {
	"type": "Sort normal",
	"attack": "",
	"defense": "",
	"hp": "",
	"range": "",
	"race": "",
	"allegiance": "",
}

var loader: CardLoader


func before_each() -> void:
	loader = CardLoader.new()


# --- Critère T01 : les deux decks du POC se chargent et font 30 cartes ---


func test_grand_etang_deck_loads_with_30_cards() -> void:
	var cards := loader.load_file(GRAND_ETANG_DECK_PATH)
	assert_false(loader.has_errors(), _errors_text())
	assert_eq(DeckBuilder.build(cards).size(), RulesConfig.DECK_SIZE)


func test_aerial_predators_deck_loads_with_30_cards() -> void:
	var cards := loader.load_file(AERIAL_PREDATORS_DECK_PATH)
	assert_false(loader.has_errors(), _errors_text())
	assert_eq(DeckBuilder.build(cards).size(), RulesConfig.DECK_SIZE)


# --- Critère T01 : les traits sont parsés en liste ---


func test_traits_are_parsed_into_a_list() -> void:
	var cards := loader.parse(_csv_with({"traits": "Peau toxique, Contre-attaque"}), "test.csv")
	assert_eq_deep(cards[0].traits, ["Peau toxique", "Contre-attaque"])


func test_traits_of_the_real_deck_are_read() -> void:
	var cards := loader.load_file(GRAND_ETANG_DECK_PATH)
	assert_eq_deep(_find(cards, "crapaud_a_peau_toxique").traits, ["Peau toxique"])


func test_no_trait_gives_an_empty_list() -> void:
	var cards := loader.parse(_csv_with({}), "test.csv")
	assert_eq(cards[0].traits.size(), 0)


# --- Critère T01 : sorts et artéfacts sans attaque ni portée ---


func test_spell_without_stats_loads() -> void:
	var cards := loader.load_file(GRAND_ETANG_DECK_PATH)
	var mist := _find(cards, "brume_du_marais")
	assert_true(mist.is_spell())
	assert_eq(mist.spell_speed, CardData.SpellSpeed.NORMAL)
	assert_eq(mist.cost, 2)
	assert_eq(mist.attack, 0)
	assert_eq(mist.hp, 0)
	assert_eq(mist.race, "")


func test_spell_can_carry_a_race() -> void:
	var cards := loader.load_file(GRAND_ETANG_DECK_PATH)
	var retreat := _find(cards, "repli_dans_le_grand_etang")
	assert_eq(retreat.spell_speed, CardData.SpellSpeed.FAST)
	assert_eq(retreat.race, "Batracien")
	assert_eq(retreat.allegiance, "")


func test_normal_spell_is_recognised() -> void:
	var cards := loader.load_file(GRAND_ETANG_DECK_PATH)
	assert_eq(_find(cards, "eclosion").spell_speed, CardData.SpellSpeed.NORMAL)


func test_artifact_without_attack_or_range_loads() -> void:
	var cards := loader.load_file(GRAND_ETANG_DECK_PATH)
	var eggs := _find(cards, "grappe_d_oeufs_du_grand_etang")
	assert_true(eggs.is_artifact())
	assert_eq(eggs.artifact_kind, "biologique")
	assert_eq(eggs.defense, 1)
	assert_eq(eggs.hp, 4)
	assert_eq(eggs.attack, 0)
	assert_eq(eggs.attack_range, 0)


# --- Lecture des créatures ---


func test_creature_fields_are_read() -> void:
	var cards := loader.load_file(GRAND_ETANG_DECK_PATH)
	var sentry := _find(cards, "grenouille_sentinelle")
	assert_true(sentry.is_creature())
	assert_eq(sentry.display_name, "Grenouille Sentinelle")
	assert_eq(sentry.copies, 3)
	assert_eq(sentry.cost, 1)
	assert_eq(sentry.attack, 1)
	assert_eq(sentry.defense, 2)
	assert_eq(sentry.hp, 2)
	assert_eq(sentry.attack_range, 1)
	assert_eq(sentry.race, "Batracien")
	assert_eq(sentry.allegiance, "Pacifistes")


func test_effect_text_keeps_its_commas() -> void:
	var cards := loader.load_file(GRAND_ETANG_DECK_PATH)
	var axolotl := _find(cards, "axolotl_regenerant")
	assert_string_contains(axolotl.effect_text, "Fin de votre tour : cette créature récupère 1 PV.")
	assert_string_contains(axolotl.effect_text, "en détruisant un jeton Têtard.")


## Le Vol leur vient de leur race (voir test_traits.gd).
func test_aerial_predators_are_birds() -> void:
	var cards := loader.load_file(AERIAL_PREDATORS_DECK_PATH)
	assert_false(loader.has_errors(), _errors_text())
	var creature_count := 0
	for card: CardData in cards:
		if card.is_creature():
			assert_eq(card.race, "Oiseau", card.id)
			creature_count += 1
	assert_gt(creature_count, 0)


# --- Critère T01 : un CSV mal formé produit une erreur claire ---


func test_non_integer_value_gives_a_clear_error() -> void:
	var cards := loader.parse(_csv_with({"cost": "un"}), "test.csv")
	assert_eq(cards.size(), 0)
	assert_eq_deep(loader.errors, [
		"test.csv, ligne 2 (grenouille_test) : coût : « un » n'est pas un nombre entier."
	])


func test_missing_column_gives_a_clear_error() -> void:
	var csv := "id,name,copies,type,cost,attack,defense,range,race,allegiance,traits,effect\n"
	var cards := loader.parse(csv, "test.csv")
	assert_eq(cards.size(), 0)
	assert_eq_deep(loader.errors, [
		"test.csv : colonne(s) manquante(s) dans l'en-tête : hp."
	])


func test_wrong_column_count_gives_a_clear_error() -> void:
	var csv := ",".join(PackedStringArray(CardLoader.COLUMNS)) + "\ngrenouille,Grenouille,3\n"
	loader.parse(csv, "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 : 3 colonnes au lieu de 13."])


func test_unknown_type_gives_a_clear_error() -> void:
	loader.parse(_csv_with({"type": "Piège"}), "test.csv")
	assert_eq(loader.errors.size(), 1)
	assert_string_contains(loader.errors[0], "type « Piège » inconnu")


func test_creature_without_hp_gives_a_clear_error() -> void:
	loader.parse(_csv_with({"hp": ""}), "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (grenouille_test) : PV : valeur manquante."])


func test_creature_with_zero_hp_gives_a_clear_error() -> void:
	loader.parse(_csv_with({"hp": "0"}), "test.csv")
	assert_eq_deep(loader.errors, [
		"test.csv, ligne 2 (grenouille_test) : PV : 0, alors que le minimum est 1."
	])


func test_more_copies_than_the_maximum_gives_a_clear_error() -> void:
	var too_many: int = RulesConfig.MAX_COPIES_PER_CARD + 1
	loader.parse(_csv_with({"copies": str(too_many)}), "test.csv")
	assert_eq_deep(loader.errors, [
		"test.csv, ligne 2 (grenouille_test) : exemplaires : %d, alors que le maximum est %d par deck."
		% [too_many, RulesConfig.MAX_COPIES_PER_CARD]
	])


func test_the_maximum_number_of_copies_is_allowed() -> void:
	var cards := loader.parse(_csv_with({"copies": str(RulesConfig.MAX_COPIES_PER_CARD)}), "test.csv")
	assert_eq(cards.size(), 1, _errors_text())


func test_creature_without_race_gives_a_clear_error() -> void:
	loader.parse(_csv_with({"race": ""}), "test.csv")
	assert_eq_deep(loader.errors, [
		"test.csv, ligne 2 (grenouille_test) : une créature a une race."
	])


func test_valid_artifact_and_spell_rows_load() -> void:
	var artifact_csv := _csv_with(VALID_ARTIFACT_CHANGES)
	assert_eq(loader.parse(artifact_csv, "test.csv").size(), 1, _errors_text())
	var spell_csv := _csv_with(VALID_SPELL_CHANGES)
	assert_eq(loader.parse(spell_csv, "test.csv").size(), 1, _errors_text())


func test_artifact_with_attack_gives_a_clear_error() -> void:
	var changes := VALID_ARTIFACT_CHANGES.duplicate()
	changes["attack"] = "2"
	loader.parse(_csv_with(changes), "test.csv")
	assert_eq_deep(loader.errors, [
		"test.csv, ligne 2 (grenouille_test) : un artéfact n'a pas d'attaque (valeur « 2 »)."
	])


func test_artifact_without_kind_gives_a_clear_error() -> void:
	var changes := VALID_ARTIFACT_CHANGES.duplicate()
	changes["type"] = "Artéfact"
	loader.parse(_csv_with(changes), "test.csv")
	assert_eq(loader.errors.size(), 1)
	assert_string_contains(loader.errors[0], "un artéfact doit préciser son type")


func test_artifact_type_needs_a_space_before_its_kind() -> void:
	var changes := VALID_ARTIFACT_CHANGES.duplicate()
	changes["type"] = "Artéfacts biologique"
	loader.parse(_csv_with(changes), "test.csv")
	assert_eq(loader.errors.size(), 1)
	assert_string_contains(loader.errors[0], "type « Artéfacts biologique » inconnu")


func test_spell_with_hp_gives_a_clear_error() -> void:
	var changes := VALID_SPELL_CHANGES.duplicate()
	changes["hp"] = "3"
	loader.parse(_csv_with(changes), "test.csv")
	assert_eq_deep(loader.errors, [
		"test.csv, ligne 2 (grenouille_test) : un sort n'a pas de PV (valeur « 3 »)."
	])


func test_id_not_in_snake_case_gives_a_clear_error() -> void:
	loader.parse(_csv_with({"id": "Grenouille Test"}), "test.csv")
	assert_eq(loader.errors.size(), 1)
	assert_string_contains(loader.errors[0], "n'est pas en snake_case")


func test_duplicate_id_gives_a_clear_error() -> void:
	var row := _csv_line(VALID_CREATURE)
	loader.parse(_csv_header() + row + row, "test.csv")
	assert_eq_deep(loader.errors, [
		"test.csv, ligne 3 (grenouille_test) : l'id « grenouille_test » est déjà utilisé ligne 2."
	])


func test_every_bad_row_is_reported() -> void:
	var first := VALID_CREATURE.duplicate()
	first["cost"] = "x"
	var second := VALID_CREATURE.duplicate()
	second["id"] = "autre_grenouille"
	second["copies"] = "0"
	loader.parse(_csv_header() + _csv_line(first) + _csv_line(second), "test.csv")
	assert_eq(loader.errors.size(), 2)
	assert_string_contains(loader.errors[0], "ligne 2 (grenouille_test) : coût")
	assert_string_contains(loader.errors[1], "ligne 3 (autre_grenouille) : exemplaires")


func test_missing_file_gives_a_clear_error() -> void:
	var cards := loader.load_file("res://data/inexistant.csv")
	assert_eq(cards.size(), 0)
	assert_eq_deep(loader.errors, ["res://data/inexistant.csv : fichier introuvable."])


func test_a_new_load_forgets_previous_errors() -> void:
	loader.parse(_csv_with({"cost": "x"}), "test.csv")
	loader.parse(_csv_with({}), "test.csv")
	assert_false(loader.has_errors())


# --- Outils ---


func _find(cards: Array[CardData], id: String) -> CardData:
	for card: CardData in cards:
		if card.id == id:
			return card
	fail_test("carte « %s » introuvable. %s" % [id, _errors_text()])
	return CardData.new()


## Un CSV d'une seule carte : la créature valide, avec les colonnes données remplacées.
func _csv_with(changes: Dictionary) -> String:
	var values := VALID_CREATURE.duplicate()
	values.merge(changes, true)
	return _csv_header() + _csv_line(values)


func _csv_header() -> String:
	return ",".join(PackedStringArray(CardLoader.COLUMNS)) + "\n"


## Une ligne de CSV, chaque valeur entre guillemets comme le fait un tableur.
func _csv_line(values: Dictionary) -> String:
	var fields: Array[String] = []
	for column: String in CardLoader.COLUMNS:
		var value: String = values[column]
		fields.append("\"%s\"" % value.replace("\"", "\"\""))
	return ",".join(PackedStringArray(fields)) + "\n"


func _errors_text() -> String:
	return "\n".join(PackedStringArray(loader.errors))
