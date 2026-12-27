extends HTTPRequest
const API="https://api.github.com/repos/CanKucukarslan/V1-Desktop/releases/latest"
const PAGE="https://github.com/CanKucukarslan/V1-Desktop/releases/latest"
const DOWNLOAD="https://github.com/CanKucukarslan/V1-Desktop/releases/download/"
const PACKAGE="V1-Desktop-Portable.zip"
const LIMIT=67108864
var pending:=""
var package_path:=""
var ready_since:=0
var started:=0
var newer:=""
var manual:=false
var busy:=false
var owner_pet

static func version(tag:String) -> PackedInt32Array:
	var numbers:=PackedInt32Array()
	for part in tag.trim_prefix("v").split("."):
		if not part.is_valid_int() or str(part.to_int())!=part or part.to_int()<0 or part.to_int()>65535:
			return PackedInt32Array()
		numbers.append(part.to_int())
	return numbers if numbers.size()==3 else PackedInt32Array()

static func is_newer(tag:String,installed:String) -> bool:
	var a:=version(tag)
	var b:=version(installed)
	if a.is_empty() or b.is_empty():
		return false
	for i in 3:
		if a[i]!=b[i]:
			return a[i]>b[i]
	return false

static func find_package(data:Dictionary,tag:String) -> Dictionary:
	if not tag.begins_with("v") or version(tag).is_empty():
		return {}
	var url:=DOWNLOAD+tag+"/"+PACKAGE
	if not data.get("assets") is Array:
		return {}
	for asset in data.assets:
		if not asset is Dictionary or asset.get("name")!=PACKAGE or asset.get("browser_download_url")!=url:
			continue
		var raw:=str(asset.get("digest",""))
		if not raw.begins_with("sha256:"):
			continue
		var digest:=raw.trim_prefix("sha256:")
		var size:=int(asset.get("size",0))
		if digest.length()==64 and digest[0] not in ["+","-"] and digest.is_valid_hex_number(false) and size>0 and size<=LIMIT:
			return {"url":url,"digest":digest,"size":size}
	return {}

func begin(p) -> void:
	owner_pet=p
	timeout=15
	body_size_limit=524288
	request_completed.connect(done)
	package_path="user://portable-%d.zip"%OS.get_process_id()
	var timer:=Timer.new()
	add_child(timer)
	timer.timeout.connect(check)
	timer.start(86400)
	set_process(false)
	check()

func check(clicked:bool=false) -> void:
	if not owner_pet.tray.visible:
		return
	if busy:
		return
	if clicked and newer!="":
		OS.shell_open(PAGE)
		return
	manual=clicked
	busy=true
	if request(API,["Accept: application/vnd.github+json","User-Agent: V1-Desktop"])!=OK:
		done(-1,0,PackedStringArray(),PackedByteArray())

func status(label:String) -> void:
	owner_pet.menu.set_item_text(owner_pet.menu.get_item_index(5),label)
	owner_pet.tray.tooltip="V1 Desktop" if newer=="" else "V1 Desktop • "+label
	owner_pet.actor.queue_redraw()

func failed() -> void:
	busy=false
	set_process(false)
	if FileAccess.file_exists(package_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(package_path))
	status("Güncellemeleri denetle" if newer=="" else "GitHub’da aç • "+newer)
	if manual:
		OS.alert("Güncelleme alınamadı veya doğrulanamadı. Mevcut sürüm korunuyor.","V1 Desktop")

func done(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray) -> void:
	var json:=JSON.new()
	if result!=RESULT_SUCCESS or code!=200 or json.parse(body.get_string_from_utf8())!=OK or not json.data is Dictionary:
		failed()
		return
	var tag:=str(json.data.get("tag_name",""))
	if version(tag).is_empty() or not tag.begins_with("v") or json.data.get("prerelease",true) or json.data.get("draft",true):
		failed()
		return
	newer=tag if is_newer(tag,ProjectSettings.get_setting("application/config/version","")) else ""
	if newer.is_empty():
		busy=false
		status("Güncellemeleri denetle")
		if manual:
			OS.alert("V1 Desktop güncel.","V1 Desktop")
		return
	var asset:=find_package(json.data,tag)
	if asset.is_empty() or OS.get_executable_path().get_file()!="V1-Desktop.exe":
		failed()
		return
	status("İndiriliyor • "+tag)
	var transfer:=HTTPRequest.new()
	add_child(transfer)
	transfer.timeout=180
	transfer.download_file=package_path
	transfer.body_size_limit=LIMIT
	transfer.accept_gzip=false
	transfer.use_threads=true
	if transfer.request(asset.url,["User-Agent: V1-Desktop"])!=OK:
		transfer.queue_free()
		failed()
		return
	var response:Array=await transfer.request_completed
	transfer.queue_free()
	if response[0]!=RESULT_SUCCESS or response[1]!=200 or FileAccess.get_size(package_path)!=asset.size or FileAccess.get_sha256(package_path)!=asset.digest:
		failed()
		return
	if not owner_pet.windows.update_command("stage "+tag.substr(1)):
		failed()
		return
	pending="checking"
	started=Time.get_ticks_msec()
	set_process(true)

func _process(_delta:float) -> void:
	var state:String=owner_pet.windows.update_state
	if state=="failed" or (state!="ready" and Time.get_ticks_msec()-started>30000):
		failed()
		return
	if state=="applying":
		set_process(false)
		get_tree().quit()
		return
	if state!="ready":
		return
	if pending=="checking":
		pending="ready"
		ready_since=Time.get_ticks_msec()
		status("Yeniden başlatılacak • "+newer)
	var p=owner_pet
	if pending=="ready" and Time.get_ticks_msec()-ready_since>=3000 and p.tray.visible and p.duel.phase in ["host","off"] and not p.concealed and not p.menu.visible and p.mode!="drag" and not p.tossed:
		if not p.windows.update_command("apply"):
			failed()
			return
		pending="sent"
		started=Time.get_ticks_msec()
