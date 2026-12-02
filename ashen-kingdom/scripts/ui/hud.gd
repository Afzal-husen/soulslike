extends CanvasLayer
## Player HUD. Listens to components through signals; holds no game state.

@export var health: HealthComponent
@export var stamina: StaminaComponent
@export var flask: FlaskComponent
@export var death_text_delay: float = 1.0
@export var death_text_fade: float = 1.0
## The screen fades in from black on every level load (start, death, rest).
@export var load_fade_time: float = 0.6

@onready var _health_bar: ProgressBar = $HealthBar
@onready var _stamina_bar: ProgressBar = $StaminaBar
@onready var _death_label: Label = $DeathLabel
@onready var _announcement: Label = $Announcement
@onready var _prompt: Label = $Prompt
@onready var _fade: ColorRect = $Fade
@onready var _souls_label: Label = $Souls
@onready var _flasks_label: Label = $Flasks
@onready var _boss_name: Label = $BossName
@onready var _boss_bar: ProgressBar = $BossBar

var _shown_souls: int = 0
var _souls_tween: Tween = null
var _boss_health: HealthComponent = null


func _ready() -> void:
	hide_boss()
	_death_label.modulate.a = 0.0
	_announcement.modulate.a = 0.0
	_prompt.text = ""
	_fade.modulate.a = 1.0
	create_tween().tween_property(_fade, "modulate:a", 0.0, load_fade_time)
	_set_souls_text(GameState.souls)
	GameState.souls_changed.connect(_on_souls_changed)
	if health:
		health.health_changed.connect(_on_health_changed)
		health.died.connect(_on_died)
		_on_health_changed(health.current, health.max_health)
	if stamina:
		stamina.stamina_changed.connect(_on_stamina_changed)
		_on_stamina_changed(stamina.current, stamina.max_stamina)
	_flasks_label.visible = flask != null
	if flask:
		# Flask may run _ready (and emit) before or after the HUD, so read it once here too.
		flask.charges_changed.connect(_on_flask_charges_changed)
		_on_flask_charges_changed(flask.charges, flask.max_charges)


func show_prompt(text: String) -> void:
	_prompt.text = text


func announce(text: String) -> void:
	_announcement.text = text
	var tween := create_tween()
	tween.tween_property(_announcement, "modulate:a", 1.0, 0.3)
	tween.tween_interval(0.9)
	tween.tween_property(_announcement, "modulate:a", 0.0, 0.3)


func fade_out(duration: float) -> void:
	create_tween().tween_property(_fade, "modulate:a", 1.0, duration)


func show_boss(boss_name: String, boss_health: HealthComponent) -> void:
	_boss_health = boss_health
	_boss_name.text = boss_name
	_boss_health.health_changed.connect(_on_boss_health_changed)
	_on_boss_health_changed(boss_health.current, boss_health.max_health)
	_boss_name.visible = true
	_boss_bar.visible = true


func hide_boss() -> void:
	if _boss_health and is_instance_valid(_boss_health) and _boss_health.health_changed.is_connected(_on_boss_health_changed):
		_boss_health.health_changed.disconnect(_on_boss_health_changed)
	_boss_health = null
	_boss_name.visible = false
	_boss_bar.visible = false


func _on_boss_health_changed(current: float, maximum: float) -> void:
	_boss_bar.max_value = maximum
	_boss_bar.value = current


func _on_souls_changed(amount: int) -> void:
	if _souls_tween:
		_souls_tween.kill()
	_souls_tween = create_tween()
	_souls_tween.tween_method(_set_souls_text, _shown_souls, amount, 0.5)


func _set_souls_text(amount: int) -> void:
	_shown_souls = amount
	_souls_label.text = str(amount)


func _on_health_changed(current: float, maximum: float) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current


func _on_stamina_changed(current: float, maximum: float) -> void:
	_stamina_bar.max_value = maximum
	_stamina_bar.value = current


func _on_flask_charges_changed(current: int, _maximum: int) -> void:
	_flasks_label.text = "Flasks: %d" % current


func _on_died() -> void:
	var tween := create_tween()
	tween.tween_interval(death_text_delay)
	tween.tween_property(_death_label, "modulate:a", 1.0, death_text_fade)
