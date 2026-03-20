extends Node

enum BattleState {
	SETUP,
	BATTLE,
	ARMY_ONE_VICTORY,
	ARMY_TWO_VICTORY
}
@export var battle_state = BattleState.SETUP

func rematch():
	battle_state = BattleState.SETUP
