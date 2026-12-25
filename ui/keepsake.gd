extends Control
## Small painted illustrations, in a 100 x 100 frame.
const INK:=Color("573c37")
const GOLD:=Color("ffc845")
const WHITE:=Color("fffbdd")
const CORAL:=Color("ff8061")
const MINT:=Color("77ddbd")
const BLUE:=Color("477eb5")
const PINK:=Color("ffa1b9")
const VIOLET:=Color("9474d5")
var kind:int

func dot(x:float,y:float,r:float,c:Color,edge:=0.):
	if edge>0: draw_circle(Vector2(x,y),r+edge,INK,true,-1,true)
	draw_circle(Vector2(x,y),r,c,true,-1,true)

func shape(points:Array,c:Color,w:=3.):
	var poly:=PackedVector2Array()
	for a in points: poly.append(Vector2(a[0],a[1]))
	draw_colored_polygon(poly,c)
	if w>0:
		poly.append(poly[0])
		draw_polyline(poly,INK,w,true)

func stroke(a:Vector2,b:Vector2,c:Color,w:=3.):
	draw_line(a,b,c,w,true)

func sparkle(x:int,y:int):
	shape([[x,y-9],[x+3,y-2],[x+8,y],[x+3,y+2],[x,y+9],[x-3,y+2],[x-8,y],[x-3,y-2]],WHITE,0)

func _draw():
	draw_set_transform(Vector2.ZERO,0,size/100.)
	match kind:
		0:
			shape([[40,43],[60,43],[68,79],[60,88],[39,88],[32,79]],WHITE)
			shape([[10,51],[16,36],[29,21],[42,15],[57,15],[75,25],[88,44],[90,54],[82,59],[17,59]],CORAL)
			for p in [Vector2(30,42),Vector2(52,26),Vector2(72,46)]: dot(p.x,p.y,7,WHITE)
		1:
			for j in 8:
				var a:=Vector2(50,50)+Vector2.from_angle(j*TAU/8)*25
				dot(a.x,a.y,15,WHITE,2)
			dot(50,50,19,GOLD,3)
		2:
			shape([[50,33],[38,14],[17,13],[23,27],[38,33]],MINT)
			stroke(Vector2(48,42),Vector2(60,12),INK,5)
			shape([[50,34],[68,28],[81,35],[87,49],[79,75],[63,88],[50,84],[35,88],[20,73],[14,49],[22,34],[35,28]],CORAL)
			dot(30,46,7,WHITE)
		3:
			for j in 12:
				var a:=Vector2.from_angle(j*PI/6)
				stroke(Vector2(50,50)+a*33,Vector2(50,50)+a*43,INK,6)
			dot(50,50,27,GOLD,3)
			for x in [40,60]: dot(x,48,3,INK)
			draw_arc(Vector2(50,54),7,0,PI,12,INK,3,true)
		4:
			dot(50,50,38,GOLD,3)
			dot(50,50,32,WHITE)
			dot(50,50,28,Color("ff9738"))
			for j in 8:stroke(Vector2(50,50),Vector2(50,50)+Vector2.from_angle(j*PI/4)*30,WHITE,3)
		5:
			shape([[50,6],[64,34],[95,39],[72,61],[76,91],[50,77],[24,91],[28,61],[5,39],[36,34]],CORAL)
			for j in 5:
				var a:=Vector2(50,51)+Vector2.UP.rotated(j*TAU/5)*18
				dot(a.x,a.y,4,WHITE)
		6:
			shape([[34,83],[10,47],[13,31],[28,29],[34,18],[50,13],[67,18],[73,29],[88,31],[91,47],[66,83]],PINK)
			for x in [24,38,50,62,76]:stroke(Vector2(50,82),Vector2(x,29 if x!=50 else 22),WHITE,4)
			dot(50,76,11,WHITE,2)
		7:
			for j in 4:
				var x:=27+j*15
				draw_polyline(PackedVector2Array([Vector2(x,45),Vector2(x+4,63),Vector2(x-3,73),Vector2(x+2,83)]),INK,6,true)
			shape([[13,54],[17,32],[30,17],[50,12],[70,17],[83,32],[87,54],[71,60],[60,55],[43,60],[30,55]],VIOLET)
			dot(37,38,4,INK)
			dot(62,38,4,INK)
		8:
			dot(50,51,34,Color("9cd2ee"),3)
			dot(46,46,28,Color("e2f2ff"))
			dot(35,35,9,Color.WHITE)
			sparkle(75,25)
		9:
			shape([[10,38],[30,14],[70,14],[90,38],[50,88]],VIOLET)
			shape([[10,38],[30,14],[44,38],[50,88]],PINK,2)
			shape([[30,14],[70,14],[44,38]],WHITE,2)
			stroke(Vector2(44,38),Vector2(90,38),INK)
		10:
			shape([[66,10],[37,15],[18,34],[15,58],[27,80],[51,89],[74,82],[88,63],[68,68],[46,59],[40,39],[48,20]],GOLD)
			sparkle(69,37)
		11:
			dot(50,50,31,VIOLET,3)
			shape([[5,60],[18,48],[20,55],[11,62],[29,61],[73,43],[90,34],[78,36],[75,30],[94,28],[96,37],[81,51],[29,71],[9,70]],GOLD,2)
			sparkle(36,36)
		12:
			shape([[14,49],[30,56],[61,45],[80,62],[74,79],[58,87],[34,85],[18,74],[10,58]],GOLD)
			dot(58,38,26,GOLD,3)
			shape([[75,40],[91,41],[95,45],[81,52],[72,50]],CORAL,2)
			dot(66,34,5,INK)
			dot(68,32,1.7,WHITE)
			dot(57,45,5,CORAL)
			shape([[30,62],[49,58],[59,65],[56,74],[43,77],[31,72]],Color("ffe683"),2)
			stroke(Vector2(43,58),Vector2(72,60),BLUE,6)
		13:
			draw_set_transform(Vector2(20,-10)*size/100.,.34,size/100.)
			shape([[37,12],[60,12],[57,31],[41,31]],Color("cd8451"))
			shape([[34,23],[63,23],[63,32],[59,32],[59,41],[73,52],[75,81],[68,89],[29,89],[23,81],[24,52],[38,41],[38,32],[34,32]],MINT)
			shape([[31,61],[64,50],[68,73],[36,81]],WHITE,2)
			dot(50,65,7,CORAL,2)
			stroke(Vector2(38,35),Vector2(60,35),CORAL,5)
			sparkle(74,28)
		14:
			shape([[12,46],[15,28],[26,20],[75,20],[86,28],[89,46],[85,82],[15,82]],Color("b86738"),4)
			for x in [24,72]: stroke(Vector2(x,22),Vector2(x,80),GOLD,8)
			stroke(Vector2(14,48),Vector2(87,48),INK,5)
			dot(50,51,13,GOLD,3)
			dot(50,51,4,INK)
			sparkle(82,21)

