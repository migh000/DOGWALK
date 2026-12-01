extends Node
## The web build's pack loader (source/globals/pack_loader.gd), against a small HTTP server on
## 127.0.0.1 that serves three fake packs. The second pack arrives with wrong bytes the first
## time: the loader must reject it, fetch it again and mount it, and mount the three in order.

const SRC := "user://test_pack_loader"
const NAMES := ["alpha", "beta", "gamma"]
const Loader := preload("res://source/globals/pack_loader.gd")

var server := TCPServer.new()
var clients: Array[StreamPeerTCP] = []
var buffers: Array[String] = []
var files := {}
var requests := {}


func _ready() -> void:
	print("Starting tests of unit_tests_mount_order_and_retry():")
	var manifest := _make_packs()
	assert(server.listen(0, "127.0.0.1") == OK, "the test server cannot listen")
	var base := "http://127.0.0.1:%d/" % server.get_local_port()

	var loader := Loader.new()
	loader.retry_delay = 0.0
	add_child(loader)
	var order: Array[String] = []
	var rejected: Array[String] = []
	var ready_at := [-1]
	loader.pack_mounted.connect(func(n: String) -> void: order.append(n))
	loader.pack_rejected.connect(func(n: String, _r: String) -> void: rejected.append(n))
	loader.ready_to_play.connect(func() -> void: ready_at[0] = order.size())
	loader.start(manifest, base, PackedStringArray(), PackedStringArray(["alpha", "beta"]))
	await loader.all_mounted

	assert(order == ["alpha", "beta", "gamma"], "mount order: %s" % [order])
	assert(rejected == ["beta"], "rejected: %s" % [rejected])
	assert(requests.get("beta.pck", 0) == 2, "beta fetched %d times" % requests.get("beta.pck", 0))
	assert(ready_at[0] == 2, "ready to play after %d packs, not after alpha and beta" % ready_at[0])
	for n in NAMES:
		var path := "res://tests_fake/%s.txt" % n
		assert(FileAccess.get_file_as_string(path) == n, "%s not readable after mounting" % path)
	print("All unit_tests_mount_order_and_retry() tests successful!")
	server.stop()
	get_tree().quit()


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


## A minimal HTTP server: GET /<file> answers the pack; beta's first answer is corrupted.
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
		requests[file] = requests.get(file, 0) + 1
		var body: PackedByteArray = files.get(file, PackedByteArray())
		if file == "beta.pck" and requests[file] == 1:
			body = body.duplicate()
			body[body.size() - 1] = body[body.size() - 1] ^ 0xFF
		var head := "HTTP/1.1 %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % [
			"200 OK" if files.has(file) else "404 Not Found", body.size()]
		c.put_data(head.to_utf8_buffer() + body)
		c.disconnect_from_host()
		clients.remove_at(i)
		buffers.remove_at(i)
