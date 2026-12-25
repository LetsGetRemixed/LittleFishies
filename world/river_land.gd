extends "res://world/land.gd"

const River = preload("res://world/river.gd")
const Mill = preload("res://world/mill.gd")
const TURF := ["98c558","e6ae51","64af92","7874b1"]
const CANOPY := [["65a744","99c54e","4f9b57"],["ed753d","edac36","bd4942"],["ffabb7","dd76a1","e5a6ec"],["7c78bf","527cbc","98a6de"]]
const ROCK := ["a09882","ac886c","837597","514f83"]
const LAMPS := ["ff6850","ffd365","fff4ab","4bc6bc"]
var chunks := {}
var gates := []
var fall:MeshInstance3D

func at(s:float, offset:=0., y:=0.) -> Vector3:
	return Vector3(River.center(s)+offset,y,-s)

func build(level:int):
	var coast := preload("res://world/horizon.gd").new()
	add_child(coast)
	coast.rotation.y = PI
	coast.setup_coast()
	var mill := Mill.new()
	add_child(mill)
	mill.position = at(61,-6)
	mill.setup()
	for i in range(1,4):
		begin()
		for j in range(-7,8):
			var p := at(i*River.LENGTH, River.width(i*River.LENGTH)*j/7)
			band(p-Vector3.UP*.2,.34,.32,.54,"e85938")
			band(p+Vector3.UP*.34,.32,.2,.17,"fff2cc")
			band(p+Vector3.UP*.51,.2,.05,.29,"ffb439")
		bake()
		gates.append(get_child(-1))
	unlock(level)

func unlock(level:int):
	for i in range(3):
		gates[i].visible = i == level

func begin():
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

# Generate nearby banks once and cull entire sections in the main and reflected cameras.
func stream(s:float):
	var here := floori(s/27.)
	for i in range(maxi(-1,here-4),mini(here+5,17)):
		if not chunks.has(i):
			chunks[i] = section(i)
	for i in chunks:
		chunks[i].visible = absi(i-here) <= 4

