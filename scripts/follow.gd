extends Node3D

const Rules = preload("res://scripts/rules.gd")
const KNIGHT := preload("res://assets/kaykit_adventurers/Knight.glb")
const ROGUE := preload("res://assets/kaykit_adventurers/Rogue.glb")
const BLAZE := Color(0.678, 0.255, 0.871)
const PIN_STEP := 3.0
const DECK_EDGE := 4.5
const SHAKE_PUSH := 0.3
var rules = Rules.new()
var link_peers := 0
var shake := 0.0
var eye_home := Vector3.ZERO
var marker_ink: StandardMaterial3D = null

@onready var pit_pin: MeshInstance3D = $PitPin
@onready var pin_crew: Node3D = $PitPin/Crew
@onready var peer_slots: Node3D = $PeerSlots
@onready var marker_root: Node3D = $Markers
@onready var rig_eye: Camera3D = $RigEye
@onready var status_line: Label = $Hud/StatusLine
@onready var notice_line: Label = $Hud/Frame/NoticeLine
@onready var vitality_bar: ProgressBar = $Hud/Frame/VitalityBar
@onready var hurt_flash: ColorRect = $Hud/Frame/HurtFlash

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_link_up)
	multiplayer.peer_disconnected.connect(_on_link_down)
	eye_home = rig_eye.position
	vitality_bar.max_value = rules.vitality
	vitality_bar.value = rules.vitality
	_dress_crews()
	pin_crew.play_once("general/Spawn_Ground")
	$Chimes/Linked.play()
	_notice("Hosting: waiting for peers" if _role() == "hosting" else "You are in the pit as %s" % _role())

# The host is the Knight, a joiner is the Rogue. Linked peers wear the other outfit.
func _dress_crews() -> void:
	var joined := not multiplayer.is_server()
	pin_crew.set_body(ROGUE if joined else KNIGHT)
	for slot in peer_slots.get_children():
		slot.set_body(KNIGHT if joined else ROGUE)
		slot.visible = false

func _on_link_up(id: int) -> void:
	link_peers += 1
	_show_peers()
	$Chimes/Linked.play()
	_notice("Linked to the host" if id == 1 else "A peer linked: %d linked now" % link_peers)

func _on_link_down(_id: int) -> void:
	link_peers = maxi(link_peers - 1, 0)
	_show_peers()
	$Chimes/Left.play()
	_notice("A peer left: %d linked now" % link_peers)

func _show_peers() -> void:
	var shown := 0
	for slot in peer_slots.get_children():
		var was_visible: bool = slot.visible
		slot.visible = shown < link_peers
		if slot.visible and not was_visible:
			slot.play_once("general/Spawn_Ground")
		shown += 1

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("primary") and rules.peer_ok(2):
		rules.peers = 2
		var was_spent: bool = rules.vitality == 0
		var marker := rules.spawn_marker()
		var spot := Vector3(float(marker), 0.6, 0)
		rules.note_spot(marker, spot)
		rules.apply_hit(1)
		pit_pin.position = spot
		_drop_beacon(marker, spot)
		_feel_hit(was_spent)

# WASD (or the d-pad) slides the pin around the deck.
func _physics_process(delta: float) -> void:
	var step := Input.get_vector("stride_west", "stride_east", "stride_north", "stride_south")
	var spot := pit_pin.position + Vector3(step.x, 0, step.y) * PIN_STEP * delta
	spot.x = clampf(spot.x, -DECK_EDGE, DECK_EDGE)
	spot.z = clampf(spot.z, -DECK_EDGE, DECK_EDGE)
	pit_pin.position = spot
	pin_crew.set_striding(step.length() > 0.1)
	pin_crew.face_toward(Vector3(step.x, 0, step.y), 0.25)

func _process(delta: float) -> void:
	status_line.text = "%s    linked peers %d    vitality %d    next marker %d" % [
		_role(), link_peers, rules.vitality, rules.next_marker
	]
	_settle_shake(delta)

