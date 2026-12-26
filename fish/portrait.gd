extends Control
## A hand-built vector field guide. All geometry is in a 300 × 180 frame.
const C = preload("res://fish/catalog.gd")
const PALETTE := [
	["b74332", "ff9951", "ffda79"], ["138780", "64d9b1", "f8bb59"],
	["b53562", "ff8ba2", "ffcf74"], ["2959a0", "59b5e8", "ffb754"],
	["945233", "e3ae72", "fff1ad"], ["d36b20", "ffce47", "fa7645"],
	["356650", "96bf59", "ffbd54"], ["7153a1", "c4a7f6", "ff9198"],
	["922946", "f75b43", "ffce61"], ["146197", "46d4d6", "faff9e"],
	["46218c", "a270ec", "61f6d9"], ["27295d", "5166bf", "92fcef"],
	["568499", "dbf4ec", "f77d62"], ["63275b", "ab5599", "ffb27f"],
	["c75c50", "ffb88d", "fff493"], ["142941", "376284", "77ede1"]
]
const PAPER := Color("fff6d7")
const INK := Color("19344a")
const SILHOUETTE := Color("68908b")
# Half-height, position of tail root, arch of spine and caudal fin style.
const SHAPES := [
	[33, 72, 3, 0], [37, 81, 4, 0], [60, 80, 2, 1], [47, 80, 6, 3],
	[52, 79, 3, 0], [27, 84, 2, 3], [36, 77, 6, 1], [46, 44, 4, 2],
	[23, 100, 14, 2], [39, 94, 3, 4], [34, 88, 6, 4], [66, 79, 0, 1],
	[60, 76, 4, 3], [33, 92, 0, 4], [57, 72, 0, 1], [29, 94, 1, 4],
	[31, 81, 4, 0], [25, 89, 15, 2], [39, 73, 4, 0], [41, 84, 6, 1],
	[46, 80, 2, 1], [46, 78, 4, 3], [57, 70, 2, 0], [20, 105, 14, 2]
]

@export_range(0,239) var fish_id: int = 0:
	set(value):
		fish_id = clampi(value, 0, C.COUNT - 1)
		queue_redraw()
@export var silhouette := false:
	set(value):
		silhouette = value
		queue_redraw()

var shape: int
var pattern: int
var shadow: Color
var scales: Color
var accent: Color
var outline: Color
var belly: Color
var h: float
var nose: float
var root: float
var arch: float

const GUARDIAN_COLORS := [
	["225047","4ba86b","ffcd51"], ["7d3036","f46136","ffe771"],
	["424297","8c79e4","72f7e6"], ["33245e","674eb7","ff90cf"]
]
var guardian := -1

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var zoom := minf(size.x / 300.0, size.y / 180.0)
	if zoom <= 0.0:
		return
	draw_set_transform(size * 0.5, 0, Vector2.ONE * zoom)
	var f := C.get_fish(fish_id)
	shape = f.shape
	pattern = f.pattern
	var palette: Array = PALETTE[f.palette]
	if guardian>=0:
		palette=GUARDIAN_COLORS[guardian]
		pattern=[C.SCALE,C.TIGER,C.DIAMOND,C.STAR][guardian]
	shadow = Color(palette[0])
	scales = Color(palette[1])
	accent = Color(palette[2])
	outline = shadow.lerp(INK, 0.59)
	belly = scales.lerp(PAPER, 0.79)
	var anatomy: Array = SHAPES[shape]
	h = anatomy[0] * (0.95 + 0.025 * (fish_id % 5))
	root = anatomy[1]
	arch = anatomy[2]
	nose = -136.0
	if shape == C.BILL or shape == C.SAIL:
		nose = -86.0
		_patch([Vector2(-65, -8), Vector2(-145, 4), Vector2(-68, 8)], scales)
	if shape == C.ANGLER:
		_lure()
	_tail(anatomy[3])
	_fins()
	if shape == C.PUFFER:
		for i in 8:
			var u := 0.14 + i*0.085
			_patch([_at(u,-0.91),_at(u+0.056,-1.11),_at(u+0.052,-0.92)],accent,1.6)
	_body()
	if not silhouette:
		_marks()
		_face()
	_wing()
	if guardian>=0 and not silhouette:
		var base := _at(.24,-.9)
		var crown := PackedVector2Array()
		for v in [Vector2(-20,1),Vector2(-26,-27),Vector2(-10,-16),Vector2(0,-36),Vector2(10,-16),Vector2(26,-27),Vector2(20,1)]:
			crown.append(base+v)
		_patch(crown,Color("ffce4e"))
		draw_circle(base+Vector2(0,-12),5,shadow)
		draw_circle(base+Vector2(0,-13),3,accent)