func section(index:int) -> Node3D:
	rng.seed = 94523+index
	begin()
	var first := index*27
	zone = clampi(floori(first/108.),0,3)
	for side in [-1,1]:
		for j in range(9):
			var s := first+j*3.
			var edge := at(s,side*River.width(s))
			var next := at(s+3,side*River.width(s+3))
			var foot := Vector3(1.25*side,1.18,0)
			var back := Vector3(22*side,3.1,0)
			var low := Vector3(0,-.24,0)
			quad(edge+low,next+low,next+foot,edge+foot,ROCK[zone])
			quad(edge+foot,next+foot,next+back,edge+back,TURF[zone])
			var crown := edge+Vector3(side*2.6,.4,0)
			mound(crown,Vector3(3.1,rng.randf_range(1.3,2.1),3.4),TURF[zone])
			for k in range(2):
				var p := edge+Vector3(side*rng.randf_range(-.65,.7),.02,k*1.4)
				mound(p,Vector3(1,.79,1)*rng.randf_range(.4,1.22),ROCK[zone],6)
			if j%2 == 0:
				for k in range(5):
					var p := edge+Vector3(-side*rng.randf_range(.55,2.45),.026,rng.randf_range(-1,1))
					if zone < 2:
						lily(p,rng.randf_range(.17,.39),k==2)
						if k<2: tuft(p,rng.randf_range(.55,1.1),true)
					elif zone==2:
						coral(p)
					else:
						crystal(p,rng.randf_range(.5,1.5))
			if zone == 3 or (s>326 and s<358):
				crystal(crown,rng.randf_range(3.2,8.6))
			elif (s>69 and s<103) or (j%3!=0 and zone!=0) or j%4 == 0:
				tree(crown, rng.randf_range(3.8,6.7),2 if s>69 and s<103 else zone)
			else:
				pine(crown+Vector3.UP*.53,rng.randf_range(4.2,8.5))
			var high := crown+Vector3(side*rng.randf_range(5.,14.),1.4,1.5)
			pine(high,rng.randf_range(6.,12.),true)
			if j%3 == 0:
				var ridge := edge+Vector3(side*30,-1,0)
				mound(ridge,Vector3(19,rng.randf_range(8,18),15),["699996","7d9295","626b9a","4b487f"][zone],8,.18)
				if zone<3:
					clouds = true
					for k in range(4):
						mound(ridge+Vector3(0,21+k%2,k*3),Vector3(5,2.2,4.25),"ffeacc",7)
					clouds = false
	for a in River.ISLANDS:
		if a[0] < first or a[0] >= first+27 or a == River.COTTAGE_ISLAND or a[0] == 61: continue
		var p := at(a[0],a[1])
		if a[0]==141:
			isle(p,4.6,0)
			landmark(p+Vector3.UP*.85)
			for j in range(4):
				tree(p+Vector3(j*1.4-2.1,0,-1.7),3.,zone)
		elif zone==3:
			for j in range(14):
				crystal(p+Vector3(rng.randf_range(-3,3),0,rng.randf_range(-2,2)),rng.randf_range(1.4,6.6))
			isle(p,a[2],0)
		else:
			var prev := zone
			if a[0] in [83,90]: zone = 2
			isle(p,a[2],6)
			tree(p,6.5,zone)
			zone = prev
	for s in River.BRIDGES:
		if s>=first and s<first+27: bridge(s)
	if index==9: arch(246)
	if index==-1:
		# A line of harbor floats marks the safe limit, with a view out to sea.
		for j in range(-6,7):
			var p := at(River.START,j*River.width(River.START)/6.)
			if Vector2(p.x,p.z).distance_to(River.cottage_point()) < River.COTTAGE_ISLAND[2] + 1.0:
				continue
			band(p-Vector3.UP*.22,.26,.26,.5,"bf5143")
			band(p+Vector3.UP*.28,.26,.17,.2,"fff2cf")
			band(p+Vector3.UP*.48,.17,.05,.14,"e67138")
		isle(at(-23,-12),7,7)
		isle(at(-25,18),7,7)
	elif index==15:
		for j in range(-9,10):
			var p := at(River.END,j*3,0)+Vector3(0,0,-3)
			mound(p,Vector3(4.3,10,3.5),ROCK[zone])
			pine(p+Vector3.UP*8,rng.randf_range(4.6,10.))
		waterfall()
	bake()
	return get_child(-1)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color):
	if (c-a).cross(b-a).y < 0:
		tri(a,d,c,col)
		tri(a,c,b,col)
	else:
		tri(a,b,c,col)
		tri(a,c,d,col)

func tree(p:Vector3,h:float,palette:int):
	var c := Color(CANOPY[palette][rng.randi()%3])
	band(p,.32,.2,h*.78,"785040",7)
	for i in range(6):
		var reach := Vector3.RIGHT.rotated(Vector3.UP,2.4*i)*h*.235
		var top := p+Vector3.UP*h*(.72+.057*i)+reach
		band(p+Vector3.UP*h*.37,.14,.09,h*(.35+.057*i),"785040",6,reach)
		mound(top,Vector3(.29,.25,.28)*h,c.lightened(i*.038))
		if palette==2:
			band(top,.42,.06,-rng.randf_range(1.4,3.1),c.lightened(.18),6)
	mound(p+Vector3.UP*h*1.15,Vector3.ONE*h*.31,c.lightened(.2))

func crystal(p:Vector3,h:float):
	var tilt := Vector3(rng.randf_range(-.31,.31)*h,0,0)
	var color := Color(["6d91de","67cfd5","a586ec","b874c6"][rng.randi()%4])
	band(p,h*.18,h*.18,h,color,5,tilt)
	band(p+Vector3.UP*h+tilt,h*.18,0,h*.31,color.lightened(.44),5,tilt*.31)

