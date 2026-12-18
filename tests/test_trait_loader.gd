extends GutTest
## TraitLoader : chargement des traits et du texte de leur effet depuis data/traits.csv.

const TRAITS_PATH: String = "res://data/traits.csv"
const HEADER: String = "trait,effect\n"

var loader: TraitLoader


func before_each() -> void:
	loader = TraitLoader.new()


func test_the_traits_cited_by_the_rules_are_described() -> void:
	var traits := loader.load_file(TRAITS_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	var names: Array[String] = []
	for trait_data: TraitData in traits:
		names.append(trait_data.trait_name)
		assert_ne(trait_data.effect_text, "", trait_data.trait_name)
	for cited: String in [CardIds.BATRAMORPHOSIS_TRAIT, CardIds.FLYING_TRAIT, CardIds.COUNTER_ATTACK_TRAIT]:
		assert_has(names, cited)


func test_the_effect_text_keeps_its_commas() -> void:
	var traits := loader.parse(HEADER + "Vol,\"Attaquer, puis changer de ligne.\"\n", "test.csv")
	assert_eq(traits[0].effect_text, "Attaquer, puis changer de ligne.")


func test_a_trait_without_effect_gives_a_clear_error() -> void:
	var traits := loader.parse(HEADER + "Vol,\n", "test.csv")
	assert_eq(traits.size(), 0)
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (Vol) : l'effet est vide."])


func test_a_trait_described_twice_gives_a_clear_error() -> void:
	loader.parse(HEADER + "Vol,a\nVol,b\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 3 (Vol) : « Vol » est déjà décrit ligne 2."])
