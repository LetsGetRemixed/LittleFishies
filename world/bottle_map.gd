extends RefCounted
## Each tile has two ports (north, east, south, west). The chart is generated
## from a connected route, so even a shuffled board always has a solution.
const STEPS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
var side:int
var tiles:Array=[]
var route:Array[int]=[]
var solution:Array[int]=[]
var wet:Array[int]=[]
var complete:=false
var rng:=RandomNumberGenerator.new()

func _init(zone:int, number:int, saved:Array=[]):
	side=[3,4,4,5][zone]
	rng.seed=38107+zone*139+number*719
	var total:=side*side
	solution.resize(total)
	for i in total: solution[i]=3 if rng.randf()>.34 else 5
	# Random depth-first walk, with backtracking at dead ends.
	route.append(0)
	var seen:={0:true}
	while route.back()!=total-1:
		var at:int=route.back()
		var choices:Array[int]=[]
		for dir in 4:
			var j:=neighbor(at,dir)
			if j>=0 and not seen.has(j): choices.append(j)
		if choices.is_empty():
			route.pop_back()
		else:
			var next:=choices[rng.randi_range(0,choices.size()-1)]
			seen[next]=true
			route.append(next)
	for j in route.size():
		var idx:=route[j]
		var ports:=8 if j==0 else 0
		if j==route.size()-1: ports|=2
		for dir in 4:
			var other:=neighbor(idx,dir)
			if (j>0 and other==route[j-1]) or (j+1<route.size() and other==route[j+1]):
				ports|=1<<dir
		solution[idx]=ports
	if saved.size()==total:
		tiles=saved.duplicate()
	else:
		for ports in solution:
			for k in rng.randi_range(0,3): ports=rotate(ports)
			tiles.append(ports)
		# The first and last tiles both need a turn.
		for idx in [0,total-1]:
			while tiles[idx] & (8 if idx==0 else 2): tiles[idx]=rotate(tiles[idx])
	flow()

func neighbor(i:int, dir:int)->int:
	var p:Vector2i=Vector2i(i%side, floori(i/float(side)))+STEPS[dir]
	return p.x+p.y*side if Rect2i(0,0,side,side).has_point(p) else -1

func rotate(mask:int)->int:
	return ((mask<<1)&15)|(mask>>3)

func turn(i:int):
	if i<0 or i>=tiles.size() or complete: return
	tiles[i]=rotate(tiles[i])
	flow()

func hint():
	for i in route:
		if solution[i]!=tiles[i]:
			tiles[i]=solution[i]
			flow()
			return i
	return -1

func flow():
	wet.clear()
	complete=false
	if not (tiles[0]&8): return
	wet.append(0)
	var cursor:=0
	while cursor<wet.size():
		var at:=wet[cursor]
		cursor+=1
		for dir in 4:
			if not (tiles[at] & (1<<dir)): continue
			var j:=neighbor(at,dir)
			if j>=0 and not j in wet and (tiles[j] & (1<<((dir+2)%4))):
				wet.append(j)
	complete=wet.has(tiles.size()-1) and bool(tiles.back()&2)

