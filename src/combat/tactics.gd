extends RefCounted

# One authority observes both pets. Peers share decisions, never random rolls.
const FLIGHT=0.66
const RETURN_TIME=0.26
const PELLET_RETURN=0.14

static func travel(reply:String) -> float:
	return FLIGHT+(RETURN_TIME if reply=="parry" else 0.0)

const MELEE=["launch","punch","kick","clash"]
const GUNS=["revolver","shotgun","minigun","rocket"]
const REACTIONS=["hit","dodge","cover","parry","riposte"]
const BLOCKABLE=["surf","rocket","shotgun","punch","kick"]
var guard_ready:=[0.0,0.0]
const WALL_CONTACT=0.34
const PUSH_OFF=0.43
const TOUCHDOWN=1.34
const IGNITE=0.26
const MOUNT=0.65
const RELEASE=1.53
const PUNCH_DELAY=0.22
const BOOST_FLIGHT=0.245
const PROFILE={
	"boost":[0.32,0.7,1,0.79],
	"surf":[RELEASE,0.7,1,0.28],
	"wallshot":[0.68,0.47,2,0.35],
	"launch":[0.35,0.2,1,1.28],
	"punch":[0.31,0.2,1,0.30],
	"kick":[0.36,0.2,1,0.38],
	"clash":[0.23,0.2,1,0.36],
	"revolver":[0.23,0.32,3,0.22],
	"shotgun":[0.32,0.41,1,0.32],
	"minigun":[0.31,0.085,12,0.17],
	"rocket":[0.36,0.7,1,0.28]
}
# Indexed by fighter. History is local to one duel and only the host rolls.
var last_defense:=["",""]
var last_weapon:=["",""]
var readiness:=[{},{}]
var boost_ready:=0.0
var surf_ready:=1.9
var wall_ready:=0.0
var launch_ready:=0.0
var previous:=""
var reaction:=""
var attacker:=-1
var next:=0.34
var combat_end:=15.42
var speed:=[Vector2.ZERO,Vector2.ZERO]
var last:=[Vector2.ZERO,Vector2.ZERO]
var sample:=-1.0
var chain:=0
var rng:=RandomNumberGenerator.new()

func _init():
	rng.randomize()

# Each fighter's last four attacks and the responses they drew. Decisions
# stay with the host, so prediction never needs a second roll on the peer.
var history:=[[],[]]

static func family(kind:String) -> String:
	match kind:
		"punch","kick","launch": return "rush"
		"surf","rocket": return "rocket"
	return kind

func remember(side:int,kind:String,reply:String) -> void:
	var recent:Array=history[side]
	recent.append([family(kind),reply])
	if recent.size()>4:
		recent.pop_front()

func occurrences(side:int,kind:String,reply:String="") -> int:
	var total:=0
	for entry in history[side]:
		if (kind=="" or entry[0]==family(kind)) and (reply=="" or entry[1]==reply):
			total+=1
	return total

func anticipation(side:int,kind:String) -> float:
	# A second use is a hint. A third establishes a pattern.
	return minf(0.28,occurrences(side,kind)*0.10)

