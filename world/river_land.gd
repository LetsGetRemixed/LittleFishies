extends "res://world/land.gd"

const River = preload("res://world/river.gd")
const Mill = preload("res://world/mill.gd")
const TURF := ["98c558","e6ae51","64af92","7874b1"]
const CANOPY := [["65a744","99c54e","4f9b57"],["ed753d","edac36","bd4942"],["ffabb7","dd76a1","e5a6ec"],["7c78bf","527cbc","98a6de"]]
const ROCK := ["a09882","ac886c","837597","514f83"]
const LAMPS := ["ff6850","ffd365","fff4ab","4bc6bc"]
var chunks := {}
var gates := []
var wheel_center: Vector3
var falls_center: Vector3


func at(s:float, offset:=0., y:=0.) -> Vector3:
	return Vector3(River.center(s)+offset,y,-s)

# One sample per quarter metre. The shader reads the same banks as the
# navigator, plus two rows for islands whose shallows can overlap.
func channel_texture() -> ImageTexture:
	var chart := Image.create(1856, 3, false, Image.FORMAT_RGBAF)
	for i in chart.get_width():
		var s := (i + .5) / 4. - 28.
		chart.set_pixel(i, 0, Color(River.bank(s,-1), River.bank(s,1), River.center(s), River.width(s)))
	for j in River.ISLANDS.size():
		var a: Array = River.ISLANDS[j]
		var p := River.point(a[0],a[1])
		var x := int((a[0]+28)*4)
		for i in range(x-48,x+48):
			chart.set_pixel(i,1+j%2,Color(p.x,p.y,a[2],1.))
	return ImageTexture.create_from_image(chart)

func build(level:int):
	var coast := preload("res://world/horizon.gd").new()
	add_child(coast)
	coast.rotation.y = PI
	coast.setup_coast()
	var mill := Mill.new()
	add_child(mill)
	mill.position = at(61,-6)
	mill.setup()
	wheel_center = mill.to_global(Mill.AXLE)
	falls_center = to_global(at(River.END) + Vector3.BACK * 2.)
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
		shoreline(first,side)
	if zone<3:
		clouds=true
		var sky:=at(first,rng.randf_range(-26.,26.),rng.randf_range(18.,25.))
		for k in 7:
			mound(sky+Vector3(k*2.4,sin(k*1.2),0),Vector3(4,1.85,3),"ffeacc",7)
		clouds=false
	rng.seed=1735+index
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
	if River.BENDS[zone] >= first and River.BENDS[zone] < first+27:
		guardian_cove()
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
			var h:=rng.randf_range(9.8,15.)
			mound(p,Vector3(4.3,h,3.5),ROCK[zone])
			pine(p+Vector3.UP*(h-2.),rng.randf_range(4.6,10.))
			if absi(j)>1:
				var step:=p+Vector3(0,0,rng.randf_range(2.2,3.2))
				var shelf_height:=rng.randf_range(1.8,4.4)
				mound(step,Vector3(3.1,shelf_height+.68,2.),"514c82")
				mound(step+Vector3.UP*shelf_height,Vector3(2.7,1.14,1.96),"6876b1")
				for k in 4:
					crystal(step+Vector3(k-.8,shelf_height-.16,.6),rng.randf_range(1.5,5.9))
		waterfall()
	bake()
	return get_child(-1)

const SAND := ["e8c183","efa565","e6b0a2","9a8dc3"]
const HEDGE := ["4d963d","b85b32","298777","4e649d"]
const BLOOM := [["ffdd58","fffbe3","ff8970"],["fff399","ff8661","ffe7c1"],["fff3c3","ff6f9f","fcbdff"],["86ffef","f7bcff","a6cfff"]]

