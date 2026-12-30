extends RefCounted
## The first layer contains only frequently used destinations. A second
## blade opens beside it and never overlaps the primary hit areas.
const MAIN=[
	["page:residents","住客","people"],["page:chat","对话","chat"],
	["page:moods","表情动作","face"],["page:map","地图","map"],
	["page:house","设置","settings"],["expand","更多","more"]]
const EXTRA=[
	["page:journal","今日小屋","home"],["page:album","纪念册","book"],
	["challenge","传球挑战","ball"],["photo","拍照","camera"],["tidy","物品归位","spark"],
	["page:help","操作帮助","help"],["save","保存","check"],["quit","保存并退出","exit"]]
const PAPER=Color("F6FBFEF6")
const ICON=Color("375263")
const DEEP=Color("18394E")
const FOIL=Color("FFB646")
const WARM=Color("FFCA69")
const LINE=Color("EBFBFFED")
const OUTER=Color("152F4C5D")
const ETCH=Color("7296AA93")
const NAMES=["首页","住客","对话","表情","地图","纪念","设置","帮助"]
func _coin(p,cx,cy,r,icon,on,accent=false):
	var ink=Color("5C3D16") if on else ICON
	p.dot(cx,cy+2,r+4,OUTER)
	p.dot(cx,cy,r+3,LINE)
	p.dot(cx,cy,r,FOIL if on else PAPER if not accent else DEEP)
	p.ring(cx,cy,r-.5,Color("D58427E7") if on else ETCH,1.45)
	p.draw_arc(Vector2(cx,cy),r-4.,PI*1.02,PI*1.66,26,Color("FFFFFFC0"),1.8,true)
	p.stamp(icon,cx,cy,r*.536,Color.WHITE if accent and not on else ink)
func _strip(p,x,y,w,h,col,sel,minor=false):
	var cut=10. if minor else 13.
	var edge=PackedVector2Array([Vector2(x,y),Vector2(x+w-cut,y),Vector2(x+w,y+cut),Vector2(x+w,y+h-cut),Vector2(x+w-cut,y+h),Vector2(x,y+h)])
	var shift=Transform2D(.0,Vector2(1.6,3.8))
	p.draw_colored_polygon(shift*edge,Color("0D283741"))
	p.draw_colored_polygon(edge,col)
	edge.append(edge[0])
	p.draw_polyline(edge,Color("FFF1CA") if sel else Color("F7FFFFFF"),1.65,true)
	p.line(x+7,y+h-3,x+w-cut-3,y+h-3,Color("D6884185") if sel else Color("779FB953"),1.)
func draw_home(p):
	var desk=p.desk
	var top=166.
	var step=96.
	var x=552.
	# The spine and circles remain at fixed world positions as the player
	# moves their head or expands the second layer.
	p.line(x,91,x,732,OUTER,5.5)
	p.line(x,91,x,732,LINE,2.6)
	var header=Color("14374BDC")
	p.box(x-32,45,283,66,header,36,Color("DDF9FFCB"),2,4)
	p.draw_texture_rect(p.LOGO,Rect2(x-20,57,43,43),false)
	p.txt(p.g.nickname,x+42,65,24,Color.WHITE,95,0,true)
	p.line(x+136,64,x+136,93,Color("C0DEE94F"),1.)
	p.mid(p.fam.time_string(),x+141,45,97,66,22,Color("D6F7FF"))
	for i in MAIN.size():
		var row=MAIN[i]
		var y=top+i*step
		var active=desk.extension and i==5
		var over=p.hit(row[0],x-43,y-42,305,84)
		var on=active or over
		var w=251.+(10. if over else .0)
		_strip(p,x+4,y-31,w,62,WARM if on else PAPER,on)
		p.txt(row[1],x+64,y-15,29,DEEP if not on else Color("593515"),163,0,on)
		if i==1 and not p.app.chat.unseen.is_empty():p.dot(x+182,y,5.5,Color("EB7A39"))
		p.stamp("left" if active else "right",x+w-24,y,11.6,Color("885B2D") if on else Color("6E91A6"))
		_coin(p,x,y,37.,row[2],on)
	var close=p.hit("close",x-38,699,77,75)
	_coin(p,x,736,30.,"close",close,true)
	if desk.extension:
		if not desk.world:p.draw_set_transform(Vector2(-61.*pow(1.-desk.slide.fold,3.),.0))
		p.line(x+265,646,x+314,646,LINE,2.3)
		p.line(x+312,148,x+312,682,LINE,2.)
		for j in EXTRA.size():
			var y=147.+j*76.
			var code=EXTRA[j][0]
			var on=p.hit(code,x+284,y-34,290,69)
			var label="结束传球" if code=="challenge" and p.app.album.round_left>.0 else EXTRA[j][1]
			_strip(p,x+312,y-27,241,54,WARM if on else PAPER,on,true)
			_coin(p,x+312,y,25.5,EXTRA[j][2],on)
			p.txt(label,x+362,y-13,25,Color("A74B43") if j==7 and not on else DEEP,177,0,on)
		p.dot(x+312,646,4.8,Color.WHITE)
		if not desk.world:p.draw_set_transform(Vector2.ZERO)
func draw_nav(p):
	# A quiet vertical row takes the place of the full-height book spine.
	var page=p.page
	var active={"journal":"menu","audience":"chat","diary":"album","settings":"house","service":"house","controls":"house","calls":"house"}.get(page,page)
	p.line(112,106,112,729,OUTER,4.)
	p.line(112,106,112,729,LINE,2.)
	for i in p.TABS.size():
		var tab=p.TABS[i]
		var y=106.+i*89.
		var select=tab[0]==active
		var over=p.hit("page:"+tab[0],67,y-38,156,76)
		var on=select or over
		_strip(p,114,y-23,106,46,WARM if on else PAPER,on,true)
		_coin(p,112,y,29.,tab[2],on)
		p.mid(NAMES[i],148,y-24,61,48,21,DEEP,on)

