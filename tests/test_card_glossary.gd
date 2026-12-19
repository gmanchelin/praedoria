extends GutTest
## CardGlossary : les textes des infobulles d'une carte (T08b). Un trait donne son effet, une race les
## traits de ses créatures, une allégeance son lore.

var glossary: CardGlossary


func before_each() -> void:
	glossary = CardGlossary.new()
	var flying := TraitData.new()
	flying.trait_name = "Vol"
	flying.effect_text = "Attaquer et changer de ligne."
	var bird := RaceData.new()
	bird.race_name = "Oiseau"
	bird.traits = ["Vol"]
	var tadpole := RaceData.new()
	tadpole.race_name = "Bébé Batracien"
	var pacifists := AllegianceData.new()
	pacifists.allegiance_name = "Pacifistes"
	pacifists.lore = "Des proies qui veulent faire société."
	glossary.set_data([flying], [bird, tadpole], [pacifists])


func test_a_trait_gives_its_effect() -> void:
	assert_eq(glossary.trait_tooltip("Vol"), "Vol\nAttaquer et changer de ligne.")


func test_a_race_gives_the_traits_of_its_creatures() -> void:
	assert_eq(glossary.race_tooltip("Oiseau"), "Oiseau\nToutes ses créatures ont :\nVol : Attaquer et changer de ligne.")


func test_a_race_without_trait_says_so() -> void:
	assert_eq(glossary.race_tooltip("Bébé Batracien"), "Bébé Batracien\nAucun trait de race.")


func test_an_allegiance_gives_its_lore() -> void:
	assert_eq(glossary.allegiance_tooltip("Pacifistes"), "Pacifistes\nDes proies qui veulent faire société.")


func test_a_name_missing_from_data_still_has_a_tooltip() -> void:
	assert_eq(glossary.trait_tooltip("Inconnu"), "Inconnu\n" + CardGlossary.MISSING_TEXT)
	assert_eq(glossary.race_tooltip("Inconnue"), "Inconnue\n" + CardGlossary.MISSING_TEXT)
	assert_eq(glossary.allegiance_tooltip("Inconnue"), "Inconnue\n" + CardGlossary.MISSING_TEXT)


func test_new_data_replace_the_old_ones() -> void:
	glossary.set_data([], [], [])
	assert_eq(glossary.trait_tooltip("Vol"), "Vol\n" + CardGlossary.MISSING_TEXT)


func test_a_long_text_is_cut_between_two_words() -> void:
	var text: String = "mot ".repeat(40).strip_edges()
	var lines: PackedStringArray = CardGlossary.wrap_text(text).split("\n")
	assert_gt(lines.size(), 1)
	for line: String in lines:
		assert_lte(line.length(), CardGlossary.LINE_LENGTH, line)
	assert_eq(" ".join(lines), text, "aucun mot perdu ni coupé")


func test_a_colon_never_starts_a_line() -> void:
	var text: String = "x".repeat(CardGlossary.LINE_LENGTH - 1) + " : suite"
	assert_eq(CardGlossary.wrap_text(text), "x".repeat(CardGlossary.LINE_LENGTH - 1) + " :\nsuite")


func test_an_opening_quote_never_ends_a_line_and_a_dash_never_starts_one() -> void:
	var start: String = "x".repeat(CardGlossary.LINE_LENGTH - 2)
	assert_eq(CardGlossary.wrap_text(start + " « Paix »"), start + "\n« Paix »")
	assert_eq(CardGlossary.wrap_text(start + " – Pacifistes"), start + " –\nPacifistes")


func test_a_word_longer_than_a_line_stays_whole_and_line_breaks_are_kept() -> void:
	var word: String = "x".repeat(CardGlossary.LINE_LENGTH + 5)
	assert_eq(CardGlossary.wrap_text("a\n" + word + " b"), "a\n%s\nb" % word)
