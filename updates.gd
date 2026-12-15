extends Node
# Manual Android updates. Only metadata and one verified APK live in this
# flow. No network request is made at boot or during a journey.
enum State { IDLE, CHECKING, CURRENT, AVAILABLE, DOWNLOADING, VERIFYING, READY, FAILED }
const REPO = "jpcpais01/legends-unbound-"
const LATEST = "https://api.github.com/repos/"+REPO+"/releases/latest"
const RELEASES = "https://github.com/"+REPO+"/releases/download/"
const ASSET = "LegendsUnbound.apk"
const PART = "user://kingdom-update.part"
const PREFIX = "kingdom-update-"
const MIB = 1024*1024
const SIZE_LIMIT = 512*MIB

var installed = ProjectSettings.get_setting("application/config/version","")
var state = State.IDLE
var latest = ""
var expected = 0
var digest = ""
var message = ""
var request: HTTPRequest
var received = 0
var idle_time = 0.
var stream: FileAccess
var hash_context: HashingContext

static func version_numbers(version):
	var parts = version.split(".")
	if parts.size()!=3: return []
	var numbers = []
	for part in parts:
		if part.length()>6 or not part.is_valid_int() or part.to_int()<0 or str(part.to_int())!=part:
			return []
		numbers.append(part.to_int())
	return numbers

static func newer(version,base):
	var a = version_numbers(version)
	var b = version_numbers(base)
	if a.is_empty() or b.is_empty(): return false
	for i in 3:
		if a[i]!=b[i]: return a[i]>b[i]
	return false

func apk_path():
	return "user://"+PREFIX+latest+".apk"

func _remove(path):
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)

func _ready():
	# Keep a newer, completed download across a restart. Its digest will
	# be checked again against the current release before installation.
	_remove(PART)
	for file in DirAccess.get_files_at("user://"):
		if not file.begins_with(PREFIX) or not file.ends_with(".apk"): continue
		var version = file.trim_prefix(PREFIX).trim_suffix(".apk")
		if not version_numbers(version).is_empty() and not newer(version,installed):
			_remove("user://"+file)
	set_process(false)

func busy():
	return state in [State.CHECKING,State.DOWNLOADING,State.VERIFYING]

func cancel():
	if request:
		request.cancel_request()
		request.queue_free()
		request = null
	stream = null
	hash_context = null
	_remove(PART)
	set_process(false)
	state = State.IDLE

func _exit_tree():
	if busy(): cancel()

func fail(reason):
	cancel()
	message = reason
	state = State.FAILED

func check_release():
	if busy(): return
	latest = ""
	message = ""
	expected = 0
	digest = ""
	state = State.CHECKING
	_start(LATEST,false)

func _new_request():
	return HTTPRequest.new()

func _start(url,download):
	request = _new_request()
	add_child(request)
	request.use_threads = true
	request.accept_gzip = false
	request.max_redirects = 4 if download else 0
	request.timeout = 1800. if download else 20.
	request.body_size_limit = expected if download else MIB
	if download:
		request.download_file = PART
		request.download_chunk_size = 256*1024
	received = 0
	idle_time = 0.
	set_process(download)
	# A canceled request can finish on the worker just as another starts.
	request.request_completed.connect(_complete.bind(request),CONNECT_ONE_SHOT)
	var headers = PackedStringArray(["User-Agent: Infinite-Kingdom/"+installed])
	if request.request(url,headers)!=OK:
		fail("Could not reach GitHub. Try again.")

func _complete(result,code,_headers,body,source):
	if source!=request: return
	request.queue_free()
	request = null
	set_process(false)
	if code in [403,429]:
		fail("GitHub is busy. Please try again later.")
	elif result in [HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN,HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR]:
		fail("Check the free space on your device.")
	elif result!=HTTPRequest.RESULT_SUCCESS or code!=200:
		fail("Check your connection and try again.")
	elif state==State.CHECKING:
		_read_release(JSON.parse_string(body.get_string_from_utf8()))
	elif state==State.DOWNLOADING:
		_verify(PART)

func _read_release(data):
	if not data is Dictionary or data.get("draft",true) or data.get("prerelease",true):
		fail("No stable release could be verified.")
		return
	var tag = data.get("tag_name")
	if not tag is String or not tag.begins_with("v") or version_numbers(tag.substr(1)).is_empty() or version_numbers(installed).is_empty():
		fail("Unrecognized release version.")
		return
	latest = tag.substr(1)
	if not newer(latest,installed):
		state = State.CURRENT
		return
	var assets = data.get("assets")
	if assets is Array:
		for asset in assets:
			if not asset is Dictionary or asset.get("name")!=ASSET: continue
			if asset.get("state")!="uploaded" or asset.get("browser_download_url")!=RELEASES+tag+"/"+ASSET: break
			var size = asset.get("size")
			var checksum = asset.get("digest")
			if typeof(size) not in [TYPE_INT,TYPE_FLOAT] or size<1 or size>SIZE_LIMIT or size!=int(size): break
			if not checksum is String or not checksum.begins_with("sha256:"): break
			var value = checksum.substr(7).to_lower()
			if value.length()!=64 or not value.is_valid_hex_number(false) or value.begins_with("-") or value.begins_with("+"): break
			digest = value
			expected = int(size)
			if FileAccess.file_exists(apk_path()): _verify(apk_path())
			else: state = State.AVAILABLE
			return
	fail("The Android file is not ready yet.")

func download():
	if state!=State.AVAILABLE: return
	var dir = DirAccess.open("user://")
	var space = dir.get_space_left() if dir else 0
	if space>0 and space<expected+8*MIB:
		fail("Free up space before downloading.")
		return
	state = State.DOWNLOADING
	_start(RELEASES+"v"+latest+"/"+ASSET,true)

func _verify(path):
	stream = FileAccess.open(path,FileAccess.READ)
	if not stream or stream.get_length()!=expected:
		_invalid()
		return
	hash_context = HashingContext.new()
	hash_context.start(HashingContext.HASH_SHA256)
	received = 0
	state = State.VERIFYING
	set_process(true)

func _invalid():
	stream = null
	_remove(apk_path())
	fail("File verification failed. Please retry.")

func _process(dt):
	if state==State.DOWNLOADING:
		var progress = request.get_downloaded_bytes()
		idle_time = idle_time+dt if progress==received else 0.
		received = progress
		if idle_time>45.: fail("Download stalled. Please retry.")
	elif state==State.VERIFYING:
		# Bound memory and work per frame even for a slow phone.
		var count = mini(MIB,expected-received)
		var block = stream.get_buffer(count)
		if block.size()!=count or hash_context.update(block)!=OK:
			_invalid()
			return
		received += count
		if received<expected: return
		var part = stream.get_path()==PART
		stream = null
		if hash_context.finish().hex_encode()!=digest:
			_invalid()
			return
		hash_context = null
		if part and DirAccess.rename_absolute(PART,apk_path())!=OK:
			fail("Could not save the verified file.")
			return
		set_process(false)
		state = State.READY

func install():
	if state!=State.READY: return
	if not FileAccess.file_exists(apk_path()):
		fail("The download is missing. Please retry.")
		return
	if OS.get_name()!="Android":
		message = "Install this APK on an Android device."
		return
	# Godot's Android FileProvider grants the system installer temporary
	# read access to this file. Android checks the signature and asks the user.
	if OS.shell_open(ProjectSettings.globalize_path(apk_path()))!=OK:
		message = "Android could not open the installer."
	else:
		message = "Confirm the update in Android."
