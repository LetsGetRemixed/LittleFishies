extends Node3D

signal blade_dipped(side: int, point: Vector3, effort: float)
var submerged := [false, false]

const River = preload("res://world/river.gd")
const RiverLand = preload("res://world/river_land.gd")
const SEAT := Vector3(-1.42,0,0)
const FISHING_FOV := 39.0
var rig := Node3D.new()
var river := River.new()
var terrain: RiverLand
const Wildlife = preload("res://world/wildlife.gd")
var wildlife: Wildlife
var afloat := false
const Guardian = preload("res://world/guardian.gd")
var guardians:Array[Guardian]=[]
const Duel = preload("res://world/duel.gd")
var duel: Duel

func stage_guardian(battle):
	wildlife.rest()
	for obj in glitter+swimmers+spray:
		obj.hide()
	duel=Duel.new(self,battle)

func release_guardian():
	if duel:
		duel.close()
		duel=null

var player_data:Dictionary
var blend := 0.
var framing := 0.
var view_yaw := 0.
var clearance := 1.
var ripples := [Vector3(0,0,1),Vector3(0,0,1)]
var spray := []
var cast_count := 0
var previewing := false
const Land = preload("res://world/land.gd")
const Skiff = preload("res://world/skiff.gd")
const Cottage = preload("res://world/cottage.gd")
const Stock = preload("res://stock.gd")
const SKY_TOP := ["55bcf4", "79bbe4", "7075ca", "141d60"]
const SKY_EDGE := ["ffeec2", "ffdaaf", "ffc5cc", "7e70cf"]
const DEEP := ["087f93", "117597", "355ca2", "253974"]
const SHORE := ["6de5d4", "80e6cf", "76e1f3", "9698fe"]
const LEAVES := ["cddd63", "ff9642", "ffb7cf", "b3aeff"]
const ZONE_FADE_SECONDS := 2.6
# One weight per zone, so a change of course can start from the visible sky.
var zone_mix := Vector4.ZERO
var fade_from := Vector4.ZERO
var fade_to := Vector4.ZERO
var fade_progress := 1.0
var camera := Camera3D.new()
var mirror := Camera3D.new()
var env := Environment.new()
var sun := DirectionalLight3D.new()
var water := ShaderMaterial.new()
var sky_mat := ShaderMaterial.new()
var skiff: Skiff
var cottage: Cottage
var land: Land
var bob := Node3D.new()
var float_top: MeshInstance3D
var line := MeshInstance3D.new()
var line_mat := StandardMaterial3D.new()
var clock := 0.0
var pull := 0.0
var splash := 0.0
var cast := 0.0
var target := Vector3(2.7, 0.07, 0.25)
var bite := false
var home := false
var home_view := 0
var home_tween: Tween
var area := -1
var glitter := []
var swimmers := []


