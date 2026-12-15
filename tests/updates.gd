extends SceneTree
# Exercise GitHub metadata, the download boundary and the private file cache
# without contacting a server or opening an Android activity.
const Updates = preload("res://updates.gd")
const S = Updates.State
const SAMPLE = "test payload"
var failures = 0

class Simulated extends "res://updates.gd":
	var url = ""
	func _start(target,downloading):
		url = target
		request = HTTPRequest.new()
		add_child(request)
		received = 0
		idle_time = 0.
		set_process(downloading)

	func finish(code,body,result=HTTPRequest.RESULT_SUCCESS):
		_complete(result,code,[],body.to_utf8_buffer(),request)

func check(ok,what):
	if ok: print("PASS: ",what)
	else:
		printerr("FAIL: ",what)
		failures+=1

func release(tag="v0.20.1"):
	return {"draft":false,"prerelease":false,"tag_name":tag,"assets":[
		{"name":Updates.ASSET,"state":"uploaded","browser_download_url":Updates.RELEASES+tag+"/"+Updates.ASSET,
		"size":SAMPLE.length(),"digest":"sha256:"+SAMPLE.sha256_text()}]}

func write(path,text):
	var f = FileAccess.open(path,FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _initialize():
	run.call_deferred()

func run():
	if not OS.has_environment("XDG_DATA_HOME") or FileAccess.file_exists("user://relics.cfg") or not DirAccess.get_files_at("user://").is_empty():
		quit(2)
		return
	var u = Simulated.new()
	u.installed = "0.19.9"
	var old = "user://kingdom-update-0.18.1.apk"
	write(old,SAMPLE)
	write(Updates.PART,"partial")
	write("user://relics.cfg","untouched")
	root.add_child(u)
	check(not FileAccess.file_exists(old) and not FileAccess.file_exists(Updates.PART),"startup cleans stale and incomplete APKs")
	check(u.url.is_empty() and u.state==S.IDLE,"no network activity on startup")
	check(Updates.newer("0.19.10",u.installed) and Updates.newer("1.0.0",u.installed),"numeric patch, minor and major ordering")
	for tag in ["v0.19.9","v0.19.8","v0.9.15"]:
		u.check_release()
		u.finish(200,JSON.stringify(release(tag)))
		check(u.state==S.CURRENT,"never offer equal or older "+tag)
	for tag in ["1.0.0","v1.0","v1..4","v1.0.0-beta","v2.00.0","v2.-1.3","v1.0.1/../../"]:
		u._read_release(release(tag))
		check(u.state==S.FAILED,"reject malformed tag "+tag)
	for key in ["draft","prerelease"]:
		var data = release()
		data[key] = true
		u._read_release(data)
		check(u.state==S.FAILED,"exclude "+key)
	var missing = release()
	missing.assets.clear()
	u._read_release(missing)
	check(u.state==S.FAILED,"release still waiting for its attachment")
	for change in [{"browser_download_url":"https://example.org/LegendsUnbound.apk"},{"name":"wrong.apk"},{"state":"new"},
			{"digest":null},{"digest":"sha256:abc"},{"size":0},{"size":12.5},{"size":Updates.SIZE_LIMIT+1}]:
		var data = release()
		data.assets[0].merge(change,true)
		u._read_release(data)
		check(u.state==S.FAILED,"reject invalid asset "+str(change))
	for code in [403,429,500]:
		u.check_release()
		u.finish(code,"")
		check(u.state==S.FAILED and not u.message.is_empty(),"show retry on HTTP "+str(code))
	u.check_release()
	u.finish(0,"",HTTPRequest.RESULT_CANT_CONNECT)
	check(u.state==S.FAILED,"offline check can be retried")
	u.check_release()
	var canceled = u.request
	u.cancel()
	u.check_release()
	u._complete(0,200,[],PackedByteArray(),canceled)
	check(u.state==S.CHECKING and u.url==Updates.LATEST,"ignore a callback from a canceled request")
	u.finish(200,JSON.stringify(release()))
	check(u.state==S.AVAILABLE and not u.request and u.latest=="0.20.1","wait for consent before downloading")
	u.download()
	check(u.url==Updates.RELEASES+"v0.20.1/"+Updates.ASSET and u.state==S.DOWNLOADING,"download only the chosen release")
	write(Updates.PART,"partial")
	u._process(46.)
	check(u.state==S.FAILED and not FileAccess.file_exists(Updates.PART),"clean partial download after a stall")
	for text in ["short","TEST PAYLOAD",SAMPLE]:
		u._read_release(release())
		u.download()
		write(Updates.PART,text)
		u.finish(200,"")
		if u.state==S.VERIFYING: u._process(.01)
		if text!=SAMPLE:
			check(u.state==S.FAILED and not FileAccess.file_exists(u.apk_path()),"reject wrong size or checksum "+text)
		else:
			check(u.state==S.READY and FileAccess.file_exists(u.apk_path()) and not FileAccess.file_exists(Updates.PART),"promote verified APK only")
	u._read_release(release())
	check(u.state==S.VERIFYING,"verify a cached download before reuse")
	u._process(.01)
	check(u.state==S.READY,"verified cache does not require another download")
	write(u.apk_path(),"TEST PAYLOAD")
	u._read_release(release())
	u._process(.01)
	check(u.state==S.FAILED and not FileAccess.file_exists(u.apk_path()),"remove corrupt cached APK")
	u._read_release(release())
	u.download()
	write(Updates.PART,SAMPLE)
	u.finish(200,"")
	u.cancel()
	check(u.state==S.IDLE and not FileAccess.file_exists(Updates.PART),"cancel during verification")
	check(FileAccess.get_file_as_string("user://relics.cfg")=="untouched","leave campaign data intact")
	u.queue_free()
	await process_frame
	quit(1 if failures else 0)