func _patch(path: PackedVector2Array, pigment: Color, width := 2.7) -> void:
	draw_colored_polygon(path, SILHOUETTE if silhouette else pigment)
	if width > 0:
		path.append(path[0])
		draw_polyline(path, SILHOUETTE if silhouette else outline, width, true)

func _curve(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in 13:
		line.append(a.bezier_interpolate(b, c, d, i / 12.0))
	return line

func _stroke(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color, width: float) -> void:
	draw_polyline(_curve(a, b, c, d), SILHOUETTE if silhouette else color, width, true)

# A coordinate along the body and a fraction from its spine to either edge.
func _at(u: float, v: float) -> Vector2:
	var spine := -arch * sin(u * TAU)
	var profile := 1.43 - 1.1*u
	match shape:
		C.PUFFER, C.ANGLER:
			# A round belly arches back up before the little tail.
			profile = (1.26 - 0.15*u) * (1.0 - 0.84*smoothstep(0.47,0.94,u))
		C.SUNFISH, C.ANGEL, C.BANNER, C.LION:
			profile = 1.15 - 0.22*u - 0.72*pow(u, 5)
		C.SHARK, C.TUNA, C.FLYER:
			profile *= 0.46 + 0.61*smoothstep(-0.09,0.29,u)
		C.GOBY, C.CATFISH:
			profile = 1.61 - 1.3*smoothstep(0.11,0.80,u)
		C.PIKE:
			profile = 0.73 + 0.37*sin(PI*u) - 0.31*u
		C.EEL, C.OAR, C.DRAGON:
			profile = 1.13 - 0.33*u + 0.31*cos(u*PI*1.58)
	var radius := h * (sqrt(maxf(0, 4*u*(1-u))) * profile + 0.18*pow(u, 5))
	return Vector2(lerpf(nose, root, u), spine + v*radius)

func _band(top: float, bottom: float, start := 0.0, end := 1.0) -> PackedVector2Array:
	var path := PackedVector2Array()
	for i in 41:
		path.append(_at(lerpf(start, end, i/40.0), top))
	for i in range(40, 0 if start == 0 else -1, -1):
		path.append(_at(lerpf(start, end, i/40.0), bottom))
	return path

func _body() -> void:
	var path := _band(-1.0, 1.0)
	if silhouette:
		_patch(path, scales)
		return
	draw_colored_polygon(path, belly)
	draw_colored_polygon(_band(-1, 0.71), scales.lerp(belly, 0.45))
	draw_colored_polygon(_band(-1, 0.45), scales)
	draw_colored_polygon(_band(-1, -0.22), scales.lerp(shadow, 0.47))
	draw_colored_polygon(_band(-1, -0.62), shadow)
	path.append(path[0])
	draw_polyline(path, outline, 3.0, true)
	_stroke(_at(0.055,-0.77), _at(0.13,-1), _at(0.27,-0.89), _at(0.44,-0.85), Color(PAPER, 0.63), 3.7)

func _tail(style: int) -> void:
	var a := Vector2(root - 8, 0)
	var length := 141.0 - a.x
	var spread := 38.0 + (fish_id%5)*3.6
	var fin := scales.lerp(accent, 0.61)
	if style == 4:
		spread = 54.0 if shape == C.SHARK else 44.0
	if style == 2:
		spread = 61 if shape == C.VEIL else 24
	# Draw the two lobes as one continuous fan.
	var top := a + Vector2(length, -spread)
	var low := a + Vector2(length * 0.94, spread * (0.55 if shape == C.SHARK else 0.94))
	var pinch := [0.56, 0.99, 0.31, 0.83, 0.30][style] as float
	var mid := a + Vector2(length * pinch, 0)
	var bend := 0.6 if style == 2 else 0.22
	var upper := _curve(a - Vector2(0,6), a + Vector2(length*0.27, -8), top - Vector2(length*bend, 0), top)
	var edge := _curve(top, top + Vector2(2,spread*0.41), mid - Vector2(0,6), mid)
	var end := _curve(mid, mid + Vector2(0,6), low + Vector2(2,-spread*0.41), low)
	var lower := _curve(low, low - Vector2(length*bend, 0), a + Vector2(length*0.27, 8), a + Vector2(0,6))
	_patch(upper + edge.slice(1) + end.slice(1) + lower.slice(1), fin)
	if silhouette:
		return
	for pts in [edge, end]:
		for k in [2, 5, 8, 10]:
			var target: Vector2 = pts[k]
			draw_line(a, a.lerp(target, 0.86), Color(outline, 0.35), 1.8, true)
		var glint := PackedVector2Array()
		for p: Vector2 in pts.slice(2,11):
			glint.append(p.move_toward(a, 4))
		draw_polyline(glint, Color(PAPER,0.66), 2.4, true)

func _fins() -> void:
	var back := _at(0.36,-0.78)
	var tip := Vector2(18 + fish_id%5*6, maxf(-81, -h-23))
	var end := _at(0.80,-0.75)
	match shape:
		C.SHARK, C.TUNA:
			tip = Vector2(10,-78)
		C.PIKE:
			back = _at(0.68,-0.78)
			tip = Vector2(73,-51)
			end = _at(0.92,-0.77)
		C.ANGEL, C.BANNER, C.SAIL:
			tip = Vector2(64,-83)
			back = _at(0.22,-0.60)
			end = _at(0.91,-0.69)
		C.EEL, C.DRAGON, C.OAR:
			_patch(_band(-1.56, -0.60, 0.24, 1.0), accent)
		C.PUFFER:
			back = _at(0.68,-0.55)
			tip = Vector2(74,-51)
			end = _at(0.9,-0.64)
	if shape in [C.PERCH, C.LION, C.SAIL, C.DRAGON]:
		for i in 9:
			var u := i/16.0 + 0.22
			var peak := _at(u,-1.0) + Vector2(12+i*1.5, -clampf(12 + (9-i)*1.1 + (15 if shape!=C.PERCH else 0), 9, 36))
			_patch([_at(u,-0.62), peak, _at(u+0.18,-0.6)], accent if i%2 else scales, 2)
	elif shape not in [C.EEL, C.OAR]:
		var corner := tip.lerp(back, 0.36) + Vector2(-16,-4)
		var inner := (tip+end)*0.50 + Vector2(-11,4)
		_patch(_curve(back, back+Vector2(24,-16), corner, tip) + _curve(tip,inner,inner,end).slice(1), scales.lerp(accent,0.38))
		if not silhouette:
			for i in 4:
				var src := back.lerp(end, 0.20+0.11*i)
				draw_line(src, src.lerp(tip, 0.55), Color(outline,0.33),1.7,true)
	if shape in [C.BANNER, C.OAR, C.DRAGON]:
		_stroke(_at(0.25,-0.78),Vector2(-44,-87),Vector2(2,-85),Vector2(95,-73),accent,5)
	if shape in [C.TROUT,C.TUNA,C.SHARK,C.CATFISH]:
		_patch([_at(0.80,-0.78),_at(0.88,-1.58),_at(0.92,-0.8)],shadow,2)
	if shape in [C.EEL,C.OAR,C.PUFFER]:
		return
	var a := _at(0.51,0.68)
	var b := _at(0.79,0.65)
	var c := Vector2(56 if shape in [C.BANNER,C.ANGEL] else 32, minf(81, h+22))
	var fringe := _curve(a, a.lerp(c,0.4)+Vector2(-6,11), c-Vector2(16,2), c)
	fringe.append(b)
	_patch(fringe, accent)
	if not silhouette:
		for i in [5,8,10]:
			draw_line(b, b.lerp(fringe[i],0.89), Color(outline,0.37), 1.8, true)
	if shape in [C.BANNER,C.ANGEL,C.VEIL]:
		_stroke(_at(0.35,0.82),Vector2(-57,81),Vector2(-28,83),Vector2(21,84),shadow,4)

func _lure() -> void:
	_stroke(Vector2(-55,-34),Vector2(-55,-92),Vector2(-123,-96),Vector2(-127,-54),outline,5)
	var p := Vector2(-127,-54)
	draw_circle(p,13,SILHOUETTE if silhouette else outline,true,-1,true)
	if not silhouette:
		draw_circle(p,10,accent,true,-1,true)
		draw_circle(p-Vector2(3,3),4,PAPER,true,-1,true)

func _star(center: Vector2, radius: float) -> void:
	var path := PackedVector2Array()
	for i in 8:
		path.append(center + Vector2.from_angle(PI*i*0.25)*radius*(1 if i%2==0 else 0.32))
	_patch(path, PAPER, 0)

func _marks() -> void:
	var dark := shadow.lerp(outline, 0.47)
	var light := accent.lerp(PAPER, 0.44)
	var spots := 4 + (fish_id % 3)
	match pattern:
		C.LINE:
			_patch(_band(-0.21,0.23,0.29),dark,0)
			_patch(_band(-0.14,0.06,0.29),accent,0)
			_patch(_band(0.23,0.3,0.33),PAPER,0)
		C.BAR, C.TIGER:
			for i in spots:
				var u := 0.32 + i*0.60/spots
				var stop := 0.54 if pattern==C.BAR else 0.21 + 0.40*(i%2)
				var width := 0.23/spots
				var bottom := _at(u+width,stop)
				var upper := _at(u,-0.94)
				var edge := _at(u+width,-0.94)
				var offset := Vector2(6 if pattern==C.BAR else 12,0)
				var flank := (upper+bottom)*0.5
				var strip := _curve(upper,flank-offset*0.2,bottom-offset*0.7,bottom)
				var return_edge := _curve(bottom,bottom+offset*0.25,flank+offset,edge)
				_patch(strip + return_edge.slice(1), dark if i%2==0 else light,0)
		C.PATCH:
			for i in 4:
				var u := 0.33 + i*0.16
				var center := _at(u, -0.33 + 0.53*(i%2))
				var radius := minf(22, h*0.46)*(1-i*0.135)
				var pigment := accent if i%2==0 else shadow
				draw_circle(center, radius, pigment, true,-1,true)
				draw_circle(center+Vector2(radius,-radius*0.25),radius*0.65,pigment,true,-1,true)
		C.SCALE:
			for row in 3:
				for i in 7:
					var u := 0.32 + 0.086*i + 0.04*(row%2)
					var p := _at(u, -0.39 + row*0.34)
					draw_arc(p,minf(11,h*0.23)*(1.1-u*0.6),-1.05,1.05,8,Color(light,0.86),2.2,true)
		C.DIAMOND:
			for i in spots:
				var u := 0.34 + i*0.60/spots
				var d := 0.26/spots
				_patch([_at(u-d,0),_at(u,-0.69),_at(u+d,0),_at(u,0.54)],dark,0)
				draw_circle(_at(u,-0.05),3.2,light,true,-1,true)
		C.EYE:
			for u in [0.43,0.77]:
				var p := _at(u, -0.31)
				var r := h*0.27 if u<0.5 else h*0.21
				draw_circle(p,r+3,light,true,-1,true)
				draw_circle(p,r,dark,true,-1,true)
				draw_circle(p,r*0.45,scales,true,-1,true)
		C.DOT,C.STAR:
			for i in 13:
				var u := 0.30 + i*0.048
				var v := [-0.53,0.20,-0.12,0.36,-0.47,0.05][i%6] as float
				var p := _at(u,v)
				if pattern==C.STAR and i%4==0:
					_star(p, minf(9,h*0.24))
				else:
					draw_circle(p,(2.3+i%4)*(1.07-u*0.5),light if i%3 else dark,true,-1,true)
	if shape in [C.LANTERN,C.ANGLER,C.DRAGON]:
		for i in 8:
			draw_circle(_at(0.33+i*0.075,0.63),3.4,accent,true,-1,true)
			draw_circle(_at(0.33+i*0.075,0.63),1.9,PAPER,true,-1,true)

func _face() -> void:
	var eye := _at(0.143, -0.13)
	var radius := clampf(h*0.26, 8, 13)
	if shape in [C.ANGLER,C.PUFFER,C.LANTERN,C.GOBY]:
		radius += 3.0
	# Gill, rosy cheek and a curved smile.
	_stroke(_at(0.24,-0.45), _at(0.30,-0.31), _at(0.31,0.41), _at(0.22,0.63), Color(outline,0.59),2.8)
	var cheek := _at(0.19, 0.33)
	draw_line(cheek-Vector2(4,0),cheek+Vector2(4,0),Color("fa8575"),5,true)
	for side in [-4,4]:
		draw_circle(cheek+Vector2(side,0),2.5,Color("fa8575"),true,-1,true)
	var lip := _at(0.007,0.71)
	_stroke(lip, lip+Vector2(5,4), lip+Vector2(12,5), lip+Vector2(17,0), outline,2.9)
	draw_circle(eye,radius+1.8,outline, true,-1,true)
	draw_circle(eye,radius,PAPER,true,-1,true)
	draw_circle(eye-Vector2(1.2,0),radius*0.78,INK,true,-1,true)
	draw_circle(eye-Vector2(radius*0.26,radius*0.33),radius*0.26,Color.WHITE,true,-1,true)
	if shape in [C.CATFISH,C.CARP,C.DRAGON]:
		var length := 71 if shape!=C.CARP else 31
		for i in 2:
			var start := lip+Vector2(8+i*8,3)
			_stroke(start,start+Vector2(-15,30+i*12),start+Vector2(length*0.26,44+i*8),start+Vector2(length-i*14,28+i*20),outline,3.2)

func _wing() -> void:
	var a := _at(0.32,0.16)
	var b := _at(0.34,0.50)
	var tip := _at(0.52,0.74)
	if shape == C.FLYER:
		tip = Vector2(78,69)
		for i in 3:
			var feather := Vector2(62-i*18, 75+i*4)
			_patch(_curve(a,a+Vector2(10,24),feather-Vector2(2,16),feather)
				+ _curve(feather,feather-Vector2(12,0),b+Vector2(5,20),b).slice(1),
				scales.lerp(accent,0.24*i),2.0)
	elif shape in [C.LION,C.VEIL]:
		tip = Vector2(22,64)
	elif shape == C.SHARK:
		tip = Vector2(-4,57)
	var top := _curve(a,a+Vector2(10,-7),tip-Vector2(4,16),tip)
	var low := _curve(tip,tip+Vector2(-12,7),b+Vector2(5,8),b)
	var color := accent.lerp(scales,0.21)
	_patch(top + low.slice(1), color,2.4)
	if not silhouette:
		for i in [7,9,11]:
			draw_line(b,b.lerp(top[i],0.79),Color(outline,0.46),1.7,true)