func choose(gap:Vector2,velocity:Vector2,air:bool,t:float,can_rush:bool,side:int=0) -> String:
	var distance:=gap.length()
	if air and distance<175:
		return "clash"
	var forecast:=gap+velocity.limit_length(630)*0.27
	if can_rush and absf(forecast.y)<85 and forecast.length()<405 and absf(gap.y)<38 and distance<(350 if side==0 else 184) and t>=readiness[side].get("rush",0.0) and occurrences(side,"rush","parry")<2:
		return "punch" if distance<155 or previous=="kick" else "kick"
	var scores:={"revolver":2.2,"shotgun":4.8-distance/120,"rocket":minf(3.9,distance/215),"minigun":1.0}
	if velocity.length()>210:
		scores.minigun+=3.5
		scores.rocket-=1.2
	if absf(gap.y)>165:
		scores.revolver+=1.25
	if distance<215:
		scores.shotgun+=2.1
		scores.minigun-=3
	# Track a retreating opponent instead of firing a close-range shot
	# at their former position. A fast approach favours an interception.
	if forecast.length()>distance+90 and distance>235:
		scores.minigun+=2.0
		scores.shotgun-=2.8
	elif forecast.length()<distance-85 and forecast.length()<210:
		scores.shotgun+=2.4
	if side==0:
		if distance<420 or forecast.length()<295:
			scores.shotgun+=1.65
	else:
		scores.revolver+=0.76
		if velocity.length()>210:
			scores.minigun+=0.85
		if forecast.length()<235 and distance>255:
			scores.shotgun+=1.35
	if forecast.length()<235 and distance>255:
		scores.shotgun+=1.6
	match last_defense[1-side]:
		"dodge":
			scores.minigun+=2.3 if distance>245 else 0.0
			scores.shotgun+=1.1 if distance<=245 else 0.0
		"cover":
			if distance>335:
				scores.rocket+=2.8
		"parry":
			scores.rocket-=4.5
	# Sustained evasion calls for tracking fire. Repeated parries favour
	# shots that cannot be sent back by the defender.
	if occurrences(side,"","dodge")>=2 and distance>245:
		scores.minigun+=2.6
	if occurrences(side,"","parry")>=2:
		scores.revolver+=2.4
		scores.rocket-=3.0
		scores.shotgun-=1.8
	var best:=-INF
	var pick:="revolver"
	for gun in GUNS:
		var score:float=scores[gun]+rng.randf_range(-0.55,0.55)
		if t<readiness[side].get(gun,0.0):
			score-=4.5
		if last_weapon[side]==gun:
			score-=1.65
		if previous==gun:
			score-=2.8
		if score>best:
			pick=gun
			best=score
	return pick

