extends RefCounted
const Route = preload("res://world/river_route.gd")

# Chart coordinates are world X,Z. Upstream is negative Z.
const LENGTH := 108.0
const COVES := ["Mossbell Hollow", "Ember Inlet", "Echo Lagoon", "Astral Basin"]
const BENDS := [42., 144., 249., 360.]
const SIDES := [-1, 1, 1, 1]
const ARENA_RADIUS := 7.0

static func pool(z:int) -> Vector2:
	return Vector2(31. * SIDES[z], -BENDS[z])

static func bank(s:float, side:int) -> float:
	var z := clampi(floori(s / LENGTH), 0, 3)
	var normal := center(s) + side * width(s)
	# Alternate shallow scallops and longer sweeps independently on each shore.
	# Fade them at the gate floats so the full width remains marked.
	var ripple := .5 + .5 * sin(.32*s + side*1.8 + sin(.13*s))
	var inlet := 1. + sin(.153*s + side*1.5 + .8*cos(.051*s))
	var margin := smoothstep(0., 8., minf(fposmod(s,LENGTH), LENGTH-fposmod(s,LENGTH)))
	var edge := normal + side*margin*smoothstep(0.,12.,s)*(.86*ripple + 1.78*inlet*inlet*.5)
	if side != SIDES[z]: return edge
	var distance := absf(s-BENDS[z])
	var t := 1. - smoothstep(6., 17., distance)
	return lerpf(edge, side * (45. - .021*distance*distance), t)

func at_pool(z:int) -> bool:
	return pos.distance_to(pool(z)) <= ARENA_RADIUS
const START := -13.0
const END := 429.0
const HOLES := [
	["Old Rope Bridge", 21, 0], ["Honeywheel Mill", 52, -4], ["Petal Pool", 86, 6],
	["Beacon Bay", 133, -5], ["Maple Narrows", 161, 3], ["Cider Islands", 195, -7],
	["Coral Gate", 237, 1], ["Lantern Reach", 268, -4], ["Orchid Lagoon", 305, 6],
	["Amethyst Pass", 348, 4], ["Starlight Sound", 375, -5], ["Aurora Falls", 413, 0]
]
# The title looks downstream. The cottage is to the left of the sea channel
# in that view, on the positive-X side of the harbor floats.
const COTTAGE_ISLAND := [START, 11.0, 5.3]
const COTTAGE_YAW := PI + .34
const SEAT_YAW := -.17
const COVE_HEADING := PI + SEAT_YAW
const PIER_BASE := Vector3(-.85, 0, 4.0)
const PIER_END := PIER_BASE + Vector3.BACK * 2.11
const BERTH_OFFSET := 1.58
const BERTH := PIER_END + Vector3.BACK * BERTH_OFFSET
const DOCK_RANGE := 5.6
# Distance, lateral displacement and radius. Wider pools split around the larger islands.
const ISLANDS := [
	COTTAGE_ISLAND, [61,-6,5.6], [83,-5,4.6], [90,13,3.2],
	[141,-7,4.6], [166,10,3.7], [194,4,5.9], [202,-14,3.4],
	[247,-10,4], [275,6,4], [302,-5,5.2], [310,13,3.2],
	[355,-6,4.6], [383,5,5.4], [409,-14,4.8], [417,13,4.2]
]
const BRIDGES := [27, 167, 274, 380]
const RADIUS := 7.5
const SLIP_RADIUS := 1.65
const CLEARANCE := 3.3
var slip := Vector2.INF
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
var route := Route.new()
var course := PackedVector2Array()
var waypoint := -1:
	set(value):
		waypoint = value
		course.clear()

func bearing_point() -> Vector2:
	var destination := pool(waypoint-12) if waypoint >= 12 else location(waypoint)
	# Sample a few metres ahead, refreshing the path as the boat moves.
	var cove := waypoint >= 12
	if course.is_empty() or pos.distance_to(course[0]) > (1. if cove else 2.):
		course = route.plot(self,destination)
	for point_on_route in course:
		if pos.distance_to(point_on_route) > (4. if cove else 7.):
			return point_on_route
	return destination

static func center(s:float) -> float:
	return 10.0*sin(s*.042) - 4.0*sin(s*.083)

static func width(s:float) -> float:
	var span := 16.8 + 4.0*cos((s-2)*TAU/54) + 2.6*sin(s*.1)
	# Leave a pocket of water between the cottage and the bank at the mouth.
	return span + 8.5 * smoothstep(0., 12., -s) * smoothstep(-27., -16., s)

static func point(s:float, offset:=0.0) -> Vector2:
	return Vector2(center(s)+offset,-s)

static func cottage_point() -> Vector2:
	return point(COTTAGE_ISLAND[0], COTTAGE_ISLAND[1])

static func pier_point(beyond := 0.0) -> Vector2:
	return cottage_point() + Vector2(PIER_END.x, PIER_END.z + beyond).rotated(-COTTAGE_YAW)

func can_dock() -> bool:
	# The hull stops short of the planks. Accept an approach from either side.
	if pos.distance_to(pier_point()) <= DOCK_RANGE:
		return true
	# An upgraded boathouse has a second approach. Leave the sea channel open.
	return slip != Vector2.INF and pos.x > 1.5 and pos.distance_to(slip) <= 6.5

func tie_up(d: Dictionary):
	waypoint = -1
	rowing = false
	stop()
	# Store a clear launch position, facing away from the ladder and out to water.
	pos = pier_point(3.55)
	heading = PI/2 + .12
	find_spot()
	record(d)
	d.mooring.docked = true

static func location(i:int) -> Vector2:
	return point(HOLES[i][1], HOLES[i][2])

static func launch_point(zone:int) -> Vector2:
	return point(zone*LENGTH+2.0)

static func zone_at(p:Vector2) -> int:
	return clampi(floori(-p.y/LENGTH),0,3)

func gap(p:Vector2) -> float:
	var s := -p.y
	var distance := minf(minf(s-START,END-s),minf(p.x-bank(s,-1),bank(s,1)-p.x))
	for a in ISLANDS:
		if absf(s-a[0]) < 16:
			distance = minf(distance, p.distance_to(point(a[0],a[1])) - a[2])
	return minf(distance, p.distance_to(slip)-SLIP_RADIUS)

func launch(d:Dictionary):
	course.clear()
	if d.mooring.is_empty():
		pos = launch_point(d.zone)
		heading = PI/2
	else:
		pos = d.mooring.position
		heading = d.mooring.heading
	slip = Vector2.INF
	if d.get("dock", 0) >= 2:
		slip = cottage_point() + Vector2(4.48, 3.94).rotated(-COTTAGE_YAW)
	# An older save or a newly built boathouse can put a mooring on land.
	# Move just far enough toward the launch to clear both footprints.
	if (
		pos.distance_to(cottage_point()) < COTTAGE_ISLAND[2] + CLEARANCE
		or pos.distance_to(slip) < SLIP_RADIUS + CLEARANCE
	):
		var launch_pos := launch_point(0)
		while gap(pos) < CLEARANCE and pos != launch_pos:
			pos = pos.move_toward(launch_pos, .25)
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
	# Anchoring back at the launch restores the same seaward view as the title.
	if pos.distance_to(launch_point(0)) < 3.0:
		return COVE_HEADING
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
	var margin := CLEARANCE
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

