extends Node
## The web build's zone stub (source/levels/zone_stub.gd): the fence blocks a body before the
## zone's pack is mounted, the arriving zone is added at most ZoneStub.SLICE nodes per frame,
## and the fence is gone at the end. The zone is a fake one: three parts of ten nodes each,
## in a pack made here with PCKPacker.

const Stub := preload("res://source/levels/zone_stub.gd")
const SRC := "user://test_zone_stub"
const SCENE := "res://tests_fake_zone/fake.tscn"
const PARTS := 3
const PER_PART := 10


class FakeLoader extends Node:
	signal pack_mounted(pack_name: String)
	var mounted: PackedStringArray = []


var loader := FakeLoader.new()
var world := Node3D.new()
var probe := CharacterBody3D.new()


func _ready() -> void:
	var pck := _make_pack()
	loader.name = "PackLoader"
	get_tree().root.add_child.call_deferred(loader)
	await get_tree().process_frame
	add_child(world)
	var stub := Stub.new()
	stub.name = "ZoneStub_fake"
	stub.zone = "fake"
	stub.scene_path = SCENE
	stub.bounds = AABB(Vector3(3, -1, -5), Vector3(10, 4, 10))
	world.add_child(stub)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	probe.add_child(shape)
	probe.collision_layer = 0
	probe.collision_mask = Stub.WALLS
	probe.position = Vector3(0, 0.5, 0)
	world.add_child(probe)
	await get_tree().physics_frame
	await get_tree().physics_frame

	print("Starting tests of unit_tests_fence_blocks_before_mount():")
	assert(not ResourceLoader.exists(SCENE), "the fake zone is there before its pack")
	assert(probe.test_move(probe.global_transform, Vector3(10, 0, 0)), "the fence does not block")
	print("All unit_tests_fence_blocks_before_mount() tests successful!")

	print("Starting tests of unit_tests_slices():")
	assert(ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(pck)), "cannot mount the fake pack")
	var per_frame: Array[int] = []
	var added := [0]
	var count := func(_n: Node) -> void: added[0] += 1
	get_tree().node_added.connect(count)
	var done := [false]
	stub.filled.connect(func() -> void: done[0] = true)
	loader.mounted.append("fake")
	loader.pack_mounted.emit("fake")
	var frames := 0
	while not done[0] and frames < 100:
		await get_tree().process_frame
		per_frame.append(added[0])
		added[0] = 0
		frames += 1
	get_tree().node_added.disconnect(count)
	var total := 0
	for n in per_frame:
		total += n
	assert(done[0], "the zone was not filled in 100 frames")
	assert(per_frame.max() <= Stub.SLICE, "nodes added per frame: %s" % [per_frame])
	assert(total == PARTS * (PER_PART + 1), "%d nodes added, expected %d" % [total, PARTS * (PER_PART + 1)])
	assert(world.get_node_or_null("Part2/Leaf9") != null, "the zone's nodes are not in the world")
	print("All unit_tests_slices() tests successful!")

	print("Starting tests of unit_tests_fence_gone():")
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(not probe.test_move(probe.global_transform, Vector3(10, 0, 0)), "the fence still blocks")
	assert(stub.fence == null, "the fence is still there")
	print("All unit_tests_fence_gone() tests successful!")
	loader.queue_free()
	get_tree().quit()


## Saves the fake zone scene and packs it at SCENE; returns the pack's path.
func _make_pack() -> String:
	DirAccess.make_dir_recursive_absolute(SRC)
	var root := Node3D.new()
	root.name = "Zone_fake"
	for i in PARTS:
		var part := Node3D.new()
		part.name = "Part%d" % i
		root.add_child(part)
		part.owner = root
		for j in PER_PART:
			var leaf := Node3D.new()
			leaf.name = "Leaf%d" % j
			part.add_child(leaf)
			leaf.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	root.free()
	var tscn := SRC + "/fake.tscn"
	ResourceSaver.save(scene, tscn)
	var pck := SRC + "/fake.pck"
	var packer := PCKPacker.new()
	packer.pck_start(pck)
	packer.add_file(SCENE, tscn)
	packer.flush()
	return pck
