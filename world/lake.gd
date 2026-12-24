extends Node3D

const Land = preload("res://world/land.gd")
const Skiff = preload("res://world/skiff.gd")
const Cottage = preload("res://world/cottage.gd")
const Stock = preload("res://stock.gd")
const SKY_TOP := ["55bcf4", "79bbe4", "7075ca", "141d60"]
const SKY_EDGE := ["ffeec2", "ffdaaf", "ffc5cc", "7e70cf"]
const DEEP := ["087f93", "117597", "355ca2", "253974"]
const SHORE := ["6de5d4", "80e6cf", "76e1f3", "9698fe"]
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
	add_child(camera)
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
	plane.mesh.size = Vector2(350, 350)
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plane.layers = 2
	plane.position.z = -68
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
	add_child(line)
	add_child(bob)
	blob(bob, Vector3.ZERO, Vector3(.114, .122, .114), "fff1cd")
	float_top = blob(bob, Vector3.UP * .075, Vector3(.108, .094, .108), "f54d2e")
	blob(bob, Vector3.UP * .16, Vector3(.021, .14, .021), "533730")
	blob(bob, Vector3.UP * .29, Vector3.ONE * .048, "ffb229")
	var rng := RandomNumberGenerator.new()
	rng.seed = 444
	for i in range(52):
		var g := Node3D.new()
		add_child(g)
		g.position = Vector3(rng.randf_range(-8, 8), .055, rng.randf_range(-8, 2.45))
		blob(g, Vector3.ZERO, Vector3(.016, .12, .016), "ffffd9", true)
		blob(g, Vector3.ZERO, Vector3(.097, .015, .014), "ffffd9", true)
		glitter.append(g)
	for i in range(11):
		var fish := Node3D.new()
		add_child(fish)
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
	if skiff:
		skiff.queue_free()
	skiff = Skiff.new()
	add_child(skiff)
	skiff.setup(data.boat, data.rod, data.outfit, data.pal)
	float_top.material_override.albedo_color = Color(
		Stock.LURE_COLORS[Stock.index_of(Stock.LURES, data.lure)]
	)
	skiff.visible = not home
	skiff.position = Vector3(-1.42, 0, 0)
	skiff.rotation.y = -0.17
	if not home:
		camera.fov = 25 if preview else 39
		camera.position.x = -1.12 if preview else 0.0
		camera.rotation.x = deg_to_rad(-13.1 if preview else -8.36)
		mirror.position = camera.position * Vector3(1, -1, 1)
		mirror.rotation.x = -camera.rotation.x
		mirror.fov = camera.fov


func refresh(data: Dictionary, at_home: bool):
	var zone: int = 0 if at_home else data.zone
	if area != zone or home != at_home:
		if land:
			land.queue_free()
		land = Land.new()
		add_child(land)
		land.setup(zone, at_home)
	area = zone
	home = at_home
	if cottage:
		cottage.queue_free()
	dress(data)
	if area == 0:
		cottage = Cottage.new()
		add_child(cottage)
		cottage.setup(data.house, data.palette, data.garden)
		cottage.position = Vector3(3.25, 0, -3.7) if home else Vector3(-10.55, 0, -15)
		cottage.rotation.y = -0.38 if home else 0.34
	camera.fov = 39 if not home else 38
	camera.position = Vector3(0, 3.63, 10) if not home else Vector3(0, 6.1, 12)
	camera.rotation.x = deg_to_rad(-8.36 if not home else -14.1)
	mirror.position = camera.position * Vector3(1, -1, 1)
	mirror.rotation.x = -camera.rotation.x
	mirror.fov = camera.fov
	water.set_shader_parameter("deep", Color(DEEP[area]))
	water.set_shader_parameter("shore", Color(SHORE[area]))
	water.set_shader_parameter("yaw", skiff.rotation.y)
	water.set_shader_parameter(
		"hull", Vector2(skiff.position.x, skiff.position.z) if not home else Vector2(80, 80)
	)
	set_time(data.casts)
	cast = 0
	pull = 0
	bite = false


func set_time(casts: int):
	var evening := smoothstep(6, 12, casts)
	sky_mat.set_shader_parameter("area", area)
	if area == 3:
		evening *= .26
	var color := Color(SKY_EDGE[area]).lerp(Color("ff9d80"), evening)
	sky_mat.set_shader_parameter("upper", Color(SKY_TOP[area]).lerp(Color("7466b3"), evening))
	sky_mat.set_shader_parameter("lower", color)
	env.ambient_light_color = Color("fff9f5").lerp(Color("cebae9"), evening)
	env.fog_light_color = (Color("716eac") if area == 3 else Color("c6dfe9")).lerp(color, evening * 0.87)
	sun.light_color = Color("fff3df").lerp(Color("ffa25e"), evening)
	sun.light_energy = 0.34 - 0.08 * evening
	if area == 3:
		sun.light_color = Color("d7caff")
		env.ambient_light_color = Color("ad9dea")
	sun.rotation_degrees.x = -49 + evening * 25
	water.set_shader_parameter("light_tint", Color.WHITE.lerp(Color("ffc8e8"), evening))


func _process(delta):
	if not skiff:
		return
	clock += delta
	var t := clock
	skiff.position.y = sin(t * 1.8) * .031
	skiff.rotation.z = sin(t * 1.5) * .013
	skiff.rotation.x = cos(t * 1.92) * .027
	skiff.pose(pull)
	skiff.animate_pal(t, bite)
	line.visible = not home
	bob.visible = not home
	var tip := skiff.tip()
	var rest := tip + Vector3(0.14 + 0.11 * sin(t * 1.62), -1.38, 0.02)
	bob.position = rest.lerp(target, cast)
	bob.position.y += sin(cast * PI) * 1.6 + sin(t * 3.66) * 0.032
	if bite:
		bob.position.y -= 0.085 + 0.074 * sin(t * 17)
	bob.rotation.z = sin(t * 3.9) * .13
	splash = maxf(0, splash - delta * 1.37)
	water.set_shader_parameter("splash", splash)
	water.set_shader_parameter(
		"bob", Vector2(bob.position.x, bob.position.z) if cast > .99 else Vector2(80, 80)
	)
	if not home:
		var mesh: ImmediateMesh = line.mesh
		mesh.clear_surfaces()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, line_mat)
		var end := bob.position + Vector3.UP * .28
		var side := Vector3.FORWARD.cross(end - tip).normalized() * .008
		for i in range(19):
			var u := i / 18.
			var p := tip.lerp(end, u)
			p.y -= sin(PI * u) * .21 * cast * (1 - pull)
			mesh.surface_add_vertex(p - side)
			mesh.surface_add_vertex(p + side)
		mesh.surface_end()
	for i in range(glitter.size()):
		var v := sin(t * 1.94 + i * 55.9)
		glitter[i].visible = v > .82
		if v > .82:
			glitter[i].scale = Vector3.ONE * pow((v - .82) / .18, 2.) * (0.48 + 0.21 * (i % 4))
	for i in range(swimmers.size()):
		var f: Node3D = swimmers[i]
		var dir := 1 if i % 2 else -1
		f.position = Vector3(
			(fposmod(i * 6.2 + t * (.29 + .03 * (i % 3)), 18) - 9) * dir,
			.012,
			-4.6 + (i % 5) * 1.67 + .35 * sin(t * .96 + i)
		)
		f.rotation.y = (PI if dir == -1 else 0.) - .4 * cos(t * .96 + i) * dir + .11 * sin(t * 7 + i)
