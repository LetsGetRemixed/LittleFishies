extends RefCounted
## Four families and their bottle maps share the same river as the skiff.
const River = preload("res://world/river.gd")
const MOTHER := 3
const BOTTLE := 4
const REACH := 4.6
const PINS := ["Toadstool","Daisy","Red apple","Sunbeam","Citrus","Starfish","Scallop","Jelly","Pearl","Amethyst","Crescent","Saturn"]
const SITES := [
	[[15,3],[41,-6],[74,5],[9,-7],[31,4]],
	[[123,-3],[149,6],[182,-7],[117,7],[165,-6]],
	[[231,3],[257,-7],[290,6],[225,-7],[273,-6]],
	[[339,-3],[365,7],[398,-6],[333,7],[381,-8]]
]
var game
var d:Dictionary
var river:River

func _init(progress, stream:River):
	game=progress
	d=game.data
	river=stream

func record(z:int)->Dictionary:
	return d.outings.get(z,{"flock":0,"family_day":0,"bottle":false,"map_day":0,"maps":0,"tiles":[]})

func save_record(z:int, rec:Dictionary):
	d.outings[z]=rec
	game.save()

func rescued(z:int)->bool:
	return record(z).family_day==d.day

func solved(z:int)->bool:
	return record(z).map_day==d.day

func kids(z:int)->int:
	var mask:int=record(z).flock
	return count_kids(mask)

func count_kids(mask:int)->int:
	return (mask&1)+((mask>>1)&1)+((mask>>2)&1)

func available(z:int,i:int)->bool:
	var rec:=record(z)
	if i==BOTTLE: return not rec.bottle and rec.map_day!=d.day
	if rec.family_day==d.day: return false
	return i==MOTHER or (rec.flock & (1<<i))==0

func location(z:int,i:int)->Vector2:
	# Tide shifts the four pickups among safe pools. Mama stays at the harbor.
	var slot:=i
	if i!=MOTHER:
		slot=[0,1,2,BOTTLE][((3 if i==BOTTLE else i)+d.day-1)%4]
	var site:Array=SITES[z][slot]
	return River.point(site[0],site[1])

func nearest_kid(z:int)->int:
	var best:=INF
	var result:=MOTHER
	for i in 3:
		if available(z,i):
			var distance:=river.pos.distance_squared_to(location(z,i))
			if distance<best:
				best=distance
				result=i
	return result

func track(z:int,bottle:bool):
	if z<0 or z>d.boat: return
	var target:=BOTTLE if bottle else nearest_kid(z)
	if not available(z,target): return
	river.waypoint=-1
	river.objective=location(z,target)
	river.objective_name="Message bottle" if bottle else ("Mama duck" if target==MOTHER else "Duckling %d / 3"%(kids(z)+1))

func reward(z:int,bottle:bool)->int:
	return (14+z*9) if bottle else (24+z*12)

# Pickups happen only while actively rowing. Reaching a fishing hole or
# resuming a save never pays for an outing on its own.
func approach()->String:
	var z:int=d.zone
	if not river.rowing or z>d.boat: return ""
	for i in 5:
		var p:=location(z,i)
		if p.distance_squared_to(river.pos)>REACH*REACH or not available(z,i): continue
		var rec:=record(z)
		var notice:=""
		if i==BOTTLE:
			rec.bottle=true
			notice="Bottle found!   •   J to open the map"
		elif i==MOTHER:
			if rec.flock!=7: continue
			rec.family_day=d.day
			rec.flock=0
			d.coins+=reward(z,false)
			d.bait+=3
			notice="Family reunited!   +%d coins   +3 bait"%reward(z,false)
		else:
			rec.flock|=1<<i
			notice="Duckling rescued!   %d / 3"%count_kids(rec.flock)
			if rec.flock==7: notice="All three!   Lead them to Mama duck"
		river.record(d)
		save_record(z,rec)
		if river.objective==p:
			river.waypoint=-1
			if i<MOTHER: track(z,false)
		return notice
	return ""

func finish_map(z:int, puzzle)->int:
	var rec:=record(z)
	if z>d.boat or not rec.bottle or solved(z) or not puzzle.complete: return -1
	var pin:int=z*3+rec.maps%3
	rec.maps+=1
	rec.map_day=d.day
	rec.bottle=false
	rec.tiles=[]
	d.coins+=reward(z,true)
	save_record(z,rec)
	return pin

func owns(pin:int)->bool:
	return record(floori(pin/3.)).maps>pin%3

