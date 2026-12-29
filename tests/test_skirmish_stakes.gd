extends GutTest
## L'enjeu d'une escarmouche (T44 ; GDD, Escarmouche : les bandits, Enjeu) : l'or gagné ou perdu, que
## l'écran de fin affiche sans le garder.


## Critère : une victoire avec 2 Butins donne +30, une défaite −25.
func test_a_victory_with_two_loots_gives_30_and_a_defeat_takes_25() -> void:
	assert_eq(SkirmishStakes.gold(true, 2), 30)
	assert_eq(SkirmishStakes.gold(false, 5), -25)


## Victoire : +40 or, −5 par Butin volé ; le gain net va de 20 à 40 or.
func test_a_victory_gives_40_minus_5_per_loot() -> void:
	assert_eq(SkirmishStakes.gold(true, 0), 40)
	assert_eq(SkirmishStakes.gold(true, 1), 35)
	assert_eq(SkirmishStakes.gold(true, 4), 20)
	assert_eq(SkirmishStakes.gold(true, -1), 40, "un compteur négatif ne rapporte rien de plus")


## Défaite : −25 or, quel que soit le compteur.
func test_a_defeat_always_takes_25() -> void:
	for loot: int in 6:
		assert_eq(SkirmishStakes.gold(false, loot), -25)
