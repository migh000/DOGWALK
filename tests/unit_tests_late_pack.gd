extends Node
## The credits' wait for the web build's late pack (`PackLoader.pending` and `wait_for`, used by
## source/sequences/credits/credits.gd), against a small HTTP server on 127.0.0.1 that serves
## two fake packs and holds the late one back until the test lets it go.

const SRC := "user://test_late_pack"
const NAMES := ["start", "ending"]

var server := TCPServer.new()
var clients: Array[StreamPeerTCP] = []
var buffers: Array[String] = []
var files := {}
var release_late := false


func _ready() -> void:
	unit_tests_no_loader()
	await unit_tests_waits_for_late_pack()
	server.stop()
	get_tree().quit()


## Without a loader (desktop, the editor) there is nothing to wait for: the credits play at once.
func unit_tests_no_loader() -> void:
	print("Starting tests of unit_tests_no_loader():")
	assert(PackLoader.pending(get_tree(), "ending") == null, "a loader was found where none runs")
	print("All unit_tests_no_loader() tests successful!")


## While the late pack is fetched the wait does not end; when it is mounted it ends, and the
## pack's file can be read. A pack the manifest does not name is never waited for.
func unit_tests_waits_for_late_pack() -> void:
	print("Starting tests of unit_tests_waits_for_late_pack():")
	var manifest := _make_packs()
	assert(server.listen(0, "127.0.0.1") == OK, "the test server cannot listen")
	var base := "http://127.0.0.1:%d/" % server.get_local_port()

	var loader := PackLoader.new()
	loader.name = PackLoader.NODE_NAME
	loader.retry_delay = 0.0
	get_tree().root.add_child.call_deferred(loader)
	await loader.ready
	loader.start(manifest, base, PackedStringArray(), PackedStringArray(["start"]))
	await loader.ready_to_play

	assert(PackLoader.pending(get_tree(), "ending") == loader, "the late pack is not pending")
	assert(PackLoader.pending(get_tree(), "not-in-manifest") == null, "waits for a pack not in the manifest")
	assert(loader.pack_bytes("ending") == manifest[1]["bytes"], "pack_bytes: %d" % loader.pack_bytes("ending"))

	var done := [false]
	var waiter := func() -> void:
		await loader.wait_for("ending")
		done[0] = true
	waiter.call()
	for i in 30:
		await get_tree().process_frame
	assert(not done[0], "the wait ended before the late pack arrived")
	assert(not FileAccess.file_exists("res://tests_fake/ending.txt"), "the late pack's file is there too early")

	release_late = true
	while not done[0]:
		await get_tree().process_frame
	assert(loader.mounted.has("ending"), "the late pack is not mounted")
	assert(PackLoader.pending(get_tree(), "ending") == null, "the late pack is still pending")
	assert(loader.fetched_bytes("ending") == loader.pack_bytes("ending"), "fetched_bytes after mounting")
	assert(FileAccess.get_file_as_string("res://tests_fake/ending.txt") == "ending", "the late pack's file is not readable")
	loader.queue_free()
	print("All unit_tests_waits_for_late_pack() tests successful!")


## Writes one pack per name, each holding res://tests_fake/<name>.txt; returns the manifest.
func _make_packs() -> Array:
	DirAccess.make_dir_recursive_absolute(SRC)
	var manifest := []
	for n in NAMES:
		var txt := "%s/%s.txt" % [SRC, n]
		var f := FileAccess.open(txt, FileAccess.WRITE)
		f.store_string(n)
		f.close()
		var pck := "%s/%s.pck" % [SRC, n]
		var packer := PCKPacker.new()
		packer.pck_start(pck)
		packer.add_file("res://tests_fake/%s.txt" % n, txt)
		packer.flush()
		var bytes := FileAccess.get_file_as_bytes(pck)
		files["%s.pck" % n] = bytes
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_SHA256)
		ctx.update(bytes)
		manifest.append({"name": n, "file": "%s.pck" % n, "bytes": bytes.size(),
			"sha256": ctx.finish().hex_encode(), "needs": []})
	return manifest


## A minimal HTTP server: GET /<file> answers the pack; ending.pck only once release_late is set.
func _process(_delta: float) -> void:
	while server.is_connection_available():
		clients.append(server.take_connection())
		buffers.append("")
	for i in range(clients.size() - 1, -1, -1):
		var c := clients[i]
		c.poll()
		if c.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			clients.remove_at(i)
			buffers.remove_at(i)
			continue
		var n := c.get_available_bytes()
		if n > 0:
			buffers[i] += c.get_utf8_string(n)
		if not buffers[i].contains("\r\n\r\n"):
			continue
		var file := buffers[i].get_slice(" ", 1).trim_prefix("/")
		if file == "ending.pck" and not release_late:
			continue
		var body: PackedByteArray = files.get(file, PackedByteArray())
		var head := "HTTP/1.1 %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % [
			"200 OK" if files.has(file) else "404 Not Found", body.size()]
		c.put_data(head.to_utf8_buffer() + body)
		c.disconnect_from_host()
		clients.remove_at(i)
		buffers.remove_at(i)
