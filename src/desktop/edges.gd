extends RefCounted

const SOURCE := "res://native/WindowEdges.bin"
var headroom:=120
var executable:=""
var game_active:=false
var update_state:=""

func update_command(command:String) -> bool:
	if not pipe:
		return false
	pipe.store_line(command)
	pipe.flush()
	return true
var level:=-1.0
var pipe: FileAccess

var tracked_surface:=-1
var tracked_seat:=-1

func track_surface(hwnd:int,support:int) -> void:
	if not pipe or (tracked_surface==hwnd and tracked_seat==support):
		return
	tracked_surface=hwnd
	tracked_seat=support
	pipe.store_line("surface %d %d"%[hwnd,support])
	pipe.flush()

func ignore_peer(pid:int) -> void:
	if pipe:
		pipe.store_line(str(pid))
		pipe.flush()

func startup(op:String) -> int:
	if executable.is_empty() or OS.has_feature("editor"):
		return 2
	return OS.execute(executable,[op,OS.get_executable_path()])

func receive(packet:String) -> void:
	var parts:=packet.split("|")
	last_update=Time.get_ticks_msec()
	if parts.size() in [3,4,5]:
		update_state=parts[4] if parts.size()==5 else ""
		game_active=parts[1]=="game"
		var scale:=65535.0 if parts.size()>=4 else 200.0
		level=-1.0 if parts[2]=="-1" else clampf(parts[2].to_float()/scale,0,1)
	if parts[0]!=last_packet:
		last_packet=parts[0]
		parse(last_packet)

var pending := ""
var edges: Array[PackedInt64Array] = []
var taskbars: Array[PackedInt64Array] = []

func on_taskbar(feet:Vector2,area:Rect2i) -> bool:
	if absf(feet.y-area.end.y)>1:
		return false
	for bar in taskbars:
		if absf(bar[2]-feet.y)<=2 and bar[5]+52<=feet.x and bar[6]-52>=feet.x:
			return true
	return false
var last_update := 0
var last_packet := ""

func start() -> void:
	if OS.get_name() != "Windows":
		return
	var digest := FileAccess.get_sha256(SOURCE)
	if digest.is_empty():
		push_warning("Missing window geometry helper")
		return
	var file := "user://WindowEdges-" + digest.left(12) + ".exe"
	if not FileAccess.file_exists(file) or FileAccess.get_sha256(file) != digest:
		var out := FileAccess.open(file, FileAccess.WRITE)
		if out == null:
			return
		out.store_buffer(FileAccess.get_file_as_bytes(SOURCE))
		out.close()
	if FileAccess.get_sha256(file) != digest:
		return
	executable=ProjectSettings.globalize_path(file)
	var args:=PackedStringArray([str(OS.get_process_id())])
	if not OS.has_feature("editor") and DisplayServer.get_name()=="Windows":
		args.append("widget")
		args.append(str(DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)))
	var proc := OS.execute_with_pipe(executable,args,false)
	pipe = proc.get("stdio")

func poll() -> void:
	if not pipe:
		return
	var chunk := pipe.get_buffer(8192)
	if not chunk.is_empty():
		pending += chunk.get_string_from_ascii()
		var end := pending.rfind("]")
		if end >= 0:
			var begin := pending.rfind("[", end)
			if begin >= 0:
				var packet:=pending.substr(begin + 1, end - begin - 1)
				receive(packet)
			pending = pending.substr(end + 1)
	if Time.get_ticks_msec() - last_update > 1500:
		last_packet=""
		game_active=false
		level=-1.0
		edges.clear()
		taskbars.clear()

func parse(data: String) -> void:
	last_update = Time.get_ticks_msec()
	edges.clear()
	taskbars.clear()
	for row in data.split(";", false):
		var fields := row.split(",")
		if fields.size() == 7:
			var values := PackedInt64Array()
			for field in fields:
				values.append(field.to_int())
			if values[0]==0:
				taskbars.append(values)
			else:
				edges.append(values)

func target(area: Rect2i, feet: Vector2, previous:int=-1) -> PackedInt64Array:
	var best:=PackedInt64Array()
	var lowest:=INF
	for e in edges:
		var left := maxi(area.position.x,e[5])
		var right := mini(area.end.x,e[6])
		if right-left < 128 or e[2] < area.position.y+maxi(146,headroom+14) or e[2] > feet.y-42:
			continue
		var margin:=mini(66,(right-left)>>1)
		var x:=clampi(roundi(feet.x),left+margin,right-margin)
		# Prefer a short approach, room to walk, and some variety.
		var cost:=absf(x-feet.x)+0.45*(feet.y-e[2])-0.24*mini(540,right-left)
		if e[0]==previous:
			cost+=210
		if cost<lowest:
			lowest=cost
			best=PackedInt64Array([e[0],e[1],e[2],e[3],e[4],x])
	return best

func supports(seat: PackedInt64Array) -> bool:
	return not span(seat).is_empty()

# Only the contiguous exposed portion under the current feet is walkable.
func span(seat: PackedInt64Array) -> PackedInt64Array:
	if seat.is_empty():
		return PackedInt64Array()
	for e in edges:
		if e[0] == seat[0] and e[1] == seat[1] and e[2] == seat[2]: # Right/bottom resizing leaves the lip in place.
			if e[5] <= seat[5]-52 and e[6] >= seat[5]+52:
				return PackedInt64Array([e[5], e[6]])
	return PackedInt64Array()

# A manual drop keeps the user's horizontal position. Scan the entire distance
# travelled this frame so a long frame cannot skip a narrow edge.
func landing(area:Rect2i, feet:Vector2, next_y:float, releasing:bool=false, skip:int=-1) -> PackedInt64Array:
	var best := PackedInt64Array()
	var distance := INF
	for e in edges:
		var left := maxi(area.position.x,e[5])
		var right := mini(area.end.x,e[6])
		var top := e[2]
		if e[0]==skip or right-left<124 or top<area.position.y+headroom or top>=area.end.y-12:
			continue
		if feet.x<left-6 or feet.x>right+6:
			continue
		var dy := top-feet.y
		if releasing:
			# Match both the hanging feet and the grab point at the neck.
			if dy < -106 or dy > 16:
				continue
		elif dy<0 or top>next_y:
			continue
		if absf(dy)>=distance:
			continue
		var x := clampi(roundi(feet.x),maxi(left+54,area.position.x+64),mini(right-54,area.end.x-64))
		distance=absf(dy)
		best=PackedInt64Array([e[0],e[1],top,e[3],e[4],x])
	return best
