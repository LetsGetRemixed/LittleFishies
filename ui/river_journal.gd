extends "res://ui/paper.gd"

const Art=preload("res://ui/keepsake.gd")
const Puzzle=preload("res://world/bottle_map.gd")
const Outings=preload("res://world/outings.gd")
const Progress=preload("res://progress.gd")
const TINT:=[Color("d5edbe"),Color("ffe1a9"),Color("c5e8fa"),Color("e2d4fa")]
var main
var outings:Outings
var zone:=0
var puzzle:Puzzle
var focus_cell:=-1
var prize:=-1
var caption:Label
var board:Panel
var tile_buttons:Array[Button]=[]

func setup(controller):
	main=controller
	outings=main.outings
	zone=main.d.zone
	show_area(zone)

func picture(parent:Control,id:int,x:float,y:float,w:float):
	var image:=Art.new()
	image.kind=id
	place(parent,image,x,y,w,w)

func key(code:Key):
	if code==KEY_J:
		main.close_journal()
	elif code==KEY_ESCAPE:
		if puzzle: show_area(zone)
		else: main.close_journal()
	elif puzzle:
		if puzzle.complete:
			if code in [KEY_SPACE,KEY_ENTER]: show_area(zone)
			return
		match code:
			KEY_LEFT: focus_cell=posmod(focus_cell-1,puzzle.tiles.size())
			KEY_RIGHT: focus_cell=(focus_cell+1)%puzzle.tiles.size()
			KEY_UP: focus_cell=posmod(focus_cell-puzzle.side,puzzle.tiles.size())
			KEY_DOWN: focus_cell=(focus_cell+puzzle.side)%puzzle.tiles.size()
			KEY_ENTER, KEY_SPACE: turn(focus_cell)
			KEY_H: hint()
		if not puzzle.complete: update_tiles()
	else:
		match code:
			KEY_LEFT: show_area(posmod(zone-1,4))
			KEY_RIGHT: show_area((zone+1)%4)
			KEY_1: choose(false)
			KEY_2: choose(true)

