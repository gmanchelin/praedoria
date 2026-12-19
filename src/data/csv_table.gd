class_name CsvTable
extends RefCounted
## Le contenu d'un CSV : son en-tête, ses lignes de données et les erreurs rencontrées en le lisant.

var headers: Array[String] = []
## Une entrée par ligne de données : { nom de colonne: valeur sans espaces autour }.
var rows: Array[Dictionary] = []
## Numéro, dans le fichier, de la ligne où commence chaque entrée de rows (pour les messages).
var line_numbers: Array[int] = []
var errors: Array[String] = []


func is_valid() -> bool:
	return errors.is_empty()
