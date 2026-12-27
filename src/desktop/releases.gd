extends HTTPRequest
const API="https://api.github.com/repos/CanKucukarslan/V1-Desktop/releases/latest"
const PAGE="https://github.com/CanKucukarslan/V1-Desktop/releases/latest"
const CACHE="user://releases.cfg"
var newer:=""
var manual:=false
var busy:=false
var retry_at:=0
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

func begin(p) -> void:
	owner_pet=p
	timeout=12
	body_size_limit=524288
	request_completed.connect(done)
	var timer:=Timer.new()
	add_child(timer)
	timer.timeout.connect(check)
	timer.start(900)
	check()

func check(clicked:bool=false) -> void:
	if clicked and newer!="":
		OS.shell_open(PAGE)
		return
	if busy:
		manual=manual or clicked
		return
	if not clicked:
		if not owner_pet.tray.visible:
			return
		var now:=int(Time.get_unix_time_from_system())
		if now<retry_at:
			return
		var cache:=ConfigFile.new()
		if cache.load(CACHE)==OK:
			var age:=now-int(cache.get_value("release","checked",0))
			if age>=0 and age<86400:
				show_version(str(cache.get_value("release","tag","")))
				return
		retry_at=now+3600
	manual=clicked
	busy=true
	if request(API,["Accept: application/vnd.github+json","User-Agent: V1-Desktop"])!=OK:
		done(-1,0,PackedStringArray(),PackedByteArray())

func show_version(tag:String) -> void:
	newer=tag if is_newer(tag,ProjectSettings.get_setting("application/config/version","")) else ""
	var label:="Güncellemeleri denetle" if newer=="" else "Güncelle • "+newer
	owner_pet.menu.set_item_text(owner_pet.menu.get_item_index(5),label)
	owner_pet.tray.tooltip="V1 Desktop" if newer=="" else "V1 Desktop • "+newer+" hazır"
	owner_pet.actor.queue_redraw()

func done(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray) -> void:
	busy=false
	var clicked:=manual
	manual=false
	var json:=JSON.new()
	if result==RESULT_SUCCESS and code==200 and json.parse(body.get_string_from_utf8())==OK and json.data is Dictionary:
		var tag:=str(json.data.get("tag_name",""))
		if not version(tag).is_empty() and not json.data.get("prerelease",true) and not json.data.get("draft",true):
			var cache:=ConfigFile.new()
			cache.set_value("release","checked",int(Time.get_unix_time_from_system()))
			cache.set_value("release","tag",tag)
			cache.save(CACHE)
			show_version(tag)
			if clicked:
				if newer!="":
					OS.shell_open(PAGE)
				else:
					OS.alert("V1 Desktop güncel.","V1 Desktop")
			return
	if clicked:
		OS.alert("Güncelleme denetlenemedi. Daha sonra tekrar dene.","V1 Desktop")
