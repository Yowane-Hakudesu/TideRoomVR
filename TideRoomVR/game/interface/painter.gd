extends Control
const FONT=preload("res://font/NotoSC.ttf")
const LOGO=preload("res://art/tide.svg")
const PAPER=Color("FFF9EB")
const MILK=Color("FFFFFA")
const INK=Color("233F51")
const MUTED=Color("58717B")
const EDGE=Color("DECFAF")
const TEAL=Color("247B7C")
const DARK=Color("1A4A54")
const SOFT=Color("E4F3EB")
const SUN=Color("FFCE82")
const GOLD=Color("AD6735")
const PINK=Color("E69078")
const SEA=Color("96DCCE")
const SHADE=Color("102D40")
const RUBY=Color("B74D4D")
const NAVY=Color("294260")
const LIGHT=Color("F4EDD9")
var sea_glass=false
var boxes={}
func water_tone(c):
	if c==PAPER:return Color("CAECF8EF")
	if c==MILK:return Color("F6FDFFE6")
	if c==LIGHT:return Color("D8F3FFED")
	if c==EDGE or c==Color("E6DAC0"):return Color("92C7DF")
	if c==SOFT:return Color("C6E7F5EA")
	if c==DARK:return Color("114D70F1")
	if c==TEAL:return Color("1475A9")
	if c==INK:return Color("153C59")
	if c==MUTED:return Color("3F6078")
	if c==SEA:return Color("80F2F4")
	if c==Color("F4EFDE"):return Color("CCEAF8D7")
	if c==Color("E8ECE5"):return Color("B6D8E8C4")
	if c==Color("E3D4B0"):return Color("85C6DF")
	return c
var zones=[]
var cursor=Vector2(-90,-90)
var hovered=""
var pressed=""
var thumbs=[]
var now=0.
var focus_hint=""
signal chosen(code)
func faded(c:Color,opacity:float):return Color(c,opacity)
func box(x,y,w,h,c,r=0,border=Color.TRANSPARENT,stroke=1,shadow=0):
	if w<.1 or h<.1:return
	if sea_glass:
		c=water_tone(c)
		border=water_tone(border)
	if r==0 and border.a<.01 and shadow==0:
		draw_rect(Rect2(x,y,w,h),c)
		return
	var key=[c,roundi(r),border,int(stroke),int(shadow)]
	var style=boxes.get(key)
	if style==null:
		style=StyleBoxFlat.new()
		style.bg_color=c
		style.set_corner_radius_all(roundi(r))
		style.corner_detail=10
		if border.a>.01:
			style.border_color=border
			style.set_border_width_all(stroke)
		if shadow:
			style.shadow_color=Color(.04,.141,.195,.17)
			style.shadow_size=int(shadow)
			style.shadow_offset=Vector2(0.,shadow*.37)
		if boxes.size()<180:boxes[key]=style
	draw_style_box(style,Rect2(x,y,w,h))
func dot(x,y,r,color):
	draw_circle(Vector2(x,y),r,color,true,-1.,true)
func line(x1,y1,x2,y2,col=EDGE,weight=1.4):
	draw_line(Vector2(x1,y1),Vector2(x2,y2),col,weight,true)
func ring(x,y,r,col,thick=2.):
	draw_circle(Vector2(x,y),r,col,false,thick,true)
func width(s,px:int=22):
	return FONT.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
func fitted(s,max_w,px):
	var t=str(s)
	if width(t,px)<=max_w:return t
	while t.length()>1 and width(t+"…",px)>max_w:t=t.left(-1)
	return t+"…"
func txt(s,x,y,px:int=22,col=INK,w=-1,align=0,bold=false):
	if sea_glass:col=water_tone(col) if col not in [MILK,PAPER] else Color.WHITE
	var body=str(s)
	if w>0:body=fitted(body,w,px)
	var baseline=Vector2(roundf(x),roundf(y+FONT.get_ascent(px)-.5*(FONT.get_height(px)-px)))
	if bold:draw_string_outline(FONT,baseline,body,align,w,px,1,col)
	draw_string(FONT,baseline,body,align,w,px,col)
func mid(s,x,y,w,h,px=22,col=INK,bold=false):txt(s,x,y+(h-px)*.5-1.,px,col,w,HORIZONTAL_ALIGNMENT_CENTER,bold)
func right(s,x,y,w,px=22,col=INK):txt(s,x,y,px,col,w,HORIZONTAL_ALIGNMENT_RIGHT)
func split_lines(s,px,w,max_lines=3):
	var result=[]
	var current=""
	var sum=0.
	for chara in str(s):
		var char_width=width(chara,px)
		if sum+char_width>w or chara=="\n":
			result.append(current)
			current=""
			sum=.0
			if result.size()>=max_lines:
				result[-1]=fitted(str(result[-1])+"…",w,px)
				return result
			if chara=="\n":continue
		sum+=char_width
		current+=chara
	if not current.is_empty():result.append(current)
	return result