func coral(p:Vector3):
	var col := Color(["ff8874","ffbe6e","dd6493"][rng.randi()%3])
	var lean := Vector3(rng.randf_range(-.4,.4),0,0)
	band(p,.17,.09,1.4,col,6,lean)
	for j in [-1,1]:
		band(p+Vector3.UP*.42+lean*.3,.12,.07,.61,col,6,Vector3(.42*j,0,0))

func beam(a:Vector3,b:Vector3,r:float,col:Color):
	var axis := (b-a).normalized()
	var v := axis.cross(Vector3.UP if absf(axis.y)<.96 else Vector3.RIGHT).normalized()*r
	for i in range(6):
		var u := v.rotated(axis,TAU/6)
		quad(a+v,b+v,b+u,a+u,col)
		v = u

func bridge(s:int):
	var p := at(s)
	var span := River.width(s)+2.
	var wood := Color("a15a33" if zone!=2 else "ae3e39")
	for side in [-1,1]:
		var top := p+Vector3(side*span,0,0)
		mound(top,Vector3(4.5,7.5,5.8),ROCK[zone])
		mound(top+Vector3.UP*6.9,Vector3(3.7,1.12,4.4),TURF[zone])
		for z in [-1,1]:
			var root := top+Vector3(-side*1.8,0,z*1.1)
			band(root,.38,.29,10,wood)
			band(root+Vector3.UP*10,.47,0,.71,"563737")
			for k in range(3):
				band(root+Vector3.UP*(8.85+.18*k),.34,.34,.11,"f9cf79")
	for i in range(44):
		var u := (i-22)/22.
		var v := (i-21)/22.
		var a := p+Vector3(span*u,6.6+1.3*u*u,0)
		var b := p+Vector3(span*v,6.6+1.3*v*v,0)
		beam(a+Vector3.BACK*1.28,a-Vector3.BACK*1.28,span/50,wood.lightened(.07*(i%3)))
		for side in [-1,1]:
			var post := Vector3(0,1.35,side*1.09)
			beam(a+post,b+post,.091,"744637")
			beam(a+post*Vector3(1,0,1),b+post*Vector3(1,0,1),.19,"693d35")
			if i%2==0:
				band(a+Vector3.BACK*side*1.09,.085,.085,1.4,wood)
			if zone==0 or zone==1:
				var tip := Vector3(0,-.31,side*1.26)
				tri(a+tip,b+tip,a.lerp(b,.5)+tip+Vector3.DOWN*.77,LAMPS[i%4])
			elif i%3==0:
				var pos := a+Vector3(0,-1.4,side*1.08)
				band(pos,.034,.034,1.35,"6b3834")
				mound(pos,Vector3(.34,.5,.34),LAMPS[i%3])
				for dy in [-.45,.36]:
					band(pos+Vector3.UP*dy,.19,.19,.1,"673f45")

func arch(s:float):
	for i in range(25):
		var angle := PI*i/24
		var p := at(s,13*cos(angle),10*sin(angle))
		mound(p,Vector3(2.3,1.96,2.4),ROCK[2],8)
		mound(p+Vector3.UP*1.45,Vector3(2.23,.92,2.64),"65b092",8)
		for j in range(3):
			mound(p+Vector3(rng.randf_range(-1,1),1.96,1+j*.41),Vector3.ONE*.47,CANOPY[2][j])
		if i%4==2: tree(p,4.,2)

func waterfall():
	var p := at(River.END,0,4.5)
	var plane := QuadMesh.new()
	plane.size = Vector2(13,10)
	fall = MeshInstance3D.new()
	fall.mesh = plane
	fall.position = p+Vector3.BACK*1.2
	add_child(fall)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/falls.gdshader")
	fall.material_override = mat
	for i in range(60):
		var q := p+Vector3(rng.randf_range(-7,7),-4.5,rng.randf_range(1.25,2.6))
		mound(q,Vector3.ONE*rng.randf_range(.37,1.16),"ceffff")

