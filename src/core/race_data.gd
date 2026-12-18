class_name RaceData
extends RefCounted
## Une race telle que décrite dans data/races.csv. Ses traits valent pour toutes ses créatures : un
## Batracien a Batramorphose sans que sa carte l'écrive (GDD, Anatomie des cartes).

var race_name: String = ""
var traits: Array[String] = []