# Cross sections share endpoints between streamed meshes. High points narrow
# the beach, leaving low, wide shelves between the rocky headlands.
func profile(s:float, side:int) -> PackedVector3Array:
	var x:=River.bank(s,side)
	var headland:=smoothstep(-.62,1.25,sin(s*.23+side*1.9)+.55*cos(s*.47-side))
	var hill:=.5+.5*sin(s*.115+side*1.2)
	var beach:=.42+1.28*(1.-headland)+.17*cos(s*.91)
	var y:=.44+headland*1.43+.18*sin(s*.62)
	# Widen the terraces on steep, nearly transverse stretches of the coves.
	var slope:=absf(River.bank(s+.5,side)-River.bank(s-.5,side))
	var scale_x:=side*minf(2.55,sqrt(1.+slope*slope*.45))
	var bank:=Vector3(x,0,-s)
	var row:=PackedVector3Array([
		bank+Vector3(-.16*scale_x,-.21,0),
		bank+Vector3(beach*scale_x,.21+headland*.27,0),
		bank+Vector3((beach+.41)*scale_x,y,0),
		bank+Vector3((beach+1.6)*scale_x,y+.36+hill*.25,0),
		bank+Vector3(side*10,1.5+hill*3.25,0),
		bank+Vector3(side*20,3.4+4.*hill,0),
		Vector3(side*75,4.5+hill*3.,-s)
	])

	# Carry the abutments around the bends with the rest of the bank.
	var bridge_s:float=River.BRIDGES[clampi(floori(s/River.LENGTH),0,3)]
	var span:=1.-smoothstep(1.6,7.,absf(s-bridge_s))
	row[2].y=lerpf(row[2].y,6.78,span)
	row[3].y=lerpf(row[3].y,7.64,span)
	row[4].y=lerpf(row[4].y,7.26,span)
	return row

func shoreline(first:int, side:int):
	var row:=profile(first,side)
	var grove:=rng.randf_range(.5,3.5)
	var patch:=rng.randf_range(0.,3.)
	for j in 27:
		var s:=float(first+j)
		var next:=profile(s+1.,side)
		var grass:=Color(TURF[zone]).darkened(.08+.09*sin(s*.36+side))
		var stone:=Color(ROCK[zone])
		var beach:=Color(SAND[zone]).lerp(stone,smoothstep(.4,1.8,row[2].y))
		var layers: Array[Color]=[beach,beach.darkened(.22),grass,grass.darkened(.1),grass.darkened(.19),grass.darkened(.33)]
		for k in layers.size():
			quad(row[k],next[k],next[k+1],row[k+1],layers[k])
		var slope:=absf(row[0].x-next[0].x)
		var length:=sqrt(1.+slope*slope)
		var count:=ceili(length)
		for i in count:
			var t:=(i+rng.randf_range(.1,.9))/count
			var p:=row[0].lerp(next[0],t)
			p.y=0.
			var ledge:=row[2].lerp(next[2],t)
			var lawn:=row[3].lerp(next[3],t)
			var rocky:=ledge.y>1.05
			var rate:=length/count
			patch-=rate
			grove-=rate
			if rocky or rng.randf()<.29:
				var r:=rng.randf_range(.57,1.43) if rocky else rng.randf_range(.16,.53)
				var base:=p.lerp(ledge,.35)
				base.y=minf(base.y,.58)
				mound(base,Vector3(1,.69,1.19)*r,stone.lightened(rng.randf_range(0,.15)),6,.18)
				if rocky and r>1.:
					mound(base+Vector3.UP*.52*r,Vector3(.85,.32,.87)*r,grass,6)
			if patch<=0.:
				patch=rng.randf_range(2.8,6.5)
				waterside(s+t,side)
				var bush:=ledge.lerp(lawn,.48)
				if rocky or rng.randf()<.56:
					shrub(bush,rng.randf_range(.7,1.35))
				else:
					for k in 4:
						tuft(bush+Vector3(0,-.12,.24*k),rng.randf_range(.58,1.03),false)
			if grove<=0. and ledge.y<5.:
				grove=rng.randf_range(3.2,6.6)
				var root:=lawn.lerp(row[4].lerp(next[4],t),rng.randf_range(0,.42))-Vector3.UP*.56
				var h:=rng.randf_range(4.7,8.8)
				if zone==3:
					for k in 4:
						crystal(root+Vector3(rng.randf_range(-.96,.96),0,rng.randf_range(-1.,1.)),h*(1.-.21*k))
				elif zone==0 and not rocky and s<69:
					willow(root,h,side)
				elif zone==0 and (s<69 or s>103) and rng.randf()<.74:
					pine(root,h*1.25)
				else:
					tree(root,h,2 if zone==0 and s>69 else zone)
				if rng.randf()<.7:
					shrub(lawn,1.48)
		if j%3==0:
			var high:=row[4].lerp(row[5],rng.randf_range(.04,.74))-Vector3.UP*.8
			pine(high,rng.randf_range(5.5,13.),true)
			if j%9==0:
				var ridge:=row[5]+Vector3(side*10,-5,0)
				# Keep the far hills behind the cut into each guardian pool.
				if side==River.SIDES[zone] and absf(s-River.BENDS[zone])<32:
					ridge.x=side*62.
				mound(ridge,Vector3(16,rng.randf_range(9,23),16),["558b89","748887","626b9a","4b487f"][zone],9,.18)
		row=next
	# A scattered lower canopy fills in between the foreground and distant firs.
	var state:=rng.state
	for j in 12:
		var shelf:=profile(first+rng.randi_range(0,26),side)
		var foot:=shelf[3].lerp(shelf[4],rng.randf_range(.24,.99))
		var tint:=Color(HEDGE[zone]).lightened(rng.randf_range(.02,.15))
		mound(foot,Vector3(1.55,rng.randf_range(1.,2.38),1.85),tint,6)
	rng.state=state

