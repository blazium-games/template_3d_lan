extends Node3D

# One KayKit adventurer that borrows the shared Rig_Medium animation clips.
const GENERAL := preload("res://assets/kaykit_adventurers/Rig_Medium_General.glb")
const MOVES := preload("res://assets/kaykit_adventurers/Rig_Medium_MovementBasic.glb")
const LOOPED: PackedStringArray = ["Idle_A", "Walking_A"]
const REST_CLIP := "general/Idle_A"
const STRIDE_CLIP := "moves/Walking_A"

static var clip_cache := {}

@export var body_scene: PackedScene
var body: Node3D = null
var clips: AnimationPlayer = null
var striding := false
var busy := false

func _ready() -> void:
	if body_scene != null:
		set_body(body_scene)

func set_body(scene: PackedScene) -> void:
	if body != null:
		body.queue_free()
	body = scene.instantiate()
	add_child(body)
	clips = AnimationPlayer.new()
	body.add_child(clips)
	clips.add_animation_library("general", _library(GENERAL))
	clips.add_animation_library("moves", _library(MOVES))
	clips.animation_finished.connect(_on_clip_done)
	busy = false
	clips.play(REST_CLIP)

# Walk while the pin slides, idle when it stops. One-shot clips win until they end.
func set_striding(moving: bool) -> void:
	if clips == null or busy or moving == striding and clips.is_playing():
		return
	striding = moving
	clips.play(STRIDE_CLIP if moving else REST_CLIP, 0.15)

func play_once(clip: String) -> void:
	if clips == null:
		return
	busy = true
	clips.play(clip, 0.08)

func face_toward(step: Vector3, weight: float) -> void:
	if step.length() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(step.x, step.z), weight)

func _on_clip_done(_clip: StringName) -> void:
	busy = false
	clips.play(STRIDE_CLIP if striding else REST_CLIP, 0.15)

static func _library(scene: PackedScene) -> AnimationLibrary:
	if clip_cache.has(scene.resource_path):
		return clip_cache[scene.resource_path]
	var rig := scene.instantiate()
	var source: AnimationPlayer = rig.find_child("AnimationPlayer", true, false)
	var library := source.get_animation_library("")
	for clip in LOOPED:
		if library.has_animation(clip):
			library.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	rig.free()
	clip_cache[scene.resource_path] = library
	return library
