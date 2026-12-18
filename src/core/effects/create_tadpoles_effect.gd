class_name CreateTadpolesEffect
extends CardEffect
## Invoquez des jetons Têtard sur des emplacements libres de votre plateau, puis piochez éventuellement
## (Éclosion, Grappe d'Œufs du Grand-Étang). Il faut un emplacement libre pour chaque jeton (GDD,
## Types de cartes) : sinon, la carte n'est pas jouable.

var tadpole_count: int
var cards_to_draw: int


func _init(tadpoles: int, draws: int = 0) -> void:
	tadpole_count = tadpoles
	cards_to_draw = draws


func place_target() -> PlaceTarget:
	return PlaceTarget.FREE_SLOTS_FOR_TOKENS


func place_count() -> int:
	return tadpole_count


func resolve(context: EffectContext) -> void:
	for place: BoardPlace in TargetRules.front_first(context.targets.places):
		context.create_token(CardIds.TADPOLE_TOKEN, place)
	for _draw: int in cards_to_draw:
		context.draw_card()