func waterside(s:float,side:int):
	var spread:=rng.randf_range(.68,1.5)
	for k in 9:
		var along:=s+rng.randf_range(-1.,1.)*spread
		var off:=rng.randf_range(.23,1.25) if k<5 else rng.randf_range(1.32,2.32)
		var p:=Vector3(River.bank(along,side)-side*off,.026,-along)
		if zone==3:
			crystal(p-Vector3.UP*.08,rng.randf_range(.26,1.62))
		elif zone==2 and k<4:
			coral(p)
		elif k<5:
			tuft(p,rng.randf_range(.55,1.23),k%2==0)
		else:
			lily(p,rng.randf_range(.23,.54),k==6)

func shrub(p:Vector3,r:float):
	var tint:=Color(HEDGE[zone]).lightened(rng.randf_range(0,.13))
	for j in 3:
		var q:=p+Vector3(rng.randf_range(-.3,.3),.07,(j-1)*.55)*r
		var h:=rng.randf_range(.43,.91)*r
		mound(q,Vector3(.65*r,h,.69*r),tint.lightened(j*.044),6)
		for k in 4:
			var a:=(k+rng.randf())*PI*.5
			var b:=q+Vector3(cos(a)*.39*r,h*.77,sin(a)*.39*r)
			mound(b,Vector3(1.1,.84,1.)*rng.randf_range(.091,.163),BLOOM[zone][j],4)

func willow(p:Vector3,h:float,side:int):
	var trunk:=Vector3(-side*h*.16,h*.46,0)
	band(p,h*.066,h*.037,trunk.y,"775137",7,Vector3(trunk.x,0,0))
	for i in 7:
		var out:=Vector3.RIGHT.rotated(Vector3.UP,2.4*i)
		var reach:=out*h*.32
		var top:=p+trunk+reach+Vector3.UP*h*rng.randf_range(.14,.36)
		beam(p+trunk*.72,top,h*.027,"785039")
		var green:=Color("76b83f").lightened(rng.randf_range(0,.19))
		mound(top,Vector3(.273,.196,.256)*h,green)
		for j in 6:
			var dir:=out.rotated(Vector3.UP,(j-2.5)*.44)
			var start:=top+dir*.19*h
			var drop:=h*rng.randf_range(.21,.54)
			band(start-Vector3.UP*drop,h*.007,h*.064,drop,green.darkened(rng.randf_range(.04,.21)),5,dir*.051*h)
	mound(p+trunk+Vector3.UP*h*.39,Vector3(.35,.23,.35)*h,"a1cd56")

