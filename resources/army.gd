extends Resource
class_name Army

@export var units: Array[Unit] = []
@export var recruitment_queue: Array[Unit] = []
@export var location: Province
var units_prior_to_battle: Array[Unit]

func add_unit_to_recuitment(unit: Unit):
	recruitment_queue.push_back(unit)
	
func recruit_units():
	var turn_recruitment = recruitment_queue.slice(0, location.recruitment_limit - 1)
	units.append_array(turn_recruitment)

func start_battle():
	units_prior_to_battle = units.duplicate_deep(2)
	
func rematch():
	units = units_prior_to_battle.duplicate_deep(2)
