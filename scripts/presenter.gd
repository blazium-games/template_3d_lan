extends Node3D

const Rules = preload("res://scripts/rules.gd")
const CALM_INK := Color(0.94, 0.92, 0.98)
const REFUSE_INK := Color(1.0, 0.5, 0.56)
var rules = Rules.new()
var peer := ENetMultiplayerPeer.new()
var card_home := Vector2.ZERO

# Port and host used by F (host) and Space (join). Change them here or in the inspector.
@export var lan_port := 7777
@export var join_host := "127.0.0.1"

@onready var spawn_pin: MeshInstance3D = $SpawnPin
@onready var status_line: Label = $Hud/StatusLine
@onready var host_card: PanelContainer = $Hud/Frame/HostCard
@onready var port_row: Label = $Hud/Frame/HostCard/Rows/PortRow
@onready var host_row: Label = $Hud/Frame/HostCard/Rows/HostRow
@onready var peer_row: Label = $Hud/Frame/HostCard/Rows/PeerRow
@onready var refuse_chime: AudioStreamPlayer = $RefuseChime

func _ready() -> void:
	card_home = host_card.position
	show_keys()
	_pulse_pin()

func show_keys() -> void:
	status_line.text = "F: host on port %d    Space: join %s:%d" % [lan_port, join_host, lan_port]
	status_line.modulate = CALM_INK
	_fill_card()

# The host card mirrors the values F and Space will use.
func _fill_card() -> void:
	port_row.text = "Port        %d" % lan_port
	port_row.modulate = CALM_INK if rules.port_accepted(lan_port) else REFUSE_INK
	host_row.text = "Join host   %s" % (join_host if join_host.strip_edges() != "" else "(empty)")
	host_row.modulate = CALM_INK if join_host.strip_edges() != "" else REFUSE_INK
	peer_row.text = "Peers       %d of 4 max" % rules.peers
	peer_row.modulate = CALM_INK if rules.peer_ok(rules.peers) else REFUSE_INK

func open_host(port: int) -> int:
	if not rules.port_accepted(port):
		return ERR_INVALID_PARAMETER
	return peer.create_server(port)

func open_join(address: String, port: int) -> int:
	if not rules.port_accepted(port) or address.strip_edges() == "":
		return ERR_INVALID_PARAMETER
	return peer.create_client(address, port)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("primary"):
		if rules.may_pit(lan_port, "", true):
			_enter_pit(open_host(lan_port), "host")
		else:
			_refuse("host")
	elif event.is_action_pressed("leap"):
		if rules.may_pit(lan_port, join_host, false):
			_enter_pit(open_join(join_host, lan_port), "join")
		else:
			_refuse("join")

func _refuse(verb: String) -> void:
	status_line.text = "Cannot %s on port %d: use a port from 1 to 65535, a non-empty host, and at most 4 peers" % [verb, lan_port]
	_flag_refusal()

# Red notice, a card shake, and the error tone for every refused host or join.
func _flag_refusal() -> void:
	_fill_card()
	status_line.modulate = REFUSE_INK
	refuse_chime.play()
	var wobble := create_tween()
	for offset in [12.0, -10.0, 7.0, -4.0, 0.0]:
		wobble.tween_property(host_card, "position", card_home + Vector2(offset, 0), 0.04)

# The beacon between the two pads breathes so the scene never looks frozen.
func _pulse_pin() -> void:
	var breath := create_tween().set_loops()
	breath.tween_property(spawn_pin, "scale", Vector3(1.25, 1.0, 1.25), 0.8).set_trans(Tween.TRANS_SINE)
	breath.tween_property(spawn_pin, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_SINE)

# Hand the peer to the SceneTree so it survives the scene change, then advance.
func _enter_pit(result: int, verb: String) -> void:
	if result != OK:
		status_line.text = "Could not %s on port %d (error %d)" % [verb, lan_port, result]
		_flag_refusal()
		return
	multiplayer.multiplayer_peer = peer
	_go("res://scenes/pit.tscn")

func _go(next_path: String) -> void:
	get_tree().change_scene_to_file(next_path)
