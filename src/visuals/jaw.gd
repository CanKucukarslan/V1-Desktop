extends RefCounted

# A small vent under the lens, in the same local pixel grid as the head.
const POINTS=preload("res://src/visuals/hat_points.gd").DATA
const TILT=[0,-2,-5,-8,-10,-4,3,10,17,25,32,39,39,39,39,39,43,39,35,31,25,18,11,5,3,2,0]
const ROWS=[".kkkkk.","khhhbsk","kbbsssk","kssssk.","kkkkk.."]
const PALETTE={"k":Color("0b092c"),"h":Color("8186ff"),"b":Color("413cc4"),"s":Color("302b44")}

static func draw(c:Node2D,lens:Vector2,angle:float) -> void:
	var center:=(lens+Vector2(1,5).rotated(angle)).round()
	for y in range(-4,5):
		for x in range(-4,5):
			var uv:=Vector2(x,y).rotated(-angle).round()+Vector2(3,2)
			if uv.x<0 or uv.y<0 or uv.x>=7 or uv.y>=5:
				continue
			var key:String=ROWS[int(uv.y)][int(uv.x)]
			if PALETTE.has(key):
				c.draw_rect(Rect2(center+Vector2(x,y),Vector2.ONE),PALETTE[key])

static func head(c:Node2D,tilt:int,center:Vector2=Vector2.ZERO) -> void:
	var angle:=deg_to_rad(tilt*5)
	draw(c,center+Vector2(-6,2).rotated(angle),angle)

static func pose(c:Node2D,i:int) -> void:
	var angle:=deg_to_rad(TILT[mini(i,26)]-roundi(maxi(i-26,0)*52/9.0))
	var pt:Array=POINTS.poses[i]
	draw(c,Vector2(57+pt[0],26+pt[1]),angle)

static func frame(c:Node2D,clip:String,i:int,top:int) -> void:
	if not POINTS.has(clip):
		return
	var coords:Array=POINTS[clip]
	var pt:Array=coords[i%coords.size()]
	draw(c,Vector2(57+pt[0],top+pt[1]+1),0)