func show_area(z:int):
	clear()
	puzzle=null
	zone=z
	var d:Dictionary=main.d
	var p:=window("River journal","leaf",1160,704,main.close_journal)
	label(p,"Day %d"%d.day,700,26,158,54,25,TEAL,true)
	coin(p,d.coins,878,23)
	for i in 4:
		var tab:=button(p,Progress.ZONES[i],40+i*272,101,260,52,show_area.bind(i),GOLD if i==zone else PAPER,23,23)
		if i>d.boat: icon(tab,"lock",10,14,24)
	for k in 2: activity_card(p,k==1)
	var owned:=0
	for i in 12: owned+=int(outings.owns(i))
	label(p,"Treasure pins",43,432,321,52,31,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	caption=label(p,"Find three pins in each habitat",322,437,529,44,20,TEAL)
	label(p,"%d / 12 found"%owned,896,435,210,48,22,TEAL,true,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 12:
		var x:=43+i*90
		var unlocked:=outings.owns(i)
		var pin:=button(p,"",x,494,81,86,describe.bind(i),TINT[floori(i/3.)],22,22)
		if unlocked: picture(pin,i,5,8,70)
		else: icon(pin,"lock",25,27,31)
	for z2 in 4:
		label(p,Progress.ZONES[z2],43+270*z2,585,262,34,17,MUTED,true)
	label(p,"New outings after sleep    •    Unfinished maps and rescues carry over    •    J to close",22,636,1116,39,19,TEAL)

func describe(i:int):
	caption.text=Outings.PINS[i] if outings.owns(i) else "Solve map %d in %s"%[i%3+1,Progress.ZONES[floori(i/3.)]]

func activity_card(p:Panel, bottle:bool):
	var d:Dictionary=main.d
	var rec:=outings.record(zone)
	var done:=outings.solved(zone) if bottle else outings.rescued(zone)
	var ready:bool=bottle and rec.bottle
	var count:=outings.kids(zone)
	var locked:bool=zone>d.boat
	var night:bool=d.casts>=Progress.DAY_LENGTH
	var target:=outings.BOTTLE if bottle else outings.nearest_kid(zone)
	var tracked:bool=main.river.objective==outings.location(zone,target)
	var c:=box(p,592 if bottle else 40,175,528,244,Color("d4f2eb" if bottle else "ffebbd"),28,3,INK,3)
	var title:="Bottled treasure" if bottle else "Little duck parade"
	var desc:="Find the bobbing bottle and piece together its river map." if bottle else "Row close to three ducklings, then lead them back to Mama."
	var action:="Find bottle   [2]" if bottle else "Find ducklings   [1]"
	var status:="Map in the river" if bottle else "%d / 3 following"%count
	if count==3 and not bottle:
		desc="Your flock is ready! Follow the route back to Mama duck."
		action="Lead them home   [1]"
	if ready:
		status="Map ready"
		desc="Turn the river tiles to reach the chest and earn a treasure pin."
		action="Solve map   [2]"
	if tracked: action="Stop guiding"
	if night and not ready: action="Rest first"
	if done:
		status="Complete today"
		action="Treasure found" if bottle else "Family reunited"
		desc="Another bottle will drift in tomorrow." if bottle else "The little ones are safe. Visit the family near the harbor."
	if locked:
		status="Habitat locked"
		desc="Upgrade to the %s at Pip’s shop."%main.ui.BOATS[zone]
		action="Better boat needed"
	picture(c,13 if bottle else 12,19,8,93)
	label(c,title,133,14,378,43,30,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	label(c,status,134,56,359,36,21,TEAL,true,HORIZONTAL_ALIGNMENT_LEFT)
	var note:=label(c,desc,24,104,480,65,20,INK,false,HORIZONTAL_ALIGNMENT_LEFT)
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	icon(c,"coin",22,185,36)
	label(c,"+%d"%outings.reward(zone,bottle),61,181,65,43,22,INK,true,HORIZONTAL_ALIGNMENT_LEFT)
	if not bottle:
		icon(c,"berry",118,186,33)
		label(c,"+3",154,181,49,43,21,INK,true)
	else:
		icon(c,"star",126,185,34)
		label(c,"Pin",158,181,52,43,20,INK,true)
	button(c,action,224,175,282,55,choose.bind(bottle),GOLD if ready else CREAM,22,24,locked or done or (night and not ready))

func choose(bottle:bool):
	if zone>main.d.boat: return
	if bottle and outings.record(zone).bottle:
		open_puzzle()
		return
	var target:=outings.BOTTLE if bottle else outings.nearest_kid(zone)
	if not outings.available(zone,target) or main.d.casts>=Progress.DAY_LENGTH: return
	if main.river.objective==outings.location(zone,target):
		main.river.waypoint=-1
		show_area(zone)
	else: main.start_outing(zone,bottle)

func open_puzzle():
	clear()
	tile_buttons.clear()
	var rec:=outings.record(zone)
	puzzle=Puzzle.new(zone,rec.maps,rec.tiles)
	focus_cell=0
	board=window("Bottled treasure","map",1070,694,show_area.bind(zone))
	label(board,Progress.ZONES[zone],654,22,298,56,25,TEAL,true)
	box(board,39,105,554,549,Color("28636a"),30,3,INK,5)
	var step:=470./puzzle.side
	var w:=step-5
	for i in puzzle.tiles.size():
		var x:=81+(i%puzzle.side)*step
		var y:=146+floori(i/float(puzzle.side))*step
		var b:=button(board,"",x,y,w,w,turn.bind(i),SAND,20,14)
		b.draw.connect(draw_tile.bind(b,i))
		tile_buttons.append(b)
	# Inlet on the left and the treasure port on the right.
	var inlet:=146+step*.5-3
	var outlet:=inlet+step*(puzzle.side-1)
	box(board,45,inlet-10,37,20,SEA,6)
	icon(board,"bobber",41,inlet-20,40)
	box(board,546,outlet-10,39,20,GOLD,6)
	picture(board,14,539,outlet-28,55)
	picture(board,13,756,100,145)
	label(board,"Connect the river",608,246,430,55,34,INK,true)
	var info:=label(board,"Turn the tiles to carry water from the bobber to the chest. You can leave extra tiles dry.",644,309,358,118,21,TEAL)
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	button(board,"Hint   H",657,460,333,60,hint,GOLD,25,26)
	button(board,"Save for later",657,533,333,55,show_area.bind(zone),SEA,23,23)
	label(board,"Click to turn   •   Arrows + Space",615,601,417,40,18,MUTED)
	update_tiles()

func draw_tile(b:Button,i:int):
	var p:=b.size*.5
	var ports:int=puzzle.tiles[i]
	var flowing:=i in puzzle.wet
	var fill:=Color("3cdac9" if flowing else "be9968")
	var width:=b.size.x*.265
	for layer in 3:
		var color:Color=[INK,fill,Color("a2fff4" if flowing else "e2c394")][layer]
		var size_px:float=[width+6,width,width*.22][layer]
		for j in 4:
			if ports & (1<<j):
				var end:=p+Vector2(Puzzle.STEPS[j])*(p.x+2)
				b.draw_line(p,end,color,size_px,true)
		b.draw_circle(p,size_px*.5,color,true,-1,true)
	if i==focus_cell: b.draw_arc(p,width*.75,0,TAU,42,PAPER,3.,true)

func update_tiles():
	for i in tile_buttons.size():
		var b:=tile_buttons[i]
		var bg:=Color("abe4c3" if i in puzzle.wet else "ffebbc")
		b.add_theme_stylebox_override("normal",style(bg,14,3,GOLD if i==focus_cell else INK))
		b.queue_redraw()

func turn(i:int):
	if puzzle.complete: return
	focus_cell=i
	puzzle.turn(i)
	changed()

func hint():
	focus_cell=puzzle.hint()
	changed()

func changed():
	main.effect(false,1.1+minf(.6,puzzle.wet.size()*.04))
	if not puzzle.complete:
		var rec:=outings.record(zone)
		rec.tiles=puzzle.tiles.duplicate()
		outings.save_record(zone,rec)
		update_tiles()
		return
	prize=outings.finish_map(zone,puzzle)
	if prize<0: return
	var first:bool=outings.record(zone).maps<=3
	clear()
	var p:=window("Treasure found!","star",635,534,show_area.bind(zone))
	var card:=box(p,210,102,215,205,TINT[zone],82,3,INK,4)
	picture(card,prize,18,11,179)
	card.pivot_offset=card.size*.5
	card.scale=Vector2.ONE*.25
	card.create_tween().tween_property(card,"scale",Vector2.ONE,.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	label(p,Outings.PINS[prize],20,318,595,54,37,INK,true)
	label(p,("New pin   •   " if first else "Pin already collected   •   ")+"+%d coins"%outings.reward(zone,true),20,374,595,35,22,TEAL)
	button(p,"Back to journal",145,430,345,63,show_area.bind(zone),GOLD,25,28)

