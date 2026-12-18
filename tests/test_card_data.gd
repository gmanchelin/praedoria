extends GutTest
## CardData : les questions qu'on pose à une carte.


func test_the_race_is_compared_exactly() -> void:
	assert_true(_of_race("Batracien").is_of_race("Batracien"))
	assert_false(_of_race("Bébé Batracien").is_of_race("Batracien"), "un Têtard n'est pas un Batracien")
	assert_false(_of_race("Oiseau Charognard").is_of_race("Oiseau"))
	assert_false(_of_race("Oiseau").is_of_race("Oiseau Charognard"))
	assert_false(_of_race("Batracien").is_of_race("batracien"), "la casse compte")


func test_a_card_without_race_is_of_no_race() -> void:
	assert_false(_of_race("").is_of_race(""))


func _of_race(race: String) -> CardData:
	var data := CardData.new()
	data.race = race
	return data