func para(s,x,y,w,px=21,col=INK,max_lines=3,spacing=1.48):
	for row in split_lines(s,px,w,max_lines):
		txt(row,x,y,px,col)
		y+=px*spacing
	return y
func hit(code,x,y,w,h,hint=""):
	var region=Rect2(x,y,w,h)
	zones.append([region,code,hint])
	return code==hovered
func hover_at(p):
	var found=""
	cursor=p
	focus_hint=""
	for i in range(zones.size()-1,-1,-1):
		var entry=zones[i]
		if entry[0].has_point(p):
			found=entry[1]
			focus_hint=entry[2]
			break
	if hovered!=found:hovered=found;queue_redraw()
	return found
func pick_at(p):
	var key=hover_at(p)
	if key!="":
		pressed=key
		chosen.emit(key)
		queue_redraw()
		return true
	return false
func btn(code,label,x,y,w,h,kind=0,px=21,icon="",hint=""):
	var on=hit(code,x,y,w,h,hint)
	var bg=[MILK,TEAL,SUN,SOFT,LIGHT,DARK,Color("FCE5D5"),Color.TRANSPARENT][kind]
	var color=[INK,MILK,INK,DARK,INK,MILK,RUBY,MUTED][kind]
	var border=Color("E6DAC0") if kind==0 else Color.TRANSPARENT
	if on:
		bg=[Color("E1F5EE"),Color("186965"),Color("FFE0A4"),Color("CDEAE1"),Color("F8E1B8"),TEAL,Color("FAD8C6"),Color("F2E9D0")][kind]
		border=Color("36A8A1") if kind not in [1,5,2] else SEA
	var radius=mini(19,roundi(h*.39))
	if sea_glass and kind!=7:
		bg=[Color("EFFBFFDB"),Color("096CAC"),Color("FFDB8A"),Color("9FE4F1E0"),Color("C6E9F9E3"),Color("15517B"),Color("FFDAD7"),Color.TRANSPARENT][kind]
		if on:bg=bg.lerp(Color("005989") if kind in [1,5] else Color("76DCF7"),.42)
		border=Color("23A8DC") if on else Color("FFFFFFBB") if kind not in [1,5] else Color("A1E4FF")
		box(x,y+2,w,h,bg.darkened(.094),radius,Color("61ACD04E"),1,3 if on else 1)
		box(x,y,w,h-1,bg,radius,border,2 if on else 1,0)
		line(x+radius,y+2,x+w-radius,y+2,Color("FFFFFF99"),1.52)
	else:box(x,y,w,h,bg,radius,border,2 if on else 1,3 if on else 0)
	var shift=.0
	if not icon.is_empty():
		var length=width(label,px)+px*1.48 if label!="" else 0.
		var cx=x+(w-length)*.5+(px*.51 if label!="" else .0)
		stamp(icon,cx,y+h*.5,px*.53 if label!="" else minf(14.,h*.268),color)
		if label!="":shift=px*1.42
	if label!="":mid(label,x+shift+3,y,w-shift-6,h,px,color,kind in [1,2,5])
func pill(label,x,y,c=SOFT,fg=TEAL,px=17,pad=14,h=33):
	var w=ceilf(width(label,px))+pad*2
	box(x,y,w,h,c,h*.5)
	mid(label,x,y,w,h,px,fg)
	return w
func switcher(code,active,x,y):
	var on=hit(code,x-13,y-9,94,56)
	if sea_glass:
		box(x,y+1,67,36,Color("148584") if active else Color("7BADC4"),18)
		box(x,y,67,34,Color("1FBEAA") if active else Color("9EBDD1"),17,Color("E7FFFF"),2)
	else:box(x,y,67,36,TEAL if active else Color("CCC9BE"),18,SEA if on else Color.TRANSPARENT,3)
	dot(x+(49 if active else 18),y+18,13,MILK)
func cross(x,y):
	btn("close","",x-22,y-22,44,44,4,21,"close")
func avatar(g,x,y,r,highlight=false):
	var fill=Color("F7DDBA") if g.species else Color("CEEAE7")
	dot(x,y,r,fill)
	if g.species<thumbs.size() and thumbs[g.species]:
		draw_texture_rect(thumbs[g.species],Rect2(x-r*.931,y-r*.91,r*1.862,r*1.862),false)
	else:stamp("whale",x,y,r*.687,NAVY)
	if highlight:ring(x,y,r+2,TEAL,2.6)