func _role() -> String:
	var link := multiplayer.multiplayer_peer
	if link == null or link is OfflineMultiplayerPeer:
		return "offline"
	match link.get_connection_status():
		MultiplayerPeer.CONNECTION_CONNECTING:
			return "joining"
		MultiplayerPeer.CONNECTION_CONNECTED:
			return "hosting" if multiplayer.is_server() else "joined"
	return "no host found"

# A numbered pad stays where the marker spawned; a beam rises and fades over it.
func _drop_beacon(marker: int, spot: Vector3) -> void:
	var pad := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.04
	pad.mesh = disc
	pad.material_override = _marker_ink()
	marker_root.add_child(pad)
	pad.position = Vector3(spot.x, 0.03, spot.z)
	var tag := Label3D.new()
	tag.text = "#%d" % marker
	tag.font = load("res://assets/font_m5x7/m5x7.ttf")
	tag.font_size = 64
	tag.pixel_size = 0.008
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = BLAZE.lightened(0.5)
	tag.outline_modulate = Color(0.137, 0.11, 0.216)
	tag.position = Vector3(0, 0.25, 0.55)
	pad.add_child(tag)
	pad.scale = Vector3(0.1, 1, 0.1)
	create_tween().tween_property(pad, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_raise_beam(pad)
	$Chimes/Spawned.play()

func _raise_beam(pad: Node3D) -> void:
	var beam := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.18
	tube.bottom_radius = 0.3
	tube.height = 3.0
	beam.mesh = tube
	var glow := _marker_ink().duplicate() as StandardMaterial3D
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color.a = 0.55
	beam.material_override = glow
	pad.add_child(beam)
	beam.position.y = 1.5
	beam.scale = Vector3(1, 0.05, 1)
	var rise := create_tween()
	rise.tween_property(beam, "scale", Vector3.ONE, 0.18)
	rise.tween_property(glow, "albedo_color:a", 0.0, 0.6)
	rise.tween_callback(beam.queue_free)

func _marker_ink() -> StandardMaterial3D:
	if marker_ink == null:
		marker_ink = StandardMaterial3D.new()
		marker_ink.albedo_color = BLAZE
		marker_ink.emission_enabled = true
		marker_ink.emission = BLAZE
		marker_ink.emission_energy_multiplier = 2.0
	return marker_ink

# Every hit: flinch clip, red flash, a "-1" that floats up, a short shake, and the bar drops.
func _feel_hit(was_spent: bool) -> void:
	pin_crew.play_once("general/Hit_A")
	$Chimes/Struck.play()
	shake = SHAKE_PUSH
	hurt_flash.color.a = 0.35
	create_tween().tween_property(hurt_flash, "color:a", 0.0, 0.3)
	create_tween().tween_property(vitality_bar, "value", float(rules.vitality), 0.25)
	_float_text("-1" if not was_spent else "0", pit_pin.position + Vector3(0, 1.4, 0))
	if was_spent:
		_notice("Vitality is already 0: the hit is clamped, the marker still spawns")
	else:
		_notice("Marker #%d spawned, the pin took one hit" % (rules.next_marker - 1))

func _float_text(text: String, spot: Vector3) -> void:
	var pop := Label3D.new()
	pop.text = text
	pop.font = load("res://assets/font_m5x7/m5x7.ttf")
	pop.font_size = 96
	pop.pixel_size = 0.01
	pop.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pop.modulate = Color(1, 0.4, 0.45)
	pop.outline_modulate = Color(0.137, 0.11, 0.216)
	add_child(pop)
	pop.position = spot
	var drift := create_tween().set_parallel()
	drift.tween_property(pop, "position", spot + Vector3(0, 1.0, 0), 0.7)
	drift.tween_property(pop, "modulate:a", 0.0, 0.7).set_delay(0.2)
	drift.chain().tween_callback(pop.queue_free)

func _settle_shake(delta: float) -> void:
	shake = maxf(shake - delta, 0.0)
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.5
	rig_eye.position = eye_home + jolt

func _notice(text: String) -> void:
	notice_line.text = text
	notice_line.modulate.a = 1.0
	notice_line.scale = Vector2(1.08, 1.08)
	create_tween().tween_property(notice_line, "scale", Vector2.ONE, 0.2)
