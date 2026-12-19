extends GutTest
## Garde-fou : GUT ignore sans échouer un fichier de test qui ne compile pas (la suite affiche
## alors « All tests passed »). Ce test fait échouer la suite si un fichier tests/test_*.gd est cassé.
## Limite : il ne peut pas se surveiller lui-même. Si ce fichier ne compile plus, le nombre de
## scripts affiché par GUT baisse d'un.

const TESTS_DIR: String = "res://tests"


func test_every_test_file_compiles() -> void:
	var checked_count := 0
	for file_name: String in DirAccess.get_files_at(TESTS_DIR):
		if not (file_name.begins_with("test_") and file_name.ends_with(".gd")):
			continue
		var script := load(TESTS_DIR.path_join(file_name)) as GDScript
		assert_true(script != null and script.can_instantiate(), "%s ne compile pas." % file_name)
		checked_count += 1
	assert_gt(checked_count, 1, "aucun autre fichier de test trouvé dans %s." % TESTS_DIR)
