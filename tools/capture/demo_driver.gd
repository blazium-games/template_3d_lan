extends Node

# Scripted demo for the preview video and a quick smoke test of the loop.
# It plays the opener with fake key presses, hosts on 127.0.0.1 only, joins a
# second ENet peer from this same process, then walks and hits in the pit.
# Every check prints "DEMO ok" or "DEMO FAIL" and the run ends with a summary.
#
# Two-window test of the real host and join keys (start the host first):
#   blazium --path . res://tools/capture/capture.tscn -- lan_role=host
#   blazium --path . res://tools/capture/capture.tscn -- lan_role=join
#
# Opening this scene in the editor does nothing until you press Play.
# Set DEMO_NO_CAPTIONS=1 to hide the caption band, and DEMO_NO_HUD=1 to also hide
# the game HUD (clean frames for the header image).

const OPENER := "res://scenes/opener.tscn"
const TEST_PORT := 27431
const LOOPBACK := "127.0.0.1"
const DRIVER_DEVICE := 77

var lan_role := "demo"
var tick := 0
var passes := 0
var fails := 0
var opener: Node = null
var extra_link: ENetMultiplayerPeer = null
var caption: Label = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("lan_role="):
			lan_role = arg.trim_prefix("lan_role=")
	_build_caption()
	_start_opener.call_deferred()

# Only the driver's own key presses reach the game, so every recording repeats.
func _input(event: InputEvent) -> void:
	if event.device != DRIVER_DEVICE and (event is InputEventKey or event is InputEventMouse or event is InputEventJoypadButton):
		get_viewport().set_input_as_handled()

# The opener becomes the current scene, so its change to the pit leaves this node alive.
func _start_opener() -> void:
	opener = load(OPENER).instantiate()
	get_tree().root.add_child(opener)
	get_tree().current_scene = opener
	opener.lan_port = TEST_PORT
	opener.join_host = LOOPBACK
	# The template hosts on every interface. The demo keeps it on loopback.
	opener.peer.set_bind_ip(LOOPBACK)
	opener.show_keys()
	_say("Opener: F hosts a LAN game, Space joins %s" % LOOPBACK)

func _process(_delta: float) -> void:
	if extra_link != null:
		extra_link.poll()
	tick += 1
	_hide_hud()
	match lan_role:
		"host":
			_host_script()
		"join":
			_join_script()
		_:
			_demo_script()

func _demo_script() -> void:
	match tick:
		45:
			_say("Rejected: port 70000 is outside 1 to 65535")
			opener.lan_port = 70000
			_key(KEY_F, true)
		47:
			_key(KEY_F, false)
		60:
			_check(get_tree().current_scene == opener, "port 70000 keeps the opener")
			_check(opener.open_host(0) == ERR_INVALID_PARAMETER, "port 0 rejected")
			_check(opener.open_join("", TEST_PORT) == ERR_INVALID_PARAMETER, "empty host rejected")
			opener.rules.peers = 5
			_check(not opener.rules.may_pit(TEST_PORT, "", true), "fifth peer rejected")
			opener.rules.peers = 2
		95:
			_say("F: host on %s:%d" % [LOOPBACK, TEST_PORT])
			opener.lan_port = TEST_PORT
			opener.show_keys()
			_key(KEY_F, true)
		97:
			_key(KEY_F, false)
		115:
			var pit := get_tree().current_scene
			_check(pit != null and pit.name == "Follow", "host advanced to the pit")
			_check(multiplayer.multiplayer_peer is ENetMultiplayerPeer and multiplayer.is_server(), "this window is the host")
			_say("A second ENet peer joins %s:%d" % [LOOPBACK, TEST_PORT])
			extra_link = ENetMultiplayerPeer.new()
			_check(extra_link.create_client(LOOPBACK, TEST_PORT) == OK, "client created")
		165:
			_check(extra_link.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, "client linked")
			_check(get_tree().current_scene.link_peers == 1, "host sees one peer")
			_say("WASD slides the pin")
			_key(KEY_D, true)
		195:
			_key(KEY_D, false)
			_key(KEY_W, true)
		215:
			_key(KEY_W, false)
			_key(KEY_A, true)
		255:
			_key(KEY_A, false)
			var pin: Vector3 = get_tree().current_scene.pit_pin.position
			_check(pin.distance_to(Vector3(0, 0.6, 0)) > 0.5, "pin moved to %s" % pin)
			_say("F: spawn a marker and take one hit")
		270, 295, 320:
			_key(KEY_F, true)
		272, 297, 322:
			_key(KEY_F, false)
		340:
			var rules = get_tree().current_scene.rules
			_check(rules.vitality == 7 and rules.next_marker == 4, "three hits, three markers")
			_say("Esc pauses")
			_key(KEY_ESCAPE, true)
		342:
			_key(KEY_ESCAPE, false)
		350:
			_check(get_tree().paused, "Esc paused the tree")
		375:
			_key(KEY_ESCAPE, true)
		377:
			_key(KEY_ESCAPE, false)
			_say("The second peer leaves")
			extra_link.close()
			extra_link = null
		420:
			_check(not get_tree().paused, "Esc resumed")
			_check(get_tree().current_scene.link_peers == 0, "host sees the peer leave")
			_finish()

