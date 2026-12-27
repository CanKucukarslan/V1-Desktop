extends RefCounted

# All sprites face left. Keep the network attack ID "minigun" for Nailgun.
const ART={
	"revolver":preload("res://art/duel_revolver.png"),
	"shotgun":preload("res://art/duel_shotgun.png"),
	"minigun":preload("res://art/duel_nailgun.png"),
	"rocket":preload("res://art/duel_rocket.png"),
	"rail":preload("res://art/duel_railcannon.png")
}
const WRIST={
	"revolver":Vector2(28,14),"shotgun":Vector2(36,16),
	"minigun":Vector2(46,9),"rocket":Vector2(43,10),"rail":Vector2(46,11)
}
const MUZZLE={
	"revolver":Vector2(0,7),"shotgun":Vector2(3,8),
	"minigun":Vector2(1,5),"rocket":Vector2(1,9),"rail":Vector2(2,9)
}

static func bore(kind:String) -> Vector2:
	if not ART.has(kind):
		return Vector2(19,-4)
	return (MUZZLE[kind]-WRIST[kind])*Vector2(-1,1)
