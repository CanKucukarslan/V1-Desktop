extends RefCounted
const POINTS=preload("res://src/visuals/hat_points.gd").DATA
var note:="İyi yıllar, dostum!"
const INK=Color("100f2e")
const RED=Color("e73753")
const GOLD=Color("ffcb47")
const ICE=Color("d7f6ff")
var enabled:=true
const SETTINGS="user://holiday.cfg"
const WAKE_TILT=[1.0,1.0,1.0,0.8,0.38,-0.03,-0.23,-0.19,-0.06,0.08,0.1,0.04,0.0,0.0]

func load_setting() -> void:
	var config:=ConfigFile.new()
	if config.load(SETTINGS)==OK:
		enabled=config.get_value("holiday","enabled",true)

func save_setting() -> void:
	var config:=ConfigFile.new()
	config.set_value("holiday","enabled",enabled)
	if config.save(SETTINGS)!=OK:
		push_warning("Yılbaşı tercihi kaydedilemedi.")

# Match the head joint and pitch used by the three sleeping sprite sheets.
func resting_pose(clip:String,j:int,top:int) -> Transform2D:
	var lean:=1.0
	var breath:=0.0
	if clip=="doze":
		lean=smoothstep(0,11,j)
	elif clip=="wake":
		lean=WAKE_TILT[j]
	else:
		breath=sin(j*PI/8)
	var tilt:=-0.77*lean+0.035*breath
	var joint:=Vector2(56+29-3*lean,top+17+4*lean-breath)
	var brim:=joint+Vector2(-1,-6).rotated(tilt)
	return Transform2D(tilt,brim.round())


func load_card() -> void:
	var path:=OS.get_executable_path().get_base_dir().path_join("Hediye.txt")
	if OS.has_feature("editor") or not FileAccess.file_exists(path):
		return
	var file:=FileAccess.open(path,FileAccess.READ)
	if file:
		file.get_line() # Legacy first line, reserved for the former recipient field.
		var note_line:=file.get_line().strip_edges()
		if not note_line.is_empty():
			note=note_line.left(38)

func hat(c:Node2D,base:Vector2,sway:int=0) -> void:
	if not enabled:
		return
	var pom:=base+Vector2(12,-5+sway)
	for outline in [true,false]:
		var pad:=1 if outline else 0
		for y in 8:
			var x:=roundi(y*0.7)
			var w:=14-y
			c.draw_rect(Rect2(base+Vector2(x-7,-3-y),Vector2(w,1)).grow(pad),INK if outline else RED)
			if not outline:
				c.draw_rect(Rect2(base+Vector2(x-7,-3-y),Vector2(3,1)),Color("ad1744"))
		c.draw_line(base+Vector2(4,-9),pom,INK if outline else RED,5 if outline else 3)
		c.draw_rect(Rect2(base+Vector2(-8,-3),Vector2(16,3)).grow(pad),INK if outline else ICE)
		c.draw_rect(Rect2(pom-Vector2(2,2),Vector2(5,5)).grow(pad),INK if outline else ICE)
	c.draw_rect(Rect2(base+Vector2(-6,-3),Vector2(13,1)),Color.WHITE)
	c.draw_rect(Rect2(pom-Vector2(1,1),Vector2(2,2)),Color.WHITE)

func dress(c:Node2D,clip:String,j:int,top:int) -> void:
	if not enabled:
		return
	if clip in ["doze","sleep","wake"]:
		c.draw_set_transform_matrix(resting_pose(clip,j,top))
		hat(c,Vector2.ZERO)
		c.draw_set_transform(Vector2.ZERO)
		return
	var points:Array=POINTS[clip]
	var pt:Array=points[j%points.size()]
	var base:=Vector2(56+pt[0]+6,top+pt[1]-4)
	if clip=="poses":
		base.x-=5
		base.y+=2
	hat(c,base,roundi(sin(j*0.72)))

func snow(c:Node2D,frame:int,top:int,waking:bool) -> void:
	if not enabled:
		return
	var depth:=maxf(0,1-frame/4.0) if waking else minf(1,frame/46.0)
	for k in 20:
		var x:=4+(k*29)%55
		var y:=-12+(frame*(1+k%3)+7*k)%45
		if not waking and y<18+abs(x-27)/3:
			c.draw_rect(Rect2(56+x+round(sin(frame*0.3+k)*2),top+y,1+k%2,1+k%2),ICE)
	for ledge in [Vector2(17,8),Vector2(41,21),Vector2(48,26),Vector2(12,32),Vector2(28,35)]:
		var w:=roundi(depth*6)
		for x in range(-w,w+1):
			var h:=roundi(depth*(2+cos(x*0.75)))
			if h>0:
				c.draw_rect(Rect2(56+ledge.x+x,top+ledge.y-h,1,h),Color.WHITE if x%3 else ICE)

func banner(c:Node2D,text:String,y:int,side:int=1) -> void:
	c.draw_set_transform(Vector2(84,y),0,Vector2(side,1))
	var font:=ThemeDB.fallback_font
	var size:=10
	while size>6 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>146:
		size-=1
	var width:=mini(164,ceili(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)+16)
	var box:=Rect2(-width/2,-11,width,17)
	c.draw_rect(box.grow(2),INK)
	c.draw_rect(box.grow(1),GOLD)
	c.draw_rect(box,Color("23244a"))
	c.draw_string(font,Vector2(-width/2,1),text,HORIZONTAL_ALIGNMENT_CENTER,width,size,Color.WHITE)
	c.draw_set_transform(Vector2.ZERO)