# Two windows: this one hosts with the real F key and waits for a join.
func _host_script() -> void:
	if tick == 20:
		_key(KEY_F, true)
	elif tick == 22:
		_key(KEY_F, false)
	elif passes == 0 and tick > 30 and get_tree().current_scene.name == "Follow" and get_tree().current_scene.link_peers > 0:
		_check(true, "host saw a peer join")
		_say("A peer joined. Closing in a few seconds.")
	elif passes > 0 and get_tree().current_scene.link_peers == 0:
		# Stay up until the joiner has seen the link and left.
		_finish()
	elif tick == 1800 and passes == 0:
		_check(false, "no peer joined in time")
		_finish()

# Two windows: this one joins with the real Space key.
func _join_script() -> void:
	if tick == 20:
		_key(KEY_SPACE, true)
	elif tick == 22:
		_key(KEY_SPACE, false)
	elif tick > 30 and get_tree().current_scene.name == "Follow" and get_tree().current_scene._role() == "joined":
		_check(true, "joined the host")
		multiplayer.multiplayer_peer.close()
		_finish()
	elif tick == 1800:
		_check(false, "did not join in time")
		_finish()

func _hide_hud() -> void:
	var scene := get_tree().current_scene
	if OS.get_environment("DEMO_NO_HUD") == "1" and scene != null and scene.has_node("Hud"):
		scene.get_node("Hud").visible = false

func _finish() -> void:
	print("DEMO done: role=%s pass=%d fail=%d" % [lan_role, passes, fails])
	_say("Demo done: %d checks passed, %d failed" % [passes, fails])
	if lan_role != "demo":
		get_tree().quit(fails)

func _check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
		print("DEMO ok: ", what)
	else:
		fails += 1
		print("DEMO FAIL: ", what)

func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	event.device = DRIVER_DEVICE
	Input.parse_input_event(event)

func _say(text: String) -> void:
	caption.text = text
	print("DEMO caption: ", text)

func _build_caption() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	layer.visible = OS.get_environment("DEMO_NO_CAPTIONS") != "1"
	add_child(layer)
	var band := ColorRect.new()
	band.color = Color(0.137, 0.11, 0.216, 0.88)
	band.position = Vector2(0, 652)
	band.size = Vector2(1280, 68)
	layer.add_child(band)
	var accent := ColorRect.new()
	accent.color = Color(0.678, 0.255, 0.871)
	accent.position = Vector2(0, 652)
	accent.size = Vector2(1280, 4)
	layer.add_child(accent)
	caption = Label.new()
	caption.position = Vector2(28, 664)
	caption.size = Vector2(1224, 48)
	caption.add_theme_font_override("font", load("res://assets/font_m5x7/m5x7.ttf"))
	caption.add_theme_font_size_override("font_size", 48)
	layer.add_child(caption)