func _ready():
	var sky := Sky.new()
	sky_mat.shader = preload("res://world/sky.gdshader")
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff3ec")
	env.ambient_light_energy = 0.45
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_density = 0.0085
	env.fog_light_color = Color("cce3f2")
	env.fog_sky_affect = 0
	env.fog_aerial_perspective = 0.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	sun.rotation_degrees = Vector3(-47, -37, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42
	sun.shadow_bias = 0.06
	add_child(sun)
	add_child(rig)
	rig.add_child(camera)
	camera.current = true
	camera.cull_mask = 3
	var view := SubViewport.new()
	view.size = Vector2i(768, 432)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	view.add_child(mirror)
	mirror.cull_mask = 1
	mirror.current = true
	var plane := MeshInstance3D.new()
	plane.mesh = PlaneMesh.new()
	plane.mesh.size = Vector2(420, 800)
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.layers = 2
	plane.position.z = -200
	water.shader = preload("res://world/lake.gdshader")
	water.set_shader_parameter("reflection", view.get_texture())
	plane.material_override = water
	add_child(plane)
	line.mesh = ImmediateMesh.new()
	line.layers = 2
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.albedo_color = Color("fff6d6")
	line_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(line)
	rig.add_child(bob)
	for i in range(16):
		var drop := blob(self,Vector3.ZERO,Vector3(.028,.065,.028),"d7fffa",true)
		drop.hide()
		spray.append(drop)
	blob(bob, Vector3.ZERO, Vector3(.114, .122, .114), "fff1cd")
	float_top = blob(bob, Vector3.UP * .075, Vector3(.108, .094, .108), "f54d2e")
	blob(bob, Vector3.UP * .16, Vector3(.021, .14, .021), "533730")
	blob(bob, Vector3.UP * .29, Vector3.ONE * .048, "ffb229")
	var rng := RandomNumberGenerator.new()
	rng.seed = 444
	for i in range(52):
		var g := Node3D.new()
		rig.add_child(g)
		g.position = Vector3(rng.randf_range(-8, 8), .055, rng.randf_range(-8, 2.45))
		blob(g, Vector3.ZERO, Vector3(.016, .12, .016), "ffffd9", true)
		blob(g, Vector3.ZERO, Vector3(.097, .015, .014), "ffffd9", true)
		glitter.append(g)
	for i in range(11):
		var fish := Node3D.new()
		rig.add_child(fish)
		blob(fish, Vector3.ZERO, Vector3(.21, .002, .067), "09566395", true)
		for sign_dir in [-1, 1]:
			var m := blob(
				fish, Vector3(-.21, 0, .039 * sign_dir), Vector3(.083, .001, .024), "09566395", true
			)
			m.rotation.y = sign_dir * .59
		fish.scale = Vector3.ONE * rng.randf_range(.64, 1.26)
		swimmers.append(fish)


func blob(parent: Node3D, p: Vector3, s: Vector3, color: Color, flat := false) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.height = 2
	sphere.radius = 1
	sphere.radial_segments = 10 if not flat else 6
	sphere.rings = 6 if not flat else 2
	obj.mesh = sphere
	obj.position = p
	obj.scale = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if flat:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		obj.layers = 2
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if color.a < 1:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	obj.material_override = mat
	parent.add_child(obj)
	return obj


func dress(data: Dictionary, preview := false):
	previewing = preview
	if skiff:
		skiff.queue_free()
	skiff = Skiff.new()
	rig.add_child(skiff)
	skiff.setup(data.boat, data.rod, data.outfit, data.pal)
	float_top.material_override.albedo_color = Color(
		Stock.LURE_COLORS[Stock.index_of(Stock.LURES, data.lure)]
	)
	skiff.visible = not home
	skiff.position = SEAT
	skiff.rotation.y = River.SEAT_YAW
	if not home:
		camera.fov = 25 if preview else FISHING_FOV
		camera.position = Vector3(-1.12 if preview else 0.0,3.63,10)
		camera.rotation.y = 0
		camera.rotation.x = deg_to_rad(-13.1 if preview else -8.36)
		sync_camera()


func sync_camera():
	mirror.position = camera.global_position * Vector3(1,-1,1)
	mirror.rotation = Vector3(-camera.rotation.x,rig.rotation.y+camera.rotation.y,0)
	mirror.fov = camera.fov


func title_view(data: Dictionary):
	# Stage the player's boat at Willow Cove without moving their saved mooring.
	var scene := data.duplicate()
	scene.merge({"zone": 0, "mooring": {}, "casts": 0}, true)
	refresh(scene, false, true)
	glide_from_title(0.0, 0)


func glide_from_title(t: float, casts: int):
	camera.position.x = lerpf(.70, 0.0, t)
	camera.fov = lerpf(37.5, FISHING_FOV, t)
	if casts > 6 or t == 1.0:
		set_time(lerpf(6.0, casts, t) if casts > 6 else casts)
	sync_camera()


func refresh(data: Dictionary, at_home: bool, instant_sky := false):
	player_data=data
	if home_tween:
		home_tween.kill()
	if not at_home:
		home_view = 0
	home = at_home
	set_zone(0 if home else data.zone, data.casts, instant_sky)
	afloat = not home and not data.mooring.is_empty()
	water.set_shader_parameter("on_river", afloat)
	if land:
		land.queue_free()
		land = null
	if cottage:
		cottage.queue_free()
		cottage = null
	if terrain:
		terrain.visible = afloat
		wildlife.rest()
	rig.transform = Transform3D.IDENTITY
	camera.rotation = Vector3.ZERO
	blend = 0.
	river.rowing = false
	river.launch(data)
	if afloat:
		if not terrain:
			terrain = RiverLand.new()
			add_child(terrain)
			terrain.build(data.boat)
			wildlife = Wildlife.new()
			terrain.add_child(wildlife)
			wildlife.populate(self)
			water.set_shader_parameter("channel",terrain.channel_texture())
			water.set_shader_parameter("falls",Vector2(terrain.falls_center.x,terrain.falls_center.z))
			for z in 4:
				var boss:=Guardian.new()
				terrain.add_child(boss)
				boss.setup(self,z)
				guardians.append(boss)
		terrain.unlock(data.boat)
		terrain.stream(-river.pos.y)
		framing = river.fishing_heading()
		view_yaw = framing
	else:
		land = Land.new()
		add_child(land)
		land.setup(area, home)
		if area == 0:
			var coast := preload("res://world/horizon.gd").new()
			land.add_child(coast)
			coast.setup_coast(false, not home)
	dress(data)
	if area == 0 or afloat:
		cottage = Cottage.new()
		add_child(cottage)
		cottage.setup(
			data.house,
			data.palette,
			data.garden,
			data.get("home", []).filter(func(key): return not data.get("hidden_decor", []).has(key)),
			data.get("nursery", 0),
			data.get("dock", 0)
		)
		if home:
			cottage.position = Vector3(3.55, 0, -4.3)
			cottage.rotation.y = -.38
		else:
			var site := River.cottage_point()
			cottage.position = Vector3(site.x, 0, site.y)
			cottage.rotation.y = River.COTTAGE_YAW
			if not afloat:
				# The title and dock use boat-local coordinates looking out to sea.
				var cove := fishing_frame(River.launch_point(0), River.COVE_HEADING)
				cottage.transform = cove.inverse() * cottage.transform
	if home:
		if data.mooring.get("docked", false):
			cottage.tie_boat()
			skiff.moor()
			skiff.position = cottage.transform * River.BERTH
			skiff.rotation.y = cottage.rotation.y
			skiff.show()
		cottage.light_windows(smoothstep(6.,12.,data.casts))
		frame_home(home_view,true)
	if afloat:
		follow(0.)
	sync_camera()
	cast = 0
	pull = 0
	bite = false


func push_off():
	river.rowing = true
	river.speed = 4.4
	river.phase = .74
	view_yaw = river.heading
	blend = 1.
	clearance = .15
	follow(0.)
	sync_camera()


func frame_home(view:int,instant:=false):
	home_view = view
	var position_goal:Vector3 = [Vector3(0,8.25,13.5),Vector3(-1.17,5.06,10.9),Vector3(3.72,5.28,10.8)][view]
	var pitch := deg_to_rad([-18.2,-14.1,-17.8][view])
	var lens:float = [38.,27.,31.][view]
	if skiff.visible and view == 0:
		position_goal = Vector3(-1.12, 8.25, 15.45)
		pitch = deg_to_rad(-18.8)
		lens = 38.
	if view==2 and not cottage.has_boathouse():
		position_goal = Vector3(-1.17,4.42,10.1)
		pitch = deg_to_rad(-21.)
		lens = 28.
	if skiff.visible and view == 2:
		position_goal = Vector3(-1.45, 5.5, 12.8)
		pitch = deg_to_rad(-22.)
		lens = 30.
	if home_tween:
		home_tween.kill()
	if instant:
		camera.position = position_goal
		camera.rotation.x = pitch
		camera.fov = lens
		return
	home_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	home_tween.tween_property(camera,"position",position_goal,.63)
	home_tween.tween_property(camera,"rotation:x",pitch,.63)
	home_tween.tween_property(camera,"fov",lens,.63)


func set_zone(zone: int, casts: int, instant := false):
	if zone != area or instant:
		fade_from = zone_mix
		fade_to = Vector4.ZERO
		fade_to[zone] = 1.0
		fade_progress = 1.0 if instant or area < 0 else 0.0
		if fade_progress == 1.0:
			zone_mix = fade_to
		area = zone
	set_time(casts)


func zone_color(palette: Array) -> Color:
	var color := Color(0, 0, 0, 0)
	for i in palette.size():
		if zone_mix[i] > 0.0:
			color += Color(palette[i]) * zone_mix[i]
	return color


func set_time(casts: float):
	cast_count = roundi(casts)
	var deep := zone_mix.w
	var evening := smoothstep(6, 12, casts) * lerpf(1.0, .26, deep)
	var color := zone_color(SKY_EDGE).lerp(Color("ff9d80"), evening)
	water.set_shader_parameter("deep", zone_color(DEEP))
	water.set_shader_parameter("shore", zone_color(SHORE))
	water.set_shader_parameter("leaf_tint", zone_color(LEAVES))
	sky_mat.set_shader_parameter("starlight", zone_mix.z + deep)
	sky_mat.set_shader_parameter("aurora_strength", deep)
	sky_mat.set_shader_parameter("upper", zone_color(SKY_TOP).lerp(Color("7466b3"), evening))
	sky_mat.set_shader_parameter("lower", color)
	env.ambient_light_color = Color("fff9f5").lerp(Color("cebae9"), evening).lerp(Color("ad9dea"), deep)
	env.fog_light_color = Color("c6dfe9").lerp(Color("716eac"), deep).lerp(color, evening * .87)
	sun.light_color = Color("fff3df").lerp(Color("ffa25e"), evening).lerp(Color("d7caff"), deep)
	sun.light_energy = 0.34 - 0.08 * evening
	env.fog_density = .004 if home else .0085
	if home:
		env.ambient_light_color = Color("fff6e7").lerp(Color("9198d4"),evening)
		sun.light_color = Color("fff1d6").lerp(Color("ffbd93"),evening)
		sun.light_energy = .306-.17*evening
	sun.rotation_degrees.x = -49 + evening * 25
	water.set_shader_parameter("light_tint", Color.WHITE.lerp(Color("ffc8e8"), evening))


func fishing_frame(pos: Vector2, heading: float) -> Transform3D:
	var frame := Basis(Vector3.UP, heading - River.SEAT_YAW)
	return Transform3D(frame, Vector3(pos.x, 0, pos.y) - frame * SEAT)


func follow(dt:float):
	var desired := river.heading if river.rowing else framing
	view_yaw = lerp_angle(view_yaw,desired,1.-exp(-dt*8.))
	rig.transform = fishing_frame(river.pos, view_yaw)
	if previewing or (blend == 0. and not river.rowing):
		return
	var u := smoothstep(0.,1.,blend)
	var yaw := (-PI/2+River.SEAT_YAW+river.orbit)*u
	var offset := Vector2.from_angle(PI/2-yaw-view_yaw+River.SEAT_YAW)
	var space := 1.
	for i in range(2,10):
		if river.gap(river.pos+offset*i)<1.7:
			space = i/10.
			break
	clearance = lerpf(clearance,space,1.-exp(-dt*9.))
	var dist := lerpf(4.25,8.3,clearance)
	var height := 4.7
	camera.position = Vector3(0,3.63,10).lerp(SEAT+Vector3(0,3.63,10),u)
	camera.position += Vector3(sin(yaw)*dist,(height-3.63)*u,cos(yaw)*dist-dist)
	camera.position.z += (dist-10.)*u
	camera.rotation = Vector3(lerpf(deg_to_rad(-8.36),-atan2(height-.95,dist)+.102,u),yaw,0)
	camera.fov = lerpf(39.,54.+(1.-clearance)*8.,u)

func oar_spray(dt:float):
	for side in 2:
		var ring:Vector3 = ripples[side]
		ring.z = minf(1.,ring.z+dt*1.18)
		if blend > .91 and river.rowing:
			var blade := skiff.blade(side)
			if blade.y < .045 and not submerged[side]:
				submerged[side] = true
				ring = Vector3(blade.x,blade.z,0)
				blade_dipped.emit(side,blade,absf(river.power[side]))
			elif blade.y > .09:
				submerged[side] = false
		else:
			submerged[side] = false
		ripples[side] = ring
		water.set_shader_parameter("port" if side==0 else "starboard",ring)
		for i in 8:
			var drop: MeshInstance3D = spray[side*8+i]
			var t := ring.z*(1.68+.12*(i%4))
			drop.visible = t<1.
			if drop.visible:
				drop.position = Vector3(ring.x,0,ring.y)+Vector3(cos(i*2.4)*.6*t,t*(1.-t)*(1.+i*.13),sin(i*2.4)*.6*t)
				drop.rotation.z = i+t*4.

func _process(delta):
	if not skiff:
		return
	if fade_progress < 1.0:
		fade_progress = minf(1.0, fade_progress + delta / ZONE_FADE_SECONDS)
		zone_mix = fade_from.lerp(fade_to, smoothstep(0.0, 1.0, fade_progress))
		set_time(cast_count)
	clock += delta
	var t := clock
	if duel:
		if duel.fight.main.tests or DisplayServer.window_is_focused():
			duel.tick(delta)
		return
	if afloat:
		for boss in guardians:
			boss.visible = river.pos.distance_to(River.pool(boss.z))<64. and not player_data.boss_parts.has(boss.z) and player_data.boss_days.get(boss.z,0)!=player_data.day
			if boss.visible:
				boss.tick(t)
				boss.rotation.y = atan2(river.pos.x-boss.position.x,river.pos.y-boss.position.z)
		blend = move_toward(blend,1. if river.rowing else 0.,delta*1.45)
		follow(delta)
		wildlife.tick(delta)
	sync_camera()
	water.set_shader_parameter("cruising",blend)
	water.set_shader_parameter("speed",river.speed/7.)
	water.set_shader_parameter("yaw",rig.rotation.y+skiff.rotation.y)
	water.set_shader_parameter("hull",Vector2(skiff.global_position.x,skiff.global_position.z) if skiff.is_visible_in_tree() else Vector2(80,80))
	if afloat:
		water.set_shader_parameter("shoal",River.location(river.nearest))
	skiff.position.y = sin(t * 1.8) * .031
	skiff.rotation.z = sin(t * 1.5) * .013
	skiff.rotation.x = cos(t * 1.92) * .027
	if not home:
		skiff.pose(pull)
		skiff.row(river.phase, river.power.x, river.power.y, smoothstep(0.,1.,blend))
	oar_spray(delta)
	skiff.animate_pal(t, bite)
	line.visible = not home and blend < .24
	bob.visible = line.visible
	var tip := rig.to_local(skiff.tip())
	var rest := tip + Vector3(0.14 + 0.11 * sin(t * 1.62), -1.38, 0.02)
	bob.position = rest.lerp(target, cast)
	bob.position.y += sin(cast * PI) * 1.6 + sin(t * 3.66) * 0.032
	if bite:
		bob.position.y -= 0.085 + 0.074 * sin(t * 17)
	bob.rotation.z = sin(t * 3.9) * .13
	splash = maxf(0, splash - delta * 1.37)
	water.set_shader_parameter("splash", splash)
	water.set_shader_parameter(
		"bob", Vector2(bob.global_position.x, bob.global_position.z) if cast > .99 else Vector2(80, 80)
	)
	if line.visible:
		draw_line_to(tip,bob.position+Vector3.UP*.28,.21*cast*(1.-pull),.008)
	for i in range(glitter.size()):
		var v := sin(t * 1.94 + i * 55.9)
		glitter[i].visible = blend < .25 and v > .82
		if v > .82:
			glitter[i].scale = Vector3.ONE * pow((v - .82) / .18, 2.) * (0.48 + 0.21 * (i % 4))
	for i in range(swimmers.size()):
		var f: Node3D = swimmers[i]
		f.visible = blend < .25
		var dir := 1 if i % 2 else -1
		f.position = Vector3(
			(fposmod(i * 6.2 + t * (.29 + .03 * (i % 3)), 18) - 9) * dir,
			.012,
			-4.6 + (i % 5) * 1.67 + .35 * sin(t * .96 + i)
		)
		f.rotation.y = (PI if dir == -1 else 0.) - .4 * cos(t * .96 + i) * dir + .11 * sin(t * 7 + i)


func draw_line_to(tip: Vector3, end: Vector3, sag: float, width: float):
	var mesh: ImmediateMesh = line.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, line_mat)
	var side := Vector3.FORWARD.cross(end-tip).normalized()*width
	for i in 19:
		var u := i/18.
		var p := tip.lerp(end,u)
		p.y -= sin(PI*u)*sag
		mesh.surface_add_vertex(p-side)
		mesh.surface_add_vertex(p+side)
	mesh.surface_end()
