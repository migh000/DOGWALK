class_name ZoneStub
extends Node3D
## The place of a zone of the world that has not arrived yet, in the web build only
## (scripts/web/packs.gd puts one in the small world per zone but the start zone).
## Until the zone's pack is mounted, an invisible fence on the Walls layer covers the zone's
## bounds, so the dogs cannot walk into empty space, and a hint says the area is loading when
## a dog touches it. When the pack is mounted (PackLoader.pack_mounted) the zone's scene is
## added to the world a few nodes per frame, then the fence and the hint go. See
## docs/areas/world.md.

signal filled

## How many nodes are added to the tree per frame while a zone arrives. A node with a script
## comes with its whole subtree, so its _ready sees its children as in the editor.
const SLICE := 8
## The Walls physics layer (layer 7), which both dogs collide with.
const WALLS := 1 << 6
## The Chocomel and Pinda layers (3 and 4): the bodies the hint reacts to.
const DOGS := (1 << 2) | (1 << 3)
const HINT_TEXT := "This area is still loading..."

## The zone's name in packs.json and scripts/web/zones.json.
@export var zone := ""
## The zone's scene, res://web/zones/<zone>.tscn.
@export var scene_path := ""
## The zone's bounds in the world's space. Empty bounds: no fence and no hint. The web build
## leaves them empty for now: the zones overlap the start area until #37 cuts them by
## position.
@export var bounds := AABB()

var fence: StaticBody3D
var _hint_area: Area3D
var _hint_label: Label
var _queue: Array = []
var _filling := false
var _touching := 0
var _frames := 0


func _ready() -> void:
	if bounds.has_volume():
		_make_fence()
	var loader := get_tree().root.get_node_or_null("PackLoader")
	if loader == null:
		return
	if loader.mounted.has(zone):
		fill.call_deferred()
	else:
		loader.pack_mounted.connect(_on_pack_mounted)


func _on_pack_mounted(pack_name: String) -> void:
	if pack_name == zone:
		fill()


func _make_fence() -> void:
	fence = StaticBody3D.new()
	fence.name = "Fence"
	fence.collision_layer = WALLS
	fence.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = bounds.size
	shape.shape = box
	shape.position = bounds.get_center()
	fence.add_child(shape)
	add_child(fence)

	_hint_area = Area3D.new()
	_hint_area.name = "Hint"
	_hint_area.collision_layer = 0
	_hint_area.collision_mask = DOGS
	var near := CollisionShape3D.new()
	var near_box := BoxShape3D.new()
	near_box.size = bounds.size + Vector3.ONE * 2.0
	near.shape = near_box
	near.position = bounds.get_center()
	_hint_area.add_child(near)
	_hint_area.body_entered.connect(func(_b: Node3D) -> void: _set_touching(1))
	_hint_area.body_exited.connect(func(_b: Node3D) -> void: _set_touching(-1))
	add_child(_hint_area)

	var layer := CanvasLayer.new()
	_hint_label = Label.new()
	_hint_label.text = HINT_TEXT
	_hint_label.visible = false
	_hint_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_label.offset_top = -80.0
	_hint_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	layer.add_child(_hint_label)
	add_child(layer)


func _set_touching(step: int) -> void:
	_touching = maxi(_touching + step, 0)
	if _hint_label:
		_hint_label.visible = _touching > 0 and fence != null


## Adds the zone's scene to the world, SLICE nodes per frame; the fence goes at the end.
func fill() -> void:
	if _filling:
		return
	_filling = true
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("zone %s: cannot load %s" % [zone, scene_path])
		return
	var root := packed.instantiate()
	var world := get_parent()
	for part in root.get_children():
		root.remove_child(part)
		_flatten(part, world)
	root.free()


## Puts `node` and, for a node without a script, its children in the queue, parents first.
func _flatten(node: Node, parent: Node) -> void:
	_queue.append([node, parent])
	if node.get_script() != null:
		return
	for c in node.get_children():
		node.remove_child(c)
		_flatten(c, node)


func _process(_delta: float) -> void:
	if not _filling:
		return
	_frames += 1
	var n := 0
	while n < SLICE and not _queue.is_empty():
		var item: Array = _queue.pop_front()
		(item[1] as Node).add_child(item[0])
		n += 1
	if _queue.is_empty():
		_filling = false
		if fence:
			fence.queue_free()
			fence = null
			_hint_label.visible = false
			_hint_area.queue_free()
		print("zone %s: in the world, %d frames" % [zone, _frames])
		filled.emit()