func guardian_cove():
	var s:float = River.BENDS[zone]
	var side:int = River.SIDES[zone]
	if zone==1:
		for i in [-12,-8,-4,1,5,9,12]:
			var p:=Vector3(River.bank(s+i,side)-.18,0,-s-i)
			band(p,.12,.1,2.45,"81462e")
			band(p+Vector3.UP*2.13,.43,.36,.68,"ffb240")
			band(p+Vector3.UP*2.81,.6,.07,.45,"ad3931")
	# A pair of colored shrine posts marks the entrance from the main river.
	for end in [-1,1]:
		var base := Vector3(River.bank(s+end*13,side),0,-s-end*13)
		band(base,.45,.32,4.2,"704334")
		for h in [2.9,3.7,4.2]:
			band(base+Vector3.UP*h,.51,.51,.17,"ffca5b")
		mound(base+Vector3.UP*4.85,Vector3(.62,.84,.62),LAMPS[zone])
		band(base+Vector3.UP*5.46,.8,.08,.72,"643b48")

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
	var west:=River.bank(s,-1)
	var east:=River.bank(s,1)
	var p:=Vector3((west+east)*.5,0,-s)
	var span:=(east-west)*.5+4.1
	var wood := Color("a15a33" if zone!=2 else "ae3e39")
	for side in [-1,1]:
		var top := p+Vector3(side*span,0,0)
		for k in range(-5,6,2):
			var shore:=profile(s+k,side)
			for level in 2:
				var base:=shore[1].lerp(shore[2],.16+.46*level)
				var stone:=Color(ROCK[zone]).darkened(.15-.11*level)
				mound(base,Vector3(1.42,1.91,1.83),stone,8)
				mound(base+Vector3.UP*1.31,Vector3(1.28,.7,1.41),TURF[zone])
				if k%3==0: shrub(base+Vector3.UP*1.82,1.23)
				for j in 5:
					var tip:=base+Vector3(-side*1.03,.21,j*.32-.57)
					band(tip,.039,.21,rng.randf_range(.89,1.53),HEDGE[zone],5)
		for z in [-1,1]:
			var root := top+Vector3(-side*.65,0,z*1.1)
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
	var p:=at(River.END)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://world/falls.gdshader")
	# Several overlapping curtains drop over the lip at different depths.
	for j in range(-2,3):
		var x:=j*2.52
		var top:=10.2-absf(j)*.95
		var plane:=QuadMesh.new()
		plane.size=Vector2(3.24,top+.55)
		var fall:=MeshInstance3D.new()
		fall.mesh=plane
		fall.position=p+Vector3(x,top*.5-.24,1.61-.23*absf(j))
		fall.rotation=Vector3(-.095,x*.035,0)
		fall.material_override=mat
		add_child(fall)
		for k in 10:
			var q:=p+Vector3(x+rng.randf_range(-1.65,1.65),.01,rng.randf_range(1.94,2.8)-absf(j)*.31)
			mound(q,Vector3(1.16,.71,1)*rng.randf_range(.36,.87),"ceffff")
	var spray:=CPUParticles3D.new()
	spray.position=p+Vector3(0,.24,2.42)
	spray.amount=128
	spray.lifetime=1.12
	spray.preprocess=1.
	spray.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents=Vector3(6.,.1,.56)
	spray.direction=Vector3.UP
	spray.spread=29.
	spray.initial_velocity_min=2.7
	spray.initial_velocity_max=5.65
	spray.scale_amount_min=.45
	spray.scale_amount_max=1.34
	var drop:=SphereMesh.new()
	drop.radius=.067
	drop.height=.16
	drop.radial_segments=5
	drop.rings=3
	var foam:=StandardMaterial3D.new()
	foam.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	foam.albedo_color=Color("dcffff")
	drop.material=foam
	spray.mesh=drop
	add_child(spray)
