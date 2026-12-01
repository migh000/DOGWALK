class_name PackLoader
extends Node
## Fetches the web build's packs one at a time, in the order of the manifest (`packs.json`,
## written by scripts/web/split-pck.py), checks each file's sha256 and mounts it. A pack whose
## fetch fails or whose sha256 does not match is never mounted: it is fetched again after
## `retry_delay` seconds. See docs/areas/globals.md.

signal pack_mounted(pack_name: String)
signal pack_rejected(pack_name: String, reason: String)
signal progress(done_bytes: int, total_bytes: int)
## Every pack named in `before_play` is mounted: the game can start.
signal ready_to_play
## Every pack of the manifest is mounted.
signal all_mounted

const STORE := "user://packs"
## The node name the web boot scene gives the loader under the tree's root.
const NODE_NAME := "PackLoader"

## Seconds to wait before fetching a failed pack again.
@export var retry_delay := 5.0

var mounted: PackedStringArray = []
var _queue: Array[Dictionary] = []
var _base := ""
var _before_play: PackedStringArray = []
var _ready_sent := false
var _done_bytes := 0
var _total_bytes := 0
var _http: HTTPRequest
var _bytes := {}


## The loader still fetching `pack_name`, or null when there is nothing to wait for: not the
## web build, a manifest without that pack, or the pack is mounted already.
static func pending(tree: SceneTree, pack_name: String) -> PackLoader:
	var loader := tree.root.get_node_or_null(NODE_NAME) as PackLoader
	if loader == null or not loader.is_pending(pack_name):
		return null
	return loader


## Whether `pack_name` is in the manifest and not mounted yet.
func is_pending(pack_name: String) -> bool:
	for entry in _queue:
		if entry["name"] == pack_name:
			return true
	return false


## The size of `pack_name` in the manifest, in bytes (0 when it is not there).
func pack_bytes(pack_name: String) -> int:
	return _bytes.get(pack_name, 0)


## How much of `pack_name` has arrived, in bytes.
func fetched_bytes(pack_name: String) -> int:
	if mounted.has(pack_name):
		return pack_bytes(pack_name)
	if not _queue.is_empty() and _queue[0]["name"] == pack_name and _http != null:
		return maxi(_http.get_downloaded_bytes(), 0)
	return 0


## Returns once `pack_name` is mounted (at once when it is not pending).
func wait_for(pack_name: String) -> void:
	while is_pending(pack_name):
		await pack_mounted


## Starts fetching. `manifest` is the parsed packs.json; `base_url` is where its files are
## (ends with "/"); `skip` names packs already mounted (the boot pack, which the page loads
## with the engine); `before_play` names the packs the game needs before it starts.
func start(manifest: Array, base_url: String, skip: PackedStringArray, before_play: PackedStringArray) -> void:
	_base = base_url
	_before_play = before_play
	for entry in manifest:
		_total_bytes += int(entry["bytes"])
		_bytes[entry["name"]] = int(entry["bytes"])
		if skip.has(entry["name"]):
			_done_bytes += int(entry["bytes"])
			mounted.append(entry["name"])
		else:
			_queue.append(entry)
	DirAccess.make_dir_recursive_absolute(STORE)
	_http = HTTPRequest.new()
	_http.use_threads = false
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)
	_check_ready()
	_next()


func _next() -> void:
	if _queue.is_empty():
		all_mounted.emit()
		return
	var err := _http.request(_base + String(_queue[0]["file"]))
	if err != OK:
		_retry("cannot start the request (%d)" % err)


func _on_request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var entry := _queue[0]
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_retry("fetch failed (result %d, HTTP %d)" % [result, code])
		return
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(body)
	var sha := ctx.finish().hex_encode()
	if sha != String(entry["sha256"]):
		_retry("sha256 %s, expected %s" % [sha, entry["sha256"]])
		return
	var path := STORE.path_join(String(entry["file"]))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_retry("cannot write %s" % path)
		return
	f.store_buffer(body)
	f.close()
	if not ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(path)):
		_retry("cannot mount %s" % path)
		return
	_queue.pop_front()
	mounted.append(entry["name"])
	_done_bytes += body.size()
	progress.emit(_done_bytes, _total_bytes)
	pack_mounted.emit(entry["name"])
	_check_ready()
	_next()


func _retry(reason: String) -> void:
	var pack_name: String = _queue[0]["name"]
	push_warning("packs: %s rejected: %s; trying again in %.1f s" % [pack_name, reason, retry_delay])
	pack_rejected.emit(pack_name, reason)
	if retry_delay > 0.0:
		await get_tree().create_timer(retry_delay).timeout
	else:
		await get_tree().process_frame
	_next()


var _last_progress := -1


## Reports the bytes of the pack being fetched as they arrive, not only when it is mounted.
func _process(_delta: float) -> void:
	if _http == null or _queue.is_empty():
		return
	var now := _done_bytes + maxi(_http.get_downloaded_bytes(), 0)
	if now != _last_progress:
		_last_progress = now
		progress.emit(now, _total_bytes)


func _check_ready() -> void:
	if _ready_sent:
		return
	for pack_name in _before_play:
		if not mounted.has(pack_name):
			return
	_ready_sent = true
	ready_to_play.emit()
