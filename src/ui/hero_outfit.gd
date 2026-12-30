class_name HeroOutfit
extends RefCounted
## Ce que portent les héros du joueur d'un combat à l'autre (T50) : leurs équipements et leur maîtrise.
## Gardé tant que le jeu reste ouvert, pas au-delà : ni fichier, ni sauvegarde. L'écran du match en a
## un ; il le lit sur le MatchSetup que le joueur vient de régler (remember) et le remet sur celui du
## combat suivant (apply_to).
##
## Aucune règle ici : la tenue passe par MatchSetup.wear et MatchSetup.learn, qui la refusent si elle ne
## tient pas. Hors combat on change librement (GDD, Quand changer) : une embuscade reçoit la tenue
## « qu'on portait », sans pouvoir en changer ensuite.

## Les commandants (ids) dont la tenue est connue.
var _bearer_ids: Array[String] = []
var _placements: Array[EquipmentPlacement] = []
var _masteries: Array[MasteryChoice] = []


## Le joueur a déjà réglé une tenue depuis l'ouverture du jeu.
func is_known() -> bool:
	return not _bearer_ids.is_empty()


## Retient la tenue des héros de ce match, telle qu'elle est.
func remember(setup: MatchSetup) -> void:
	_bearer_ids.clear()
	for bearer: CommanderData in setup.equipment_bearers():
		_bearer_ids.append(bearer.id)
	_placements = setup.worn_equipment()
	_masteries = setup.active_masteries()


## Remet la tenue retenue aux héros de ce match. Sans tenue retenue, ou si ce match a d'autres
## commandants que ceux qu'elle habille (le match du POC, aux effets fixes), rien ne change : chacun
## garde son équipement de départ. Rend la réponse du moteur.
func apply_to(setup: MatchSetup) -> ActionResult:
	var bearers: Array[CommanderData] = setup.equipment_bearers()
	if not is_known() or bearers.is_empty():
		return ActionResult.accepted()
	for bearer: CommanderData in bearers:
		if not _bearer_ids.has(bearer.id):
			return ActionResult.accepted()
	var worn: ActionResult = setup.wear(_placements)
	if not worn.ok:
		return worn
	return setup.learn(_masteries)
