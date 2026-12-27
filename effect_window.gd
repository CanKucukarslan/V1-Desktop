extends Window

# On Windows the passthrough polygon also sets the native window region.
# Never clear it to an empty array, which would expose the whole desktop.
var rest_region:=PackedVector2Array([Vector2.ZERO,Vector2(2,0),Vector2(2,2),Vector2(0,2)])
const GRID=64.0

func _ready() -> void:
	mouse_passthrough_polygon=rest_region
	RenderingServer.frame_pre_draw.connect(update_region)

func update_region() -> void:
	if not visible or is_queued_for_deletion():
		return
	var cloud:=PackedVector2Array()
	for shot in get_children():
		if shot.visible and not shot.is_queued_for_deletion():
			shot.include_path(self,cloud)
	var region:=rest_region if cloud.is_empty() else Geometry2D.convex_hull(cloud)
	if region!=mouse_passthrough_polygon:
		mouse_passthrough_polygon=region

# Snap to reduce native region changes. Include half a cell for rounding.
func include_point(cloud:PackedVector2Array,world:Vector2,pad:float) -> void:
	var center:=(canvas_transform*world).snapped(Vector2.ONE*GRID)
	var r:=pad+GRID*0.5
	cloud.append(center+Vector2(-r,-r))
	cloud.append(center+Vector2(r,-r))
	cloud.append(center+Vector2(r,r))
	cloud.append(center+Vector2(-r,r))
