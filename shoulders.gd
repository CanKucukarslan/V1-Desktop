extends RefCounted

# Only the two shoulder caps. Neutral highlights stay neutral under the V2 shader.
const BASE=Color("2f3438")
const GLEAM=Color("505c65")
const PALETTE={0x262068:Color("202428"),0x413cc4:BASE,0x514fe1:Color("3e484f"),0x8186ff:GLEAM,0xa5baff:GLEAM}
const JUMP_X=[26,24,22,21,25,27,27,26,25,25,25,25,25,26,26,21,22,24]
const JUMP_Y=[0,3,7,8,0,0,0,0,0,0,0,0,0,0,0,7,5,2]
const CUT=[Vector2i(1,1),Vector2i(-1,2),Vector2i(-1,3),Vector2i(-1,2),Vector2i(0,2)]
static var cache:={}

# Atlas anchors match the arm pivots, including the larger coin cells.
static func anchor(clip:String,i:int) -> Vector3i:
	match clip:
		"walk":return Vector3i(28,21+[0,2,2,1,0,-1][i%6],5)
		"climb":return Vector3i(28,21+[0,0,0,0,0,0,1,2,2,2,3,4,4,3,2,2,1,0][i],5)
		"run":return Vector3i(23,21+[2,4,3,1,0,0][i%6],4)
		"jump","fall","land":
			var n:int=13 if clip=="fall" else ([14,15,16,17,0][i] if clip=="land" else i)
			return Vector3i(JUMP_X[n],21+JUMP_Y[n],4)
		"sit","sleep","wake","doze","drag","fish":return Vector3i(30,21,5)
		"sit_down":return Vector3i([28,27,26,26,26,27,29,30,30][i],21,5)
		"stand_up":return Vector3i([30,29,27,26,25,26,26,28,29,28][i],21,5)
		"tuck":return Vector3i([26,26,25,25,25,24,24,23,23][i],21+[0,0,1,1,2,2,2,3,3][i],4)
		"slide":
			var t:float=[0,.18,.48,.82,1,1,1,1,1,1,1,.96,.80,.5,.23,0][i]
			return Vector3i(roundi(23+12*t),roundi(21+22*t)-int(i in [5,8,11]),4)
		"poses":
			var bob:int=[0,0,0,1,1,0,-1,-1,-1,0,0,0,0,0,0,0,-1,-1,0,0,0,0,0,0,0,0,0][mini(i,26)]
			return Vector3i(44,53+bob+roundi(maxi(i-26,0)*2.0/9),5)
	return Vector3i(28,21+[0,0,-1,-1,-1,0,0,0][i%8],5)

static func prepare(tex:Texture2D) -> Array:
	var key:=tex.resource_path.get_file().get_basename().trim_suffix("_body")
	var aimed:=key.begins_with("aim_")
	key=key.trim_prefix("aim_")
	var img:=tex.get_image()
	var size:=96 if key=="poses" else 64
	var cols:=img.get_width()/size
	var result:=[]
	for i in cols*(img.get_height()/size):
		var base:=Vector2i(i%cols,i/cols)*size
		var joint:=anchor(key,i%cols if aimed else i)
		if key in ["punch","kick","air_kick"]:
			joint=anchor("jump" if key=="air_kick" else "idle",0)
		elif aimed and key=="slide" and i%cols==15:
			joint=anchor("idle",0)
		var pixels:=[]
		for side in [-1,1]:
			if side==-1 and key=="fish":
				continue
			for y in 5:
				for x in range(CUT[y].x,CUT[y].y+1):
					var pos:=Vector2i(joint.x+side*(joint.z+x),joint.y+y)
					var col:=img.get_pixelv(base+pos)
					var rgb:=col.to_rgba32()>>8
					if PALETTE.has(rgb):
						pixels.append([Vector2(pos),PALETTE[rgb]])
		result.append(pixels)
	return result

static func paint(c:Node2D,tex:Texture2D,i:int,top:int) -> void:
	if not cache.has(tex):
		cache[tex]=prepare(tex)
	for pixel in cache[tex][i]:
		c.draw_rect(Rect2(Vector2(56,top)+pixel[0],Vector2.ONE),pixel[1])
