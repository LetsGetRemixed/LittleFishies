extends "res://world/land.gd"
## A small cast of five reusable river actors. Each model is one baked mesh.
const Outings = preload("res://world/outings.gd")
var outings:Outings
var actors:Array[Node3D]=[]
var marks:Array[Node3D]=[]
var trail:Array[Vector2]=[]
var elapsed:=0.
var current_zone:=-1

func populate(model:Outings):
	outings=model
	visible=false
	rng.seed=533
	for i in 5:
		begin_mesh()
		if i==4: bottle()
		else: duck(i)
		bake()
		actors.append(get_child(-1))
		begin_mesh()
		var tint:=Color("ffe468" if i!=4 else "89fff1")
		band(Vector3(0,-.21,0),0.,.135,.21,tint,6)
		band(Vector3.ZERO,.135,0.,.21,tint.lightened(.26),6)
		bake()
		marks.append(get_child(-1))

func begin_mesh():
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func duck(i:int):
	var adult:=i==3
	var plumage:=Color("fff3ce" if adult else "ffcf3a")
	var wing:=Color("d79257" if adult else "ffa834")
	mound(Vector3(0,.19,0),Vector3(.56,.34,.425),plumage,12,.025)
	mound(Vector3(-.44,.31,0),Vector3(.23,.15,.23),plumage,9)
	mound(Vector3(.26,.62,0),Vector3(.38,.39,.37),plumage,12,.02)
	mound(Vector3(.615,.545,0),Vector3(.235,.085,.21),"f47b29",10)
	for sign_z in [-1,1]:
		mound(Vector3(-.08,.24,.32*sign_z),Vector3(.355,.197,.125),wing,10)
		mound(Vector3(.48,.691,.267*sign_z),Vector3.ONE*.069,"432a35",9)
		mound(Vector3(.515,.717,.306*sign_z),Vector3.ONE*.022,"ffffff",7)
		mound(Vector3(.388,.58,.326*sign_z),Vector3(.09,.042,.034),"ff9674",8)
	mound(Vector3(.19,.99,0),Vector3(.14,.117,.079),wing,8)
	if adult:
		band(Vector3(.25,.966,0),.4,.39,.044,"d99444",16)
		band(Vector3(.25,1.,0),.263,.216,.18,"ffda84",14)
		band(Vector3(.25,1.014,0),.27,.247,.063,"ff6971",14)
		mound(Vector3(.23,1.08,.25),Vector3.ONE*.095,"fff2ce",8)
	else:
		mound(Vector3(.225,.404,0),Vector3(.366,.075,.34),["ed6358","328d9c","a96ad6"][i],12)

func bottle():
	band(Vector3(0,-.19,0),.285,.36,.29,"15768c",12)
	band(Vector3(0,.1,0),.36,.344,.53,"36cebd",12)
	band(Vector3(0,.63,0),.344,.154,.181,"94f3d7",12)
	band(Vector3(0,.8,0),.145,.15,.24,"43b8ab",12)
	band(Vector3(0,.976,0),.192,.192,.115,"a0ffe6",12)
	band(Vector3(0,1.09,0),.124,.155,.153,"ad5d32",10)
	band(Vector3(0,.238,0),.37,.357,.31,"fff1bc",12)
	band(Vector3(0,.841,0),.175,.171,.084,"e4433e",12)
	for s in [-1,1]:
		mound(Vector3(0,.397,s*.366),Vector3(.133,.134,.04),"e65140",10)
		mound(Vector3(0,.397,s*.403),Vector3(.084,.084,.02),"ffb737",10)
		mound(Vector3(s*.175,.59,s*.286),Vector3(.064,.121,.042),"defff0",8)

func update(delta:float):
	var r:=outings.river
	visible=r.rowing
	if not visible:
		current_zone=-1
		return
	elapsed+=delta
	var z:int=outings.d.zone
	var reset:=z!=current_zone or trail.is_empty() or trail[0].distance_to(r.pos)>4.
	if reset:
		trail.clear()
		current_zone=z
	if trail.is_empty() or trail[0].distance_to(r.pos)>.32:
		trail.push_front(r.pos)
		if trail.size()>32: trail.pop_back()
	var family:=outings.rescued(z)
	var rank:=0
	for i in 5:
		var actor:=actors[i]
		var p:=outings.location(z,i)
		var wild:=outings.available(z,i)
		var follow:=i<3 and not wild and not family
		if family and i<3:
			p=outings.location(z,3)+Vector2.from_angle(i*1.2)*1.86
		if follow:
			var wait:=4 if rank!=2 else 7
			var stern:=Vector2.from_angle(-r.heading)
			p=trail[mini(wait,trail.size()-1)]
			if r.pos.distance_to(p)<2.: p=r.pos-stern*(2.08 if rank!=2 else 3.09)
			p+=stern.orthogonal()*[1.92,-1.92,0.][rank]
			if r.gap(p)<.65: p=r.pos.lerp(p,.69)
			rank+=1
		var old:=Vector2(actor.position.x,actor.position.z)
		var phase:=elapsed*2.65+i*1.96
		if i!=4 and not follow: p+=Vector2(cos(phase*.29),sin(phase*.34))*.36
		var aim:=r.pos-p
		if follow or family:
			aim=p-old
			if not reset and aim.length()<8.: p=old.lerp(p,1.-exp(-delta*7.))
			if follow and aim.length()<.15: aim=r.pos-p
		actor.visible=(i!=4 or wild) and p.distance_squared_to(r.pos)<72.*72.
		actor.position=Vector3(p.x,.046+.045*sin(phase),p.y)
		if i==4:
			actor.rotation=Vector3(.21+.09*sin(phase),elapsed*.37,.38+.1*cos(phase))
		else:
			if aim.length()>.08: actor.rotation.y=lerp_angle(actor.rotation.y,-aim.angle(),1.-exp(-delta*7.) if not reset else 1.)
			actor.rotation.z=.054*cos(phase)
			actor.scale=Vector3.ONE*(1.24 if i==3 else .87)
		var mark:=marks[i]
		mark.visible=actor.visible and wild and (i!=3 or outings.kids(z)==3)
		mark.position=actor.position+Vector3.UP*((2.13 if i==3 else 1.69)+.117*sin(phase))
		mark.rotation.y=elapsed*2.
		mark.scale=Vector3.ONE*clampf(r.pos.distance_to(p)*.065,1.,2.6)

