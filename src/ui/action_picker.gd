class_name ActionPicker
extends RefCounted
## Choisit, clic après clic, l'une des actions légales (ActionCatalog), sans connaître aucune règle :
## chaque clic ne fait que trier les actions par les éléments qu'elles désignent (ActionKeys).
##
## Le premier clic choisit l'élément qui agit (une carte de la main, une entité, un commandant). Les
## clics suivants choisissent ses cibles : les actions qui restent sont celles de cet élément qui
## contiennent tous les éléments choisis. Cliquer un autre élément qui peut agir, et qui n'est pas une
## de ces cibles, le choisit à la place. Dès qu'il ne reste qu'une action et que tous ses éléments
## sont choisis, elle est jouée.
## Une action qui ne demande que l'élément qui agit (un sort sans cible, une capacité, un commandant)
## attend un second clic sur lui, pour qu'un clic seul ne lance rien par mégarde ; une décision
## imposée (défausser, choisir la nouvelle cible, placer le Têtard du terrain) et un bouton se jouent
## d'un clic. Recliquer un élément choisi joue l'action qu'il complète ; recliquer celui qui agit, sans
## action complète, annule. Quand plusieurs actions désignent les mêmes éléments, le joueur choisit
## entre elles (voir undecided_actions).

## Les actions qui ne demandent que l'élément qui agit, et qu'un clic seul ne doit pas lancer.
const CONFIRMED_KINDS: Array[MatchAction.Kind] = [
	MatchAction.Kind.CAST_SPELL, MatchAction.Kind.ACTIVATE, MatchAction.Kind.ACTIVATE_COMMANDER,
]

var actions: Array[MatchAction] = []
## Les éléments choisis, celui qui agit d'abord.
var selected: Array[String] = []
## Les clés de chaque action, dans l'ordre de `actions`.
var _keys: Array[Array] = []
## Le dernier clic a recliqué un élément choisi que plusieurs actions complètent : le joueur veut
## l'une d'elles.
var _complete_wanted: bool = false


func _init(legal_actions: Array[MatchAction] = [], game: Match = null) -> void:
	actions = legal_actions
	for action: MatchAction in actions:
		_keys.append(ActionKeys.of(action, game))


## Un clic sur l'élément de cette clé. Renvoie l'action à jouer, ou null si le choix continue.
func click(key: String) -> MatchAction:
	_complete_wanted = false
	if selected.has(key):
		return _click_selected(key)
	var extended: Array[String] = selected.duplicate()
	extended.append(key)
	if not selected.is_empty() and not _candidates_with(extended).is_empty():
		selected = extended
		return _unique_complete(false)
	if is_source(key):
		selected = [key]
		return _unique_complete(true)
	return null


func cancel() -> void:
	selected.clear()
	_complete_wanted = false


## Les actions encore possibles avec les éléments choisis ; toutes si rien n'est choisi.
func candidates() -> Array[MatchAction]:
	return _candidates_with(selected)


## Les éléments qu'un clic ferait avancer : celui qui agit pour chaque action si rien n'est choisi,
## sinon les cibles qui restent à choisir, et les éléments déjà choisis.
func clickable_keys() -> Dictionary[String, bool]:
	var result: Dictionary[String, bool] = {}
	for index: int in actions.size():
		var keys: Array = _keys[index]
		if keys.is_empty():
			continue
		if selected.is_empty():
			result[keys[0]] = true
		elif _matches(keys, selected):
			for key: String in keys:
				result[key] = true
	return result


func is_selected(key: String) -> bool:
	return selected.has(key)


## Les actions entre lesquelles le joueur doit choisir : plusieurs désignent exactement les éléments
## choisis, et aucun clic ne peut plus les départager, soit qu'il n'en reste pas d'autre, soit que le
## joueur vienne de recliquer un élément choisi. Par exemple, une créature dont la capacité se
## jouerait en phase de combat pourrait attaquer une cible, ou viser la même avec sa capacité. Vide
## sinon, et tant que rien n'est choisi : une décision qui ne se clique pas (l'ordre des cartes à
## remettre sur le deck) se prend dans la liste.
func undecided_actions() -> Array[MatchAction]:
	if selected.is_empty():
		return []
	var complete: Array[MatchAction] = _complete_candidates()
	if complete.size() < 2:
		return []
	if _complete_wanted or complete.size() == candidates().size():
		return complete
	return []


## Cet élément agit dans au moins une action : une carte jouable, une entité ou un commandant qui peut
## agir, un bouton.
func is_source(key: String) -> bool:
	for keys: Array in _keys:
		if not keys.is_empty() and keys[0] == key:
			return true
	return false


## Les clés de cette action (voir ActionKeys.of), qui doit être l'une de `actions`.
func keys_of(action: MatchAction) -> Array[String]:
	var keys: Array[String] = []
	var index: int = actions.find(action)
	assert(index >= 0, "cette action n'est pas l'une de celles du sélecteur.")
	if index >= 0:
		keys.assign(_keys[index])
	return keys


func _click_selected(key: String) -> MatchAction:
	var complete: Array[MatchAction] = _complete_candidates()
	if complete.size() == 1:
		return complete[0]
	_complete_wanted = complete.size() > 1
	if key == selected[0] and complete.is_empty():
		cancel()
	return null


## L'action à jouer : la seule qui reste, si tous ses éléments sont choisis. Au premier clic, une
## action qui demande une confirmation attend.
func _unique_complete(first_click: bool) -> MatchAction:
	var remaining: Array[MatchAction] = candidates()
	if remaining.size() != 1 or _complete_candidates().size() != 1:
		return null
	if first_click and CONFIRMED_KINDS.has(remaining[0].kind):
		return null
	return remaining[0]


func _complete_candidates() -> Array[MatchAction]:
	var result: Array[MatchAction] = []
	for index: int in actions.size():
		if _keys[index].size() == selected.size() and _matches(_keys[index], selected):
			result.append(actions[index])
	return result


func _candidates_with(chosen: Array[String]) -> Array[MatchAction]:
	var result: Array[MatchAction] = []
	for index: int in actions.size():
		if _matches(_keys[index], chosen):
			result.append(actions[index])
	return result


## L'action a ces éléments, le premier choisi étant celui qui agit : une carte choisie pour agir n'est
## jamais prise pour la cible d'une autre.
static func _matches(keys: Array, chosen: Array[String]) -> bool:
	if chosen.is_empty():
		return true
	return not keys.is_empty() and keys[0] == chosen[0] and _contains_all(keys, chosen)


static func _contains_all(keys: Array, chosen: Array[String]) -> bool:
	for key: String in chosen:
		if not keys.has(key):
			return false
	return true
