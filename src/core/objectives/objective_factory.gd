class_name ObjectiveFactory
extends RefCounted
## Les types d'objectifs, retrouvés par leur id dans data/scenarios.csv. Un nouveau type d'objectif
## s'ajoute ici et dans TYPES.

const TYPES: Array[String] = [CardIds.CONTAIN_INVASION_OBJECTIVE, CardIds.DECIMATE_OBJECTIVE]


static func is_known(type: String) -> bool:
	return TYPES.has(type)


## Contenir l'invasion se gagne à partir d'un tour de l'adversaire : le scénario doit le préciser.
static func needs_start_turn(type: String) -> bool:
	return type == CardIds.CONTAIN_INVASION_OBJECTIVE


## L'objectif du joueur `owner_index`, ou null si le type est inconnu.
static func create(data: ObjectiveData, owner_index: int) -> Objective:
	match data.type:
		CardIds.CONTAIN_INVASION_OBJECTIVE:
			return ContainInvasionObjective.new(owner_index, data)
		CardIds.DECIMATE_OBJECTIVE:
			return DecimateObjective.new(owner_index, data)
	return null
