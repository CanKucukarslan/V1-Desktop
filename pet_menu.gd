extends PopupMenu

const PAUSE := [
	"..........",
	"..##..##..",
	"..##..##..",
	"..##..##..",
	"..##..##..",
	"..##..##..",
	"..##..##..",
	"..##..##..",
	"..##..##..",
	"..........",
]
const PLAY := [
	"..........",
	"..##......",
	"..####....",
	"..######..",
	"..#######.",
	"..#######.",
	"..######..",
	"..####....",
	"..##......",
	"..........",
]
const POWER := [
	"....##....",
	"....##....",
	".##.##.##.",
	"##..##..##",
	"##..##..##",
	"##......##",
	"##......##",
	".##....##.",
	"..######..",
	"...####...",
]

var pause_icon: Texture2D
var play_icon: Texture2D

func _ready() -> void:
	transparent = true
	transparent_bg = true
	theme = Theme.new()
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("12162b")
	panel.border_color = Color("525f95")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(9)
	panel.set_content_margin_all(6)
	var hover := StyleBoxFlat.new()
	hover.bg_color = Color("303967")
	hover.set_corner_radius_all(5)
	theme.set_stylebox("panel","PopupMenu",panel)
	theme.set_stylebox("hover","PopupMenu",hover)
	theme.set_color("font_color","PopupMenu",Color("e6eaff"))
	theme.set_color("font_hover_color","PopupMenu",Color.WHITE)
	theme.set_font_size("font_size","PopupMenu",16)
	theme.set_constant("item_start_padding","PopupMenu",14)
	theme.set_constant("item_end_padding","PopupMenu",28)
	theme.set_constant("v_separation","PopupMenu",18)
	theme.set_constant("h_separation","PopupMenu",12)
	pause_icon = pixel_icon(PAUSE,Color("ffd34a"))
	play_icon = pixel_icon(PLAY,Color("ffd34a"))
	add_icon_item(pause_icon,"Duraklat",0)
	add_check_item("Oyun modu",4)
	add_check_item("Yılbaşı",2)
	add_check_item("Windows ile başlat",3)
	add_item("Güncellemeleri denetle",5)
	add_icon_item(pixel_icon(POWER,Color("ff868b")),"Çıkış",1)
	sync(false)
	set_item_checked(get_item_index(2),true)

func pixel_icon(pattern: Array, tint: Color) -> ImageTexture:
	var image := Image.create(20,20,false,Image.FORMAT_RGBA8)
	for y in pattern.size():
		for x in pattern[y].length():
			if pattern[y][x]=="#":
				image.fill_rect(Rect2i(x*2,y*2,2,2),tint)
	return ImageTexture.create_from_image(image)

func sync(is_paused: bool) -> void:

	set_item_text(0,"Devam et" if is_paused else "Duraklat")
	set_item_icon(0,play_icon if is_paused else pause_icon)

func show_at(point: Vector2i) -> void:
	var screen := DisplayServer.get_screen_from_rect(Rect2i(point,Vector2i.ONE))
	var area := DisplayServer.screen_get_usable_rect(screen).grow(-5)
	reset_size()
	var extent:=Vector2i(maxi(size.x,176),size.y)
	var pos := point + Vector2i(3,3)
	if pos.y+extent.y>area.end.y:
		pos.y=point.y-extent.y-3
	if pos.x+extent.x>area.end.x:
		pos.x=point.x-extent.x-3
	popup(Rect2i(pos.clamp(area.position,area.end-extent),extent))
	size=extent
