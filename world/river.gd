extends RefCounted

# Chart coordinates are world X,Z. Upstream is negative Z.
const LENGTH := 108.0
const START := -13.0
const END := 429.0
const HOLES := [
	["Old Rope Bridge", 21, 0], ["Honeywheel Mill", 52, -4], ["Petal Pool", 86, 6],
	["Beacon Bay", 133, -5], ["Maple Narrows", 161, 3], ["Cider Islands", 195, -7],
	["Coral Gate", 237, 1], ["Lantern Reach", 268, -4], ["Orchid Lagoon", 305, 6],
	["Amethyst Pass", 348, 4], ["Starlight Sound", 375, -5], ["Aurora Falls", 413, 0]
]
# Distance, lateral displacement and radius. Wider pools split around the larger islands.
const ISLANDS := [
	[9,-11,5.3], [61,-6,5.6], [83,-5,4.6], [90,13,3.2],
	[141,-7,4.6], [166,10,3.7], [194,4,5.9], [202,-14,3.4],
	[247,-10,4], [275,6,4], [302,-5,5.2], [310,13,3.2],
	[355,-6,4.6], [383,5,5.4], [409,-14,4.8], [417,13,4.2]
]
const BRIDGES := [27, 167, 274, 380]
const RADIUS := 7.5
var pos := Vector2.ZERO
var heading := PI/2
var speed := 0.0
var spin := 0.0
var phase := 0.0
var power := Vector2.ZERO
var spot := -1
var nearest := 0
var blocked := false
var orbit := 0.0
var rowing := false
var dirty := false
var autosave := 0.0

static func center(s:float) -> float:
	return 10.0*sin(s*.042) - 4.0*sin(s*.083)

static func width(s:float) -> float:
	return 16.8 + 4.0*cos((s-2)*TAU/54) + 2.6*sin(s*.1)

static func point(s:float, offset:=0.0) -> Vector2:
	return Vector2(center(s)+offset,-s)

static func location(i:int) -> Vector2:
	return point(HOLES[i][1], HOLES[i][2])

static func zone_at(p:Vector2) -> int:
	return clampi(floori(-p.y/LENGTH),0,3)

static func gap(p:Vector2) -> float:
	var s := -p.y
	var distance := minf(minf(s-START,END-s),width(s)-absf(p.x-center(s)))
	for a in ISLANDS:
		if absf(s-a[0]) < 16:
			distance = minf(distance, p.distance_to(point(a[0],a[1])) - a[2])
	return distance

func launch(d:Dictionary):
	if d.mooring.is_empty():
		pos = point(d.zone*LENGTH+2.0)
		heading = PI/2
	else:
		pos = d.mooring.position
		heading = d.mooring.heading
	find_spot()
	stop()

func stop():
	speed = 0
	spin = 0
	power = Vector2.ZERO
	orbit = 0

func record(d:Dictionary):
	d.zone = zone_at(pos)
	d.mooring = {"position":pos, "heading":heading}
	dirty = false
	autosave = 0

func find_spot():
	var best := INF
	for i in range(HOLES.size()):
		var dist := pos.distance_to(location(i))
		if dist < best:
			nearest = i
			best = dist
	spot = nearest if best < RADIUS else -1

# Choose an open line of sight behind the boat and a clear casting lane to its right.
func fishing_heading() -> float:
	var chosen := heading
	var best := -INF
	for i in range(24):
		var angle := heading + TAU*i/24
		var forward := Vector2.from_angle(-angle)
		var behind_camera := forward.rotated(1.60)
		var lane := forward.rotated(-.58)
		var space := minf(gap(pos+lane*6.8),gap(pos+behind_camera*10))
		space = minf(space, minf(gap(pos+behind_camera*5),gap(pos+lane*3.5)))
		var score := minf(space,3.) - absf(angle_difference(heading,angle))*.47
		if score > best:
			best = score
			chosen = angle
	return chosen

func advance(dt:float, throttle:float, steer:float, level:int):
	var goal := Vector2(throttle-steer,throttle+steer).clamp(Vector2(-1,-1),Vector2.ONE)
	power = power.lerp(goal,1.-exp(-7.*dt))
	var effort := maxf(absf(power.x),absf(power.y))
	phase = fposmod(phase + dt*(.48+.24*effort+.022*level),1.0)
	var drive := sin(PI*minf(phase/.43,1.0))
	var pace := 5.8 + .8*level
	var thrust := (power.x + power.y)*.5
	var target := thrust * pace * (.63 if thrust < 0 else 1.) * (.63 + 1.35*drive)
	speed = lerpf(speed,target,1.-exp(-dt*(1.65 if throttle == 0 else 2.2)))
	spin = lerpf(spin,steer*(1.7-.58*absf(speed)/pace),1.-exp(-6.5*dt))
	heading = wrapf(heading + spin*dt,-PI,PI)
	var trial := pos + Vector2.from_angle(-heading)*speed*dt
	var gate := LENGTH*(level+1)
	blocked = level < 3 and -trial.y >= gate-15
	trial.y = maxf(trial.y,-gate+2.4)
	# Slide along banks and round outcrops, keeping enough space for a turn in place.
	var margin := 3.3
	for i in range(3):
		var dist := gap(trial)
		if dist >= margin:
			break
		var normal := Vector2(gap(trial+Vector2(.02,0))-dist,gap(trial+Vector2(0,.02))-dist)
		trial += normal * ((margin-dist)*.02/maxf(normal.length_squared(),.00001))
	if trial.distance_to(pos) < absf(speed*dt)*.36:
		speed *= exp(-9.*dt)
	if trial.distance_squared_to(pos) > .0000001 or absf(spin) > .001:
		dirty = true
	pos = trial
	find_spot()
	autosave += dt

