extends Control

const FONT = preload("res://art/Lilita.ttf")
const ART = preload("res://art/title.svg")
const INK := Color("183f47")
const CREAM := Color("fff8db")


func _draw():
	draw_texture_rect(ART, Rect2(Vector2.ZERO, size), false)
	word("lil", Vector2(245, 127), 132, 144, Color("ffcc55"))
	word("fishies", Vector2(320, 267), 181, 503, CREAM)


func word(text: String, baseline: Vector2, px: int, width: float, color: Color):
	# Draw each outline across the whole arch before filling the letters.
	var advances := PackedFloat32Array()
	var total := 0.0
	for letter in text:
		var advance := FONT.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		advances.append(advance)
		total += advance
	var scale_x := width / total
	for layer in [[10, 18, INK], [6, 14, Color("21797b")], [0, 12, INK], [0, 0, color]]:
		var x := -width * .5
		for i in text.length():
			var half := advances[i] * scale_x * .5
			var u := (x + half) / width
			var point := baseline + Vector2(x + half, u * u * width * .15 + layer[0])
			draw_set_transform(point, .29 * u, Vector2(scale_x, 1))
			var start := Vector2(-advances[i] * .5, 0)
			if layer[1]:
				draw_string_outline(FONT, start, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, layer[1], layer[2])
			else:
				draw_string(FONT, start, text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
			x += half * 2
	draw_set_transform(Vector2.ZERO)