func pts(cx,cy,r,coords):
	var poly=PackedVector2Array()
	for i in range(0,coords.size()-1,2):poly.append(Vector2(cx+r*coords[i],cy+r*coords[i+1]))
	return poly
func path(x,y,r,color,v,weight=.155):
	var p=pts(x,y,r,v)
	var thick=maxf(1.4,weight*r)
	draw_polyline(p,color,thick,true)
	for q in [p[0],p[-1]]:dot(q.x,q.y,thick*.5,color)
func poly(x,y,r,c,coords):draw_colored_polygon(pts(x,y,r,coords),c)
func sparkle(x,y,r,c,points=4):
	var p=PackedVector2Array()
	for k in range(2*points):
		var radius=r*(1. if k%2==0 else .417)
		p.append(Vector2(x,y)+Vector2.UP.rotated(k*PI/points)*radius)
	draw_colored_polygon(p,c)
func stamp(id,x,y,r,c):
	var t=maxf(1.47,.151*r)
	match id:
		"star":sparkle(x,y,r*1.08,c,5)
		"spark":sparkle(x,y,r,c)
		"close":line(x-r*.66,y-r*.66,x+r*.66,y+r*.66,c,t);line(x-r*.66,y+r*.66,x+r*.66,y-r*.66,c,t)
		"right":path(x,y,r,c,[-.29,-.68,.39,0,-.29,.68],.196)
		"left":path(x,y,r,c,[.29,-.68,-.39,0,.29,.68],.196)
		"next":path(x,y,r,c,[-.82,0,.82,0,.23,-.59,.82,0,.23,.59],.19)
		"back":path(x,y,r,c,[.82,0,-.82,0,-.23,-.59,-.82,0,-.23,.59],.19)
		"check":path(x,y,r,c,[-.8,0,-.28,.54,.87,-.58],.223)
		"plus":line(x-r*.7,y,x+r*.7,y,c,t);line(x,y-r*.7,x,y+r*.7,c,t)
		"minus":line(x-r*.7,y,x+r*.7,y,c,t)
		"play":poly(x,y,r,c,[-.56,-.8,.83,0,-.56,.8])
		"home":
			path(x,y,r,c,[-.97,-.08,0,-.9,.97,-.08])
			path(x,y,r,c,[-.69,-.18,-.69,.81,-.22,.81,-.22,.23,.23,.23,.23,.81,.69,.81,.69,-.18])
		"friend":
			ring(x,y-.446*r,r*.421,c,t)
			path(x,y,r,c,[-.812,.848,-.764,.491,-.47,.22,0,.13,.47,.22,.764,.491,.812,.848])
		"people":
			stamp("friend",x-.283*r,y,.84*r,c)
			draw_arc(Vector2(x+.427*r,y-.392*r),.381*r,-PI*.6,PI*.46,13,c,t,true)
			path(x,y,r,c,[.54,.11,.83,.37,.94,.75])
		"face":
			ring(x,y,r*.86,c,t)
			for q in [-1,1]:dot(x+r*.301*q,y-.211*r,r*.097,c)
			draw_arc(Vector2(x,y+.017*r),r*.456,.557,PI-.557,16,c,t,true)
		"chat":
			path(x,y,r,c,[-.56,.46,-.83,.21,-.92,-.14,-.8,-.493,-.446,-.717,.0,-.79,.52,-.67,.842,-.38,.93,0,.757,.336,.39,.528,.04,.577,-.599,.909,-.56,.46])
			for q in [-1,0,1]:dot(x+.39*r*q,y-.094*r,.088*r,c)
		"heart":
			poly(x,y,r,c,[0,.871,-.76,.164,-.934,-.23,-.842,-.574,-.54,-.759,-.25,-.735,0,-.514,.25,-.735,.54,-.759,.842,-.574,.934,-.23,.76,.164])
		"pin":
			ring(x,y-r*.22,r*.63,c,t)
			path(x,y,r,c,[-.537,.15,0,.96,.537,.15])
			dot(x,y-r*.22,r*.195,c)
		"book":
			path(x,y,r,c,[0,.797,-.34,.631,-.945,.616,-.945,-.694,-.452,-.756,0,-.56,.432,-.756,.945,-.694,.945,.616,.364,.631,0,.797,0,-.56])
		"map":
			path(x,y,r,c,[-.897,-.66,-.32,-.91,.33,-.577,.942,-.821,.942,.614,.33,.893,-.32,.565,-.897,.817,-.897,-.66])
			line(x-r*.32,y-r*.71,x-r*.32,y+r*.46,c,t);line(x+r*.33,y-r*.387,x+r*.33,y+r*.81,c,t)
		"camera":
			path(x,y,r,c,[-.88,-.446,-.37,-.446,-.24,-.737,.29,-.737,.45,-.446,.93,-.446,.93,.739,-.88,.739,-.88,-.446])
			ring(x,y+.091*r,.349*r,c,t)
		"sun","settings":
			ring(x,y,.53*r,c,t)
			for k in 8:
				var q=Vector2.UP.rotated(k*.785398)
				draw_line(Vector2(x,y)+q*r*.67,Vector2(x,y)+q*r,c,t if id=="sun" else .264*r,true)
			if id=="settings":dot(x,y,.184*r,c)
		"rain","snow":
			path(x,y,r,c,[-.734,-.05,-.92,-.37,-.791,-.611,-.449,-.659,-.218,-.885,.18,-.871,.459,-.569,.729,-.501,.881,-.203,.686,.076,-.734,.076])
			for s in [-1,0,1]:
				if id=="rain":line(x+r*.535*s,y+.339*r,x+r*(.535*s-.134),y+.74*r,c,t)
				else:sparkle(x+r*.541*s,y+.565*r,.177*r,c)
		"moon":path(x,y,r,c,[.132,-.895,-.427,-.756,-.87,-.339,-.918,.165,-.543,.731,.079,.92,.692,.65,.913,.164,.339,.12,-.039,-.306,.132,-.895])
		"clock":
			ring(x,y,r*.85,c,t);path(x,y,r,c,[0,-.524,0,.0,.381,.244])
		"bubble":
			ring(x-.29*r,y+.18*r,.63*r,c,t)
			ring(x+.597*r,y-.525*r,.321*r,c,t)
			dot(x-.5*r,y-.08*r,.139*r,c)
		"ball":
			ring(x,y,r*.872,c,t)
			path(x,y,r,c,[-.818,-.216,-.242,-.063,.21,.396,.289,.756])
			path(x,y,r,c,[-.172,-.794,.167,-.394,.33,.02,.76,.318])
		"cup":
			path(x,y,r,c,[-.862,-.422,.576,-.422,.49,.38,.19,.707,-.397,.707,-.69,.453,-.862,-.422])
			draw_arc(Vector2(x+r*.572,y-.027*r),.305*r,-PI*.493,PI*.527,9,c,t,true)
			for i in [-1,1]:line(x+r*(i*.204-.092),y-.611*r,x+r*(i*.204-.042),y-.918*r,c,t)
		"leaf":
			path(x,y,r,c,[-.62,.57,-.791,.0,-.618,-.58,.125,-.723,.819,-.872,.72,.015,.432,.542,-.037,.694,-.62,.57,-.859,.841,.287,-.302])
		"wave":
			for u in [-.29,.29]:
				path(x,y+r*u,r,c,[-.94,-.06,-.642,.169,-.302,.132,0,-.138,.297,-.129,.671,.161,.98,.01])
		"whale","fish":
			path(x,y,r,c,[-.647,0,-.982,-.348,-.927,.482,-.619,.197,-.361,.445,.066,.616,.63,.496,.92,.091,.714,-.374,.196,-.559,-.205,-.424,-.647,0])
			dot(x+.51*r,y-r*.023,r*.095,c)
			if id=="whale":path(x,y,r,c,[-.096,-.68,-.32,-.93,-.123,-.812,.0,-.699,.19,-.973])
		"mic":
			box(x-r*.288,y-r*.957,r*.576,r*1.13,c,.295*r)
			draw_arc(Vector2(x,y-r*.121),r*.617,-.025,PI+.025,14,c,t,true)
			line(x,y+.52*r,x,y+.9*r,c,t)
		"volume":
			path(x,y,r,c,[-.824,-.32,-.457,-.32,.0,-.691,.0,.672,-.441,.292,-.824,.292,-.824,-.32])
			for i in [.478,.866]:draw_arc(Vector2(x,y),r*i,-.829,.829,14,c,t,true)
		"help":
			ring(x,y,r*.881,c,t)
			mid("?",x-r,y-r,2*r,1.95*r,roundi(r*1.43),c,true)
		"exit":
			path(x,y,r,c,[.07,-.831,-.736,-.831,-.736,.834,.07,.834])
			path(x,y,r,c,[-.096,.0,.935,.0,.49,-.418,.935,.0,.49,.418])
		"more":
			for k in [-1,0,1]:dot(x+.57*k*r,y,r*.154,c)
		_:sparkle(x,y,r*.86,c)

