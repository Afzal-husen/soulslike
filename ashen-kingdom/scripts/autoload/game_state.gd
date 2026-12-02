extends Node
## Autoload "GameState". Session data that must survive level reloads (death, resting).
## Only data that a reload would otherwise lose belongs here.
## Saved to disk after every change, loaded once at startup.

signal souls_changed(amount: int)

const SAVE_PATH := "user://save.cfg"
const TEMP_PATH := "user://save.tmp"

## Bonfire the player respawns at. Empty = level start.
var respawn_bonfire_id: StringName = &""
var lit_bonfires: Array[StringName] = []

## Souls the player carries.
var souls: int = 0
## Souls dropped at the last death, waiting to be picked up.
var has_bloodstain: bool = false
var bloodstain_souls: int = 0
var bloodstain_position: Vector3 = Vector3.ZERO

var defeated_bosses: Array[StringName] = []


func _ready() -> void:
	_load_game()


## Writes a temp file, then renames it, so a crash mid-write never corrupts the old save.
func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("world", "respawn_bonfire_id", respawn_bonfire_id)
	cfg.set_value("world", "lit_bonfires", lit_bonfires)
	cfg.set_value("world", "defeated_bosses", defeated_bosses)
	cfg.set_value("player", "souls", souls)
	cfg.set_value("player", "has_bloodstain", has_bloodstain)
	cfg.set_value("player", "bloodstain_souls", bloodstain_souls)
	cfg.set_value("player", "bloodstain_position", bloodstain_position)
	var err := cfg.save(TEMP_PATH)
	if err != OK:
		push_error("Save failed (%s): %s" % [TEMP_PATH, error_string(err)])
		return
	err = DirAccess.rename_absolute(TEMP_PATH, SAVE_PATH)
	if err != OK:
		push_error("Save failed (rename to %s): %s" % [SAVE_PATH, error_string(err)])


## Missing or unreadable file keeps the defaults (new game).
func _load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	respawn_bonfire_id = cfg.get_value("world", "respawn_bonfire_id", respawn_bonfire_id)
	lit_bonfires.assign(cfg.get_value("world", "lit_bonfires", []))
	defeated_bosses.assign(cfg.get_value("world", "defeated_bosses", []))
	souls = cfg.get_value("player", "souls", souls)
	has_bloodstain = cfg.get_value("player", "has_bloodstain", has_bloodstain)
	bloodstain_souls = cfg.get_value("player", "bloodstain_souls", bloodstain_souls)
	bloodstain_position = cfg.get_value("player", "bloodstain_position", bloodstain_position)


func is_lit(bonfire_id: StringName) -> bool:
	return bonfire_id in lit_bonfires


func light(bonfire_id: StringName) -> void:
	if not is_lit(bonfire_id):
		lit_bonfires.append(bonfire_id)
		save_game()


func is_boss_defeated(boss_id: StringName) -> bool:
	return boss_id in defeated_bosses


func defeat_boss(boss_id: StringName) -> void:
	if not is_boss_defeated(boss_id):
		defeated_bosses.append(boss_id)
		save_game()


func add_souls(amount: int) -> void:
	souls += amount
	souls_changed.emit(souls)
	save_game()


## On death: carried souls become the new bloodstain. Any older bloodstain is lost.
func drop_souls_at(world_position: Vector3) -> void:
	has_bloodstain = souls > 0
	bloodstain_souls = souls
	bloodstain_position = world_position
	souls = 0
	souls_changed.emit(souls)
	save_game()


## Clears the bloodstain first, so the save inside add_souls is consistent.
func recover_bloodstain() -> void:
	if not has_bloodstain:
		return
	var amount := bloodstain_souls
	has_bloodstain = false
	bloodstain_souls = 0
	add_souls(amount)
