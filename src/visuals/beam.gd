extends Window

var start:Vector2
var target:Vector2
var age:=0.0
var ink:=Node2D.new()

func setup(a:Vector2,b:Vector2) -> void:
	var box:=Rect2(a,Vector2.ZERO).expand(b).grow(24)
	visible=false
	borderless=true
	transparent=true
	transparent_bg=true
	unfocusable=true
	mouse_passthrough=true
	always_on_top=true
	position=Vector2i(box.position.floor())
	size=Vector2i(box.size.ceil())
	start=a-Vector2(position)
	target=b-Vector2(position)
	add_child(ink)
	ink.draw.connect(paint)

func _process(dt:float) -> void:
	age+=minf(dt,0.04)
	if age>=0.20:
		hide()
		queue_free()
	else:
		ink.queue_redraw()

func paint() -> void:
	trace(ink,start,target,age)

static func trace(c:Node2D,a:Vector2,b:Vector2,t:float) -> void:
	var fade:=clampf(1-t/0.2,0,1)
	if t<0.13:
		c.draw_line(a,b,Color(0,0.84,1,fade*0.55),9*fade)
		c.draw_line(a,b,Color(0.7,1,1,fade),3*fade)
	for i in 8:
		var dir:=Vector2.RIGHT.rotated(i*PI/4)
		var point:=b+dir*(5+t*96)
		c.draw_line(point,point+dir*fade*(11 if i%2==0 else 6),Color(1,0.78,0.19,fade),3)

