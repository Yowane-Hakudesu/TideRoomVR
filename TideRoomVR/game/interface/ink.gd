extends SubViewport
## One small transparent text mask, shared between both eyes. No 3D text
## depth comparison. The canvas renders once on change and then stays idle.
class Letters extends Node2D:
	const FONT=preload("res://font/NotoSC.ttf")
	var rows=[]
	var em=36
	var leading=50
	var area=Vector2.ZERO
	func _draw():
		var base=roundf((area.y-leading*(rows.size()-1)+FONT.get_ascent(em)-FONT.get_descent(em))*.5)
		for s in rows:
			var width=FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,em).x
			var at=Vector2(roundf(.5*(area.x-width)),base)
			draw_string(FONT,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,em,Color.WHITE)
			base+=leading
var letters=Letters.new()
var revisions=0
func _init():
	size=Vector2i(4,4)
	disable_3d=true
	transparent_bg=true
	gui_disable_input=true
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(letters)
func ink(rows,em,step,dims,tail=0):
	var bounds=Vector2i(ceili(dims.x),ceili(dims.y))
	if size!=bounds:size=bounds
	letters.area=Vector2(bounds)-Vector2(0,tail)
	letters.rows=rows
	letters.em=em
	letters.leading=step
	letters.queue_redraw()
	render_target_update_mode=SubViewport.UPDATE_ONCE
	revisions+=1
