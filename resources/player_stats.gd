class_name PlayerStats
extends Resource
## Stage 3 stat matrix. Held by the GameState autoload; serialized to JSON for auto-save.

const MAX_STAT := 100.0
const MAX_XP := 1000.0

@export var morale: float = 60.0      # Dopamine (Morale) 0-100
@export var stress: float = 30.0      # Stress 0-100
@export var fatigue: float = 20.0     # Fatigue 0-100
@export var xp: float = 0.0           # ProgressionXP 0-1000
@export var day: int = 1
@export var slots: int = 8
@export var money: float = 0.0
@export var counseling_buff_days: int = 0   # 48h morale multiplier, in days
@export var brainrot_uses_today: int = 0
@export var game_launched: bool = false
@export var won: bool = false


func to_dict() -> Dictionary:
	return {
		"morale": morale, "stress": stress, "fatigue": fatigue, "xp": xp,
		"day": day, "slots": slots, "money": money,
		"counseling_buff_days": counseling_buff_days,
		"brainrot_uses_today": brainrot_uses_today,
		"game_launched": game_launched, "won": won,
	}


func from_dict(d: Dictionary) -> void:
	morale = float(d.get("morale", 60.0))
	stress = float(d.get("stress", 30.0))
	fatigue = float(d.get("fatigue", 20.0))
	xp = float(d.get("xp", 0.0))
	day = int(d.get("day", 1))
	slots = int(d.get("slots", 8))
	money = float(d.get("money", 0.0))
	counseling_buff_days = int(d.get("counseling_buff_days", 0))
	brainrot_uses_today = int(d.get("brainrot_uses_today", 0))
	game_launched = bool(d.get("game_launched", false))
	won = bool(d.get("won", false))