func decide(t:float,points:Array,perched:Array,airborne:Array,opening:int,can_launch:bool=false,field:Rect2i=Rect2i()) -> String:
	if sample<0 or t-sample>=0.09:
		for i in 2:
			if sample>=0:
				var observed:Vector2=(points[i]-last[i])/(t-sample)
				speed[i]=Vector2.ZERO if observed.length()>2200 else speed[i].lerp(observed,0.65)
			last[i]=points[i]
		sample=t
	var remaining:=combat_end-t
	if t<next or remaining<0.77:
		return ""
	var side:=opening if attacker<0 else 1-attacker
	# A successful evasion or return earns the next attack. A landed
	# close strike instead sets up one follow-up before initiative switches.
	var counter:=reaction in ["cover","dodge","parry","riposte"]
	var follow:bool=not counter and previous in ["kick","punch"] and chain==0 and points[0].distance_to(points[1])<410
	if follow:
		side=attacker
	elif not counter and attacker>=0 and chain==0 and not airborne[attacker] and (airborne[side] or rng.randf()<(0.42 if attacker==0 else 0.12)):
		side=attacker
	if not counter and not follow and airborne[side] and not airborne[1-side] and absf(speed[side].y)>550:
		side=1-side
	# The host chooses one grounded fighter. Never preempt an earned counter.
	var bank:=false
	if t>=wall_ready and remaining>1.72 and not follow and field.size.x>=580:
		for candidate in [side,1-side]:
			if airborne[candidate] or perched[candidate] or (counter and candidate!=side):
				continue
			var foot:Vector2=points[candidate]
			var wall:=minf(foot.x-field.position.x,field.end.x-foot.x)
			if wall<=405 and foot.y-field.position.y>=280 and absf(foot.x-points[1-candidate].x)>335:
				side=candidate
				bank=true
				break
	var victim:=1-side
	var gap:Vector2=points[victim]-points[side]
	var kind:=choose(gap,speed[victim],airborne[0] and airborne[1],t,not airborne[0] and not airborne[1] and perched[0]==perched[1],side)
	var projected:Vector2=gap+(speed[victim]-speed[side]).limit_length(630)*0.27
	var in_range:=projected.length()<410 and absf(projected.y)<95
	if follow and in_range and absf(gap.y)<90:
		kind="shotgun"
	elif counter and in_range and gap.length()<(360 if side==0 else 240) and absf(gap.y)<75 and t>=readiness[side].get("shotgun",0.0):
		kind="shotgun"
	elif reaction=="cover" and gap.length()>360:
		# Fire down from the ledge before abandoning high ground.
		kind="rocket" if t>=readiness[side].get("rocket",0.0) and remaining>2.52 else "revolver"
	elif reaction in ["parry","riposte"] and gap.length()>(410 if side==0 else 240):
		kind="minigun" if speed[victim].length()>160 else "revolver"
	# Take a grounded opening only when both fighters have room to land.
	if can_launch and in_range and occurrences(side,"rush","parry")<2 and not follow and t>=launch_ready and remaining>1.92 and absf(gap.y)<24 and gap.length()<(335 if side==0 or counter else 190) and not airborne.has(true):
		kind="launch"
	if bank:
		kind="wallshot"
	# A long, clear floor gives the rider space to board and dismount.
	if t>=surf_ready and occurrences(side,"rocket","parry")<2 and remaining>3.17 and not airborne[side] and not perched[side] and not follow and absf(gap.x)>(515 if side==0 else 735) and field.size.y>=360:
		kind="surf"
	if t>=boost_ready and not counter and not follow and not airborne[side] and not perched[side] and kind not in ["surf","wallshot","launch"] and absf(gap.x)>(360 if side==0 else 520) and absf(gap.y)<265 and remaining>1.32:
		kind="boost"
	# Pick a short final exchange before rolling the defender's response.
	var start:=t+0.12
	var profile:Array=PROFILE[kind]
	var duration:float=profile[0]+profile[1]*(profile[2]-1)+profile[3]
	var reserve:=travel("parry") if kind in ["rocket","surf"] else 0.0
	if start+duration+reserve>combat_end-0.001:
		kind="shotgun"
		duration=PROFILE.shotgun[0]+PROFILE.shotgun[3]
	var reply:="hit"
	var ready:bool=t>=guard_ready[victim]
	var roll:=rng.randf()
	var prediction:=anticipation(side,kind)
	var quick:bool=last_defense[victim] not in ["dodge","riposte"]
	if kind=="wallshot" and quick:
		if ready and roll<0.56+prediction:
			reply="riposte"
		elif roll<minf(0.95,0.83+prediction):
			reply="dodge"
	elif kind in ["rocket","surf"]:
		var chance:=0.76 if victim==0 else 0.86
		if ready and roll<minf(0.94,chance+prediction):
			reply="parry"
		elif quick and roll<0.94:
			reply="dodge"
	elif kind in ["kick","punch"] and ready and roll<(0.30 if victim==0 else 0.46)+prediction:
		reply="parry"
	elif kind in ["revolver","minigun","shotgun"]:
		if perched[victim] and gap.y< -75:
			reply="cover"
		elif kind=="shotgun" and ready and roll<0.34+prediction and gap.length()>153:
			reply="parry"
		elif quick and roll<(0.45 if victim==0 else 0.64)+prediction:
			reply="dodge"
	if kind in ["rocket","surf"]:
		duration+=travel(reply)
	# Quick answers after a dodge, longer pause after a heavy impact.
	var rest:=rng.randf_range(0.025,0.075)
	if reply!="hit" or kind in ["kick","punch"]:
		rest=0.012
	elif kind in ["rocket","clash","shotgun"]:
		rest=0.11
	next=start+duration+rest
	if reply in ["parry","riposte"]:
		guard_ready[victim]=next+1.52
	remember(side,kind,reply)
	reaction=reply
	chain=chain+1 if side==attacker else 0
	attacker=side
	previous=kind
	last_defense[victim]=reply
	last_weapon[side]=kind
	readiness[side][kind]=next+1.35
	if kind=="boost":
		boost_ready=next+4.3
		readiness[side].shotgun=next+0.8
	if kind=="surf":
		surf_ready=next+5.7
		readiness[side].rocket=next+1.35
	if kind=="wallshot":
		wall_ready=next+5.1
	if kind=="launch":
		launch_ready=next+5.2
	if kind in MELEE:
		readiness[side].rush=next+1.15
	return "act %d %d %s %s"%[roundi(start*1000),side,kind,reply]



