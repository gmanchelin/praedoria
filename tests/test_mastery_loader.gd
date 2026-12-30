extends GutTest
## MasteryLoader : chargement des maîtrises depuis data/masteries.csv (T48), et ses messages d'erreur.

const HEADER: String = "id,name,kind,effect,learners,improves,mentor\n"

var loader: MasteryLoader


func before_each() -> void:
	loader = MasteryLoader.new()


func test_the_masteries_of_data_load_without_error() -> void:
	var masteries := loader.load_file(MatchFactory.MASTERIES_PATH)
	assert_false(loader.has_errors(), "\n".join(PackedStringArray(loader.errors)))
	assert_eq(masteries.size(), 4)
	assert_null(MasteryLoader.find(masteries, "botte_secrete"))


func test_an_improvement_and_a_technique_are_read() -> void:
	var masteries := loader.parse(
		HEADER
		+ "garde,Garde,Amélioration,\"Un texte, avec une virgule.\",heros_a,epee_a; epee_b,mentor_a\n"
		+ "botte,Botte,Technique,Un effet.,heros_a;heros_b,,mentor_b\n",
		"test.csv"
	)
	assert_eq_deep(loader.errors, [] as Array[String])
	assert_eq(masteries.size(), 2)
	assert_eq(masteries[0].id, "garde")
	assert_eq(masteries[0].display_name, "Garde")
	assert_false(masteries[0].is_technique())
	assert_eq(masteries[0].effect_text, "Un texte, avec une virgule.")
	assert_true(masteries[0].can_be_learned_by("heros_a"))
	assert_false(masteries[0].can_be_learned_by("heros_b"))
	assert_true(masteries[0].improves("epee_a"))
	assert_true(masteries[0].improves("epee_b"), "les espaces autour d'un id sont ignorés")
	assert_false(masteries[0].improves("arc"))
	assert_eq(masteries[0].mentor_id, "mentor_a")
	assert_true(masteries[1].is_technique())
	assert_eq_deep(masteries[1].learner_ids, ["heros_a", "heros_b"] as Array[String])
	assert_false(masteries[1].improves("epee_a"))


func test_a_missing_file_gives_a_clear_error() -> void:
	assert_eq(loader.load_file("res://data/absent.csv").size(), 0)
	assert_eq_deep(loader.errors, ["res://data/absent.csv : fichier introuvable."])


func test_a_missing_column_gives_a_clear_error() -> void:
	loader.parse("id,name,kind,effect,learners\ngarde,Garde,Technique,Un effet.,heros_a\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv : colonne(s) manquante(s) dans l'en-tête : improves, mentor."])


func test_an_unknown_kind_gives_a_clear_error() -> void:
	var masteries := loader.parse(HEADER + "garde,Garde,Talent,Un effet.,heros_a,,mentor_a\n", "test.csv")
	assert_eq(masteries.size(), 0)
	assert_eq_deep(
		loader.errors, ["test.csv, ligne 2 (garde) : sorte « Talent » inconnue : attendu Amélioration ou Technique."]
	)


func test_a_mastery_nobody_can_learn_gives_a_clear_error() -> void:
	loader.parse(HEADER + "botte,Botte,Technique,Un effet.,,,mentor_a\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (botte) : personne ne peut l'apprendre."])


func test_an_improvement_says_which_equipment_it_improves() -> void:
	loader.parse(HEADER + "garde,Garde,Amélioration,Un effet.,heros_a,,mentor_a\n", "test.csv")
	assert_eq_deep(
		loader.errors, ["test.csv, ligne 2 (garde) : une amélioration dit quel équipement elle améliore."]
	)


func test_a_technique_improves_no_equipment() -> void:
	loader.parse(HEADER + "botte,Botte,Technique,Un effet.,heros_a,epee_a,mentor_a\n", "test.csv")
	assert_eq_deep(loader.errors, ["test.csv, ligne 2 (botte) : une technique n'améliore aucun équipement."])


func test_empty_texts_and_bad_ids_give_clear_errors() -> void:
	loader.parse(
		HEADER + "garde,,Technique,,Héros A;heros_b;heros_b,,\n" + "garde,Garde,Technique,Un effet.,heros_a,,mentor_a\n",
		"test.csv"
	)
	assert_eq_deep(
		loader.errors,
		[
			"test.csv, ligne 2 (garde) : le nom est vide.",
			"test.csv, ligne 2 (garde) : le texte de l'effet est vide.",
			"test.csv, ligne 2 (garde) : l'id « Héros A » n'est pas en snake_case (minuscules, chiffres et _).",
			"test.csv, ligne 2 (garde) : l'id « heros_b » est cité deux fois.",
			"test.csv, ligne 2 (garde) : le mentor est vide.",
			"test.csv, ligne 3 (garde) : l'id « garde » est déjà utilisé ligne 2.",
		]
	)
