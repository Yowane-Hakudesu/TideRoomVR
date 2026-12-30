extends "res://interface/painter.gd"
var compass=preload("res://interface/compass.gd").new()
const MAP=preload("res://art/map.webp")
const Floor=preload("res://house/floor_map.gd")
const TABS=[
	["menu","首页","home"],["residents","住客","people"],["chat","聊一聊","chat"],["moods","动作表情","face"],
	["map","地图","map"],["album","纪念册","book"],["house","小屋设置","settings"],["help","玩法帮助","help"]]
const FACES=[
	["Neutral","平静"],["Smile","微笑"],["Delight","欣喜"],["Happy","开心"],["Laugh","笑出声"],["Joy","欢喜"],
	["Content","满足"],["Shy","害羞"],["Love","喜欢"],["Starry","星星眼"],["Sad","伤心"],["Hurt","委屈"],
	["Cry","哭泣"],["Sob","抽泣"],["Angry","生气"],["Pout","鼓嘴"],["Awkward","尴尬"],["Surprise","惊讶"],
	["Shocked","震惊"],["Doubt","疑惑"],["Determined","认真"],["Sleepy","困了"],["Sleep","闭眼睡"],["Yawn","哈欠"],
	["Wink_L","左眨眼"],["Wink_R","右眨眼"],["Blink","眨眼"],["Listen","倾听"],["Munch","咀嚼"],["Sip","喝茶"],
	["Smug","得意"],["Fear","害怕"],["Dislike","嫌弃"],["Tongue","吐舌"],["Fury","愤怒"],["Resolve","坚定"],
	["Giggle","偷笑"],["Wonder","眼睛发亮"],["WinkPlay","俏皮眨眼"],["Wet","含泪"],["Blush","脸红"],["SmileLids","弯弯笑眼"],
	["Teeth","露齿笑"],["Sigh","叹气"],["Drowsy","打瞌睡"]]
const MIX=[
	["Lids","眼睑",[["","原表情"],["Neutral","睁眼"],["SmileLids","笑眼"],["Sleepy","半睁"],["Blink","闭眼"],["Wink_L","左眼眨"],["Wink_R","右眼眨"],["Angry","皱眼"]]],
	["Speech","嘴形",[["","原表情"],["Neutral","平静"],["SmileLip","抿嘴笑"],["Happy","开心"],["Laugh","开怀笑"],["Teeth","露齿"],["Quiver","委屈"],["Pout","气鼓鼓"],["Tongue","吐舌"],["AA","啊"],["EE","衣"],["IH","欸"],["OH","喔"],["OU","呜"]]],
	["Gaze","视线",[["","跟随"],["Look_L","向左"],["Look_R","向右"],["LookUp","向上"],["LookDown","向下"]]],
	["Eyes","瞳光",[["","原表情"],["Glint","眼睛发亮"],["Starry","星星"],["Love","爱心"]]],
	["Cheek","颊色",[["","原表情"],["Calm","淡淡"],["Warm","粉红"],["Blush","害羞"]]],
	["Tears","眼泪",[["","原表情"],["Dry","擦干"],["Wet","含泪"],["Tears","流泪"]]]
]
const MOVES=[
	["Idle","待机"],["Walk","走路"],["Run","跑步"],["Jump","蹦跳"],["Wave","挥手"],["Bow","鞠躬"],["Curtsey","提裙礼"],["Joy","雀跃"],
	["Giggle","偷笑"],["Cry","抹眼泪"],["Surprised","吃一惊"],["Angry","跺脚"],["Think","思考"],["Nod","点头"],["ShakeHead","摇头"],["TailWag","摆尾巴"],
	["EarFlap","扇耳鳍"],["Spin","转圈"],["Sleep","睡觉"],["Talk","说话"],["Cheer","欢呼"],["Wink","眨眼"],["Point","指路"],["Dance","跳舞"],
	["Pet","被摸摸"],["Snack","吃点心"],["Drink","喝茶"],["Sit","坐下"],["Read","看书"],["Listen","倾听"],["Stretch","伸懒腰"],["Play","拍球"],
	["Whisk","拌面糊"],["WashHands","搓搓手"],["WaterPlant","浇花"],["FeedFish","撒鱼食"],["ChooseBook","挑书"],["Postcard","读卡片"],
	["SeaWatch","看大海"],["HighFive","击掌"],["Cuddle","抱玩偶"],["Bubbles","吹泡泡"],["Cradle","轻摆"],["Catch","接球"]]
const HABITS=["跟着我","过来","在这里等我","自己去玩","挥挥手","转个圈","跳个舞","摇摇尾巴","动动耳朵","眨眨眼","伸懒腰","鞠躬","坐一会","去看海","给鱼喂食","去读书","喝口茶","做曲奇","先洗手再吃饭","睡觉","挑明信片","浇花","去玩球","跳一下"]
const WEATHER_ICONS=["clock","sun","rain","sun","moon","snow","wave"]
const W=1320.
const H=836.
var desk
var app
var p
var g
var fam
var page=""
var offset_x=.0
func setup(host):
	desk=host
	app=desk.app
	p=app.prefs
	fam=app.family
	size=Vector2(W,H)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
func _draw():
	zones.clear()
	if not app or not desk.opened():return
	g=fam.current()
	if not g:return
	page=desk.page
	thumbs=desk.portrait.thumbs
	sea_glass=desk.p.get("glass",true) and not desk.p.get("high_contrast",false)
	if page=="menu":
		compass.draw_home(self)
	else:
		if sea_glass:
			box(241,12,1055,812,Color("E3F2F8F5"),24,Color("F1FEFFEB"),2,9)
			line(279,132,1259,132,Color("AACBD6C8"),1.5)
		else:box(241,12,1055,812,PAPER,24,Color("FFF2C8"),2,9)
		compass.draw_nav(self)
		cross(1253,71)
		match page:
			"journal":_menu()
			"residents":_residents()
			"moods":_expressions()
			"chat":_talk()
			"audience":_audience()
			"service":_service()
			"controls":_controls()
			"calls":_calls()
			"map":_map()
			"album","diary":_album()
			"house","settings":_settings()
			"help":_help()
	if desk.confirm!="":_modal()
	if desk.note_left>.0 and desk.note!="" and desk.confirm=="":
		var w=minf(width(desk.note,21)+65,943.)
		box(765-w/2,728,w,58,Color("193E4E"),26,Color("69AFAC"),1,8)
		mid(desk.note,775-w/2,729,w-20,56,21,MILK)
func title(main,sub=""):
	txt(main,279,49,36,INK,593,0,true)
	if sub!="":txt(sub,282,101,19,MUTED,923)
func _rider():
	btn("prev","",943,38,47,48,4,21,"left")
	avatar(g,1026,62,25)
	mid(g.nickname,1061,40,81,45,23,INK,true)
	btn("next","",1155,38,47,48,4,21,"right")
func _menu():
	var h=fam.clock_hour
	var greet="夜深了" if h<5.5 or h>=21.7 else "早上好" if h<11.4 else "中午好" if h<13.55 else "下午好" if h<18.1 else "晚上好"
	title(greet+"，欢迎回家","第 "+str(fam.day)+" 天     /     "+fam.time_string()+"      ·      "+app.home.TIME_NAMES[app.home.weather]+"      ·      "+str(fam.guests.size())+" 位住客")
	btn("save","保存",1051,48,136,46,3,19,"check")
	box(278,152,554,303,SOFT,26)
	if desk.portrait.active:
		dot(418,287,107,Color("C8E8DD"))
		if not app.player.vr or desk.confirm!="":draw_texture_rect(desk.portrait.texture(),Rect2(285,157,266,266),false)
		stamp("spark",323,224,12,TEAL)
		stamp("spark",505,339,10,GOLD)
	txt("正在关注",552,184,18,MUTED)
	txt(g.nickname,551,218,39,INK,256,0,true)
	pill(g.mood(),552,278,MILK,TEAL)
	txt(g.description(),553,331,21,DARK,251)
	btn("page:chat","聊一聊",552,370,153,54,1,20,"chat")
	btn("next","",722,370,68,54,0,20,"next")
	box(852,152,414,303,DARK,26)
	txt("今天的小心愿",881,179,25,PAPER,312,0,true)
	stamp("star",1223,195,19,SUN)
	avatar(g,919,275,40)
	para(g.nickname+" "+app.album.goal(g)[0],980,237,245,22,MILK,3)
	var earned=app.album.achieved(g)
	btn("page:album","已经实现" if earned else "看看纪念册",879,362,225,58,2 if earned else 0,21,"check" if earned else "book")
	mid(str(app.album.stamps.size())+" / 12",1114,367,121,46,21,SEA)
	for i in range(3):
		var key=["page:map","challenge","page:moods"][i]
		var co=[Color("DEF0ED"),Color("FAE9C9"),Color("F5E4DF")][i]
		var icon=["pin","ball","face"][i]
		var x=278+335*i
		var over=hit(key,x,478,318,167)
		box(x,478,318,167,MILK,24,TEAL if over else EDGE,2 if over else 1,4 if over else 0)
		dot(x+46,528,27,co)
		stamp(icon,x+46,528,16,TEAL if i==0 else GOLD if i==1 else RUBY)
		txt(["找人和传送","一分钟传球" if app.album.round_left<=.0 else "结束传球","试试表情"][i],x+88,514,24,INK,196,0,true)
		stamp("right",x+287,528,11,MUTED)
		para(["去窗边、厨房或卧室，看看大家在哪儿。","和"+g.nickname+"玩接球，最好成绩 "+str(app.album.best)+" 次。","让"+g.nickname+"动动耳鳍，换个柔和的笑脸。"][i],x+27,569,263,18,MUTED,2,1.45)
	line(282,674,1263,674)
	btn("page:help","玩法说明",279,704,178,55,4,20,"help")
	btn("photo","拍张照",475,704,177,55,4,20,"camera")
	btn("tidy","物件归位",668,704,175,55,4,20,"spark")
	btn("quit","保存并退出",1055,704,209,55,6,20,"exit")
	txt("本地存档    ·    "+("双角色已就绪" if app.bank.models.size()>1 else "小蓝尚未导入")+"    ·    "+app.chat.link.label(),282,784,15,MUTED,895)
func _bar(label,val,x,y,w,color):
	txt(label,x,y,18,MUTED)
	box(x+58,y+5,w-105,11,LIGHT,6)
	if val>.01:box(x+58,y+5,(w-105)*clampf(val,.0,1.),11,color,6)
	right(str(roundi(val*100)),x+w-47,y,42,18,INK)
func _residents():
	title("小屋住客","每位住客都有自己的喜好、精力和作息。")
	txt("入住",921,56,20,MUTED)
	btn("count:-1","",991,43,45,48,4,20,"minus")
	mid(str(fam.guests.size())+" / 10",1039,43,101,48,22)
	btn("count:1","",1144,43,45,48,4,20,"plus")
	for i in range(10):
		var x=278+i%2*218
		var y=155+int(i/2.)*112
		if i>=fam.guests.size():
			var hover=hit("fill:"+str(i+1),x,y,205,100)
			box(x,y,205,100,SOFT if hover else LIGHT,19)
			stamp("plus",x+52,y+50,13,MUTED)
			txt("入住 "+str(i+1),x+79,y+39,19,MUTED)
			continue
		var pal=fam.guests[i]
		var on=hit("select:"+str(i),x,y,205,100)
		var sel=g.uid==i
		box(x,y,205,100,SOFT if sel else MILK,19,TEAL if on or sel else EDGE,2 if on or sel else 1)
		avatar(pal,x+44,y+50,33)
		txt(pal.nickname,x+87,y+23,23,INK,104,0,true)
		txt(pal.description(),x+87,y+59,16,MUTED,107)
		if app.chat.unseen.has(i):dot(x+188,y+17,5,PINK)
	btn("summon","大家过来",278,729,205,56,1,21,"people")
	btn("free","自由活动",496,729,205,56,4,21,"wave")
	box(729,155,538,631,MILK,26,EDGE)
	dot(871,292,102,SOFT)
	if not app.player.vr or desk.confirm!="":draw_texture_rect(desk.portrait.texture(),Rect2(743,158,254,254),false)
	txt(g.nickname,1001,190,32,INK,239,0,true)
	txt(g.role,1001,245,20,MUTED,239)
	pill(g.mood(),1000,289,SOFT,TEAL,18)
	txt("爱好  ·  "+g.TASK_CN.get(g.favorite,"看书"),1001,350,19,MUTED,228)
	_bar("饱腹",1.-g.hunger,757,421,221,Color("EBAB66"))
	_bar("精力",g.vigor,1010,421,232,Color("5DB393"))
	_bar("快乐",g.joy,757,464,221,Color("4DB3BD"))
	_bar("亲密",g.bond,1010,464,232,Color("E68C83"))
	line(755,513,1240,513)
	txt("身高",757,547,20,MUTED)
	btn("height:-1","",822,534,48,49,4,21,"minus")
	mid(str(roundi(g.height*100))+" cm",879,534,103,49,21)
	btn("height:1","",987,534,48,49,4,21,"plus")
	for i in range(3):btn("size:"+str(i),["小","中","大"][i],1060+i*63,534,54,49,3,19)
	txt("外形",757,616,20,MUTED)
	btn("form:0","鲸汐",823,600,186,54,1 if g.species==0 else 4,20)
	btn("form:1","小蓝" if app.bank.models.size()>1 else "导入小蓝",1022,600,210,54,1 if g.species==1 else 4,20)
	txt("昵称、心情和记忆跟随住客。",759,673,16,MUTED,467)
	btn("page:chat","对话",755,713,146,51,1,20,"chat")
	btn("find","去找她",914,713,149,51,3,20,"pin")
	btn("call","叫过来",1076,713,160,51,2,20,"heart")

func _expressions():
	title("表情与动作","点击预览，转动小伙伴看看头发、裙摆和尾鳍。")
	_rider()
	var mode=desk.mood_tab
	var face=mode==0
	var pose=mode==1
	box(276,156,395,542,SOFT,24)
	dot(473,374,162,Color("CEE9DC"))
	for a in [[318,267,12],[578,201,9],[615,454,16],[345,517,7]]:
		sparkle(a[0],a[1],a[2],Color("EDB765"))
	if not app.player.vr or desk.confirm!="":draw_texture_rect(desk.portrait.texture(),Rect2(291,171,365,365),false)
	var options=FACES if face else MOVES if pose else HABITS
	var index=clampi(desk.mood_id,0,options.size()-1)
	var title_now=g.actor.native_faces.LABELS[desk.original_id] if mode==3 and g.species else FACES[desk.mix_base][1]+" · 细调" if mode==3 else options[index][1] if face or pose else options[index]
	mid(title_now,296,553,355,48,26,INK,true)
	btn("rotate:-1","",329,621,65,53,0,21,"left")
	btn("spin","停止" if desk.portrait.spinning else "转一圈",406,621,135,53,1,20)
	btn("rotate:1","",552,621,65,53,0,21,"right")
	var tabs=["表情  "+str(FACES.size()),"动作  "+str(MOVES.size()),"日常指令","表情细调"] if g.species==0 else ["表情  "+str(FACES.size()),"动作  "+str(MOVES.size()),"日常指令","原生通道"]
	var tabw=576/tabs.size()
	for i in range(tabs.size()):
		btn("moodtab:"+str(i),tabs[i],697+i*tabw,156,tabw-11,56,1 if mode==i else 4,20)
	if mode==3 and g.species:
		var native=g.actor.native_faces
		var order=desk.original_faves.duplicate()
		for k in native.SHAPES.size():
			if k not in order:order.append(k)
		for j in order.size():
			var k=order[j]
			var star="★ " if k in desk.original_faves else ""
			btn("native:"+str(k),star+native.LABELS[k],697+j%3*192,228+int(j/3.)*56,182,49,1 if desk.original_id==k else 0,19)
		btn("favorite","取消收藏" if desk.original_id in desk.original_faves else "收藏当前",1082,508,181,49,2,18)
		var hat=native.SHAPES[desk.original_id]=="TiePen"
		if not hat:
			txt("强度",702,594,20,INK,94,0,true)
			for k in 3:
				btn("native_power:"+str(k),["轻","中","完整"][k],796+k*156,579,145,49,1 if absf(desk.original_weight-[.333,.667,1.][k])<.01 else 4,19)
		else:txt("铁盆可以单独戴上，切换表情时仍会保留。",701,590,19,TEAL,559)
		txt("播放时只影响"+g.nickname+"，说话时优先显示口型。",700,661,18,MUTED,539)
		txt("原模型内置 16 种面部变化和 1 件头饰。",281,748,18,MUTED,532)
		btn("native_clear","复位",813,722,132,62,4,20)
		btn("native_play",("摘下铁盆" if native.on else "戴上铁盆") if hat else "播放给我看",962,722,299,62,1,21,"play")
		return
	if mode==3:
		for j in MIX.size():
			var y=230+65*j
			var a=MIX[j]
			var b=desk.mix_ids[j]
			box(698,y,565,58,SOFT,16)
			txt(a[1],718,y+17,21,INK,114,0,true)
			btn("mixback:"+str(j),"",873,y+4,63,50,4,20,"left")
			btn("mixnext:"+str(j),a[2][b][1],946,y+4,228,50,2 if b else 0,20)
			btn("mixnext:"+str(j),"",1184,y+4,63,50,4,20,"right")
		txt("选择基础表情后可分开调整。",704,655,19,MUTED,407)
		btn("mixreset","还原",1133,639,130,52,4,20)
		txt("说话时会自动切换口型，结束后恢复。",279,747,20,MUTED,625)
		btn("mixapply","让"+g.nickname+"试试",911,725,352,62,1,22,"play")
		return
	var num=16 if mode==1 else 15 if face else 12
	var cols=4 if pose else 3
	var w=143 if pose else 192
	var h=99 if pose or mode==2 else 80
	var start_at=desk.mood_group*num
	for n in range(num):
		var k=n+start_at
		if k>=options.size():break
		var label=options[k][1] if mode<=1 else options[k]
		var active=desk.mood_id==k
		var x=697+n%cols*w
		var y=237+int(n/float(cols))*h
		btn("mood:"+str(k),label,x,y,w-11,h-13,2 if active else 0,20 if mode!=2 else 19)
	btn("flipm:-1","上一页",698,646,138,52,4,20,"left")
	btn("flipm:1","下一页",1120,646,143,52,4,20,"right")
	mid(str(desk.mood_group+1)+"    /    "+str(ceili(options.size()/float(num))),848,646,258,52,20,MUTED)
	var hint="所选表情会在小屋里保留几秒。" if face else "动作演示使用骨骼动画，会在原地播放。" if pose else "住客会自己走到对应位置执行。"
	txt(hint,279,747,20,MUTED,625)
	btn("apply","让"+g.nickname+("做这个表情" if face else "做这个动作" if pose else "去试试"),911,725,352,62,1,22,"play")
func _input_box(x,y,w,h):
	var main=desk.draft
	box(x,y,w,h,MILK,17,TEAL if desk.keyboard or desk.focused() else EDGE,2)
	hit("compose",x,y,w,h)
	if main=="" and desk.keys.letters=="" and not desk.focused():txt("和"+g.nickname+"说句话…",x+20,y+(h-20)*.5,20,MUTED,w-41)
	elif not desk.field.visible:
		var line0=main+desk.keys.letters
		while width(line0,21)>w-50:line0=line0.substr(1)
		txt(line0,x+20,y+(h-22)*.5,21,INK,w-30)
		var xc=x+21+width(line0,21)
		line(xc,y+16,xc,y+h-16,TEAL,2)
func _audience():
	var a=app.chat.audience
	title("说给谁听","直接喊名字会优先点名。“除了大肥鱼，大家都过来”也能听懂。")
	_rider()
	for i in 4:
		btn("scope:"+str(i),["自动识别","只和"+g.nickname,"指定多人","全体住客"][i],281+249*i,158,232,62,1 if i==a.mode else 4,20)
	var legend=["当前跟你说话的是"+g.nickname+"。说“大家”可临时召集所有人。","用右上角的箭头切换。说话时也可以直接叫其他人的名字。","选择这一组的住客，点一次加入，再点一次移出。","全体均可收到，包括正在阅读、背对你和视野之外的住客。"][a.mode]
	txt(legend,288,253,20,MUTED,950)
	for i in 10:
		var x=284+i%5*196
		var y=311+floori(i/5.)*148
		if i>=fam.guests.size():
			box(x,y,178,130,Color("E8ECE5"),22)
			mid("空位",x,y,178,130,19,MUTED)
			continue
		var pal=fam.guests[i]
		var chosen=i in a.selected if a.mode==2 else a.mode==3 or i==g.uid
		var on=hit("listener:"+str(i),x,y,178,130)
		box(x,y,178,130,TEAL if chosen else SOFT if on else MILK,22,SUN if on else Color.TRANSPARENT,2)
		avatar(pal,x+89,y+48,33)
		mid(pal.nickname,x+4,y+84,170,36,21,MILK if chosen else INK)
		if chosen:dot(x+154,y+23,5.5,SUN)
	box(283,629,964,76,LIGHT,19)
	var n=a.selected_names(fam) if a.mode==2 else a.label(fam)
	txt(n if n!="" else "点头像选择接收人",309,655,21,TEAL,912)
	btn("page:chat","回到聊天",1038,736,204,60,1,22,"back")
	txt("多人指令由一位伙伴答话，个人聊天记录各自保留。",286,757,18,MUTED,690)
func _talk():
	var a=app.chat.audience
	var broad=(a.mode in [2,3] and a.last_ids.is_empty()) or a.last_ids.size()>1
	title("和大家聊一聊" if broad else "和"+g.nickname+"聊一聊")
	btn("page:audience","对象 · "+a.label(fam),666,39,253,48,4,19)
	_rider()
	var keyboard=desk.keyboard
	var waiting=app.chat.link.sending and app.chat.link.ticket.get("g")!=null and app.chat.link.ticket.g.get_ref()==g
	var mode="正在想…" if waiting else app.chat.link.label()
	txt(g.description()+"    /    "+g.mood()+"    ·    "+mode+("    ·    只在本次游玩中显示记录" if not keyboard else ""),282,103,18,MUTED,920)
	var panel_h=134 if keyboard else 411
	var max_y=146+panel_h
	box(278,146,988,panel_h,Color("F4EFDE"),22)
	var at=max_y-11
	var source=a.history if broad else g.talk_log
	if source.is_empty():
		avatar(g,336,209,37)
		box(390,177,555,65,MILK,19)
		txt("我在呢。可以直接和我说“先洗手，再吃饭”。",414,199,21,INK,515)
		if not keyboard:
			line(309,282,1233,282,EDGE)
			txt("试试这样的说法",308,318,20,MUTED)
			for i in range(3):
				var s=["叫我小雨","你喜欢做什么？","大家一起来跳舞"][i]
				btn("prompt:"+s,s,308+i*309,375,290,66,0,21)
			txt("可以叫名字、多人点名，或说“除了小蓝，大家来我这里”。",309,490,19,MUTED)
	else:
		for i in range(source.size()-1-desk.scroll,-1,-1):
			var msg=source[i]
			var rows=split_lines(msg.text,21,686,3)
			var span=rows.size()*31+17
			if at-span<151:break
			at-=span
			var len0=50.
			for text_line in rows:len0=maxf(len0,width(text_line,21))
			var w=len0+48
			var x=(1190-w) if msg.mine else 373
			if not msg.mine:avatar(fam.guests[msg.id] if broad and msg.get("id",999)<fam.guests.size() else g,329,at+span*.5,24)
			box(x,at,w,span,TEAL if msg.mine else MILK,17)
			for j in range(rows.size()):txt(rows[j],x+24,at+13+31*j,21,MILK if msg.mine else INK)
			at-=10
		if source.size()>3:
			btn("older","上",1201,157,49,47,0,18)
			btn("newer","下",1201,max_y-58,49,47,0,18)
	if not keyboard:
		txt("常用短句",280,587,20,MUTED)
		right(str(desk.quick_group+1)+" / 3",1079,587,79,17,MUTED)
		btn("quickflip","换一组",1167,574,99,43,3,18)
		for i in range(8):
			var id=desk.quick_group*8+i
			btn("quick:"+str(id),app.chat.QUICK[id],279+i%4*249,623+int(i/4.)*53,237,46,0,19)
	var y=294 if keyboard else 740
	btn("togglekeys","收起" if keyboard else "拼音",278,y,99,61,4,20)
	_input_box(389,y,585,61)
	var mic=app.voice and app.voice.recording
	btn("mic","松开" if mic else "语音",987,y,123,61,2 if mic else 3,20,"mic")
	btn("send","发送",1124,y,141,61,1,21,"next")
	if keyboard:_keyboard()
func _keyboard():
	var kb=desk.keys
	if kb.letters!="":
		pill(kb.letters.left(14),282,374,LIGHT,GOLD,17)
		var start=kb.index*kb.n
		for i in range(kb.n):
			var k=start+i
			if k>=kb.picks.size():break
			btn("pick:"+str(i),kb.picks[k][0],459+i*111,365,105,51,3 if i==0 else 0,18)
		btn("keypage:-1","",1136,365,56,51,4,18,"left")
		btn("keypage:1","",1202,365,58,51,4,18,"right")
	else:
		txt("中文全拼或首字母    ·    guolai   过来      /      gzw   跟着我" if not kb.latin else "英文键盘",282,380,20,MUTED,937)
	for row in range(3):
		var chars=["qwertyuiop","asdfghjkl","zxcvbnm"][row]
		var x=280+row*48
		if row==2:x=420
		var y=430+row*91
		for i in range(chars.length()):
			btn("letter:"+chars[i],chars[i].to_upper(),x+i*99,y,92,81,0,30)
	btn("english","英" if not kb.latin else "中",278,612,132,81,3,24)
	btn("erase","退格",1120,612,145,81,4,21,"back")
	btn("wipe","清空",278,705,143,82,4,21)
	btn("letter:，","，",431,705,83,82,0,26)
	btn("space","空格  /  选词",524,705,415,82,3,23)
	btn("letter:？","？",949,705,91,82,0,24)
	btn("letter:！","！",1051,705,92,82,0,24)
	btn("letter:。","。",1152,705,113,82,0,23)
func _map():
	title("小屋地图","点选地图头像找人，或直接去右侧的地点。")
	var box2=Rect2(322,263,632,474)
	box(282,150,712,596,MILK,16,EDGE,1,4)
	box(289,157,698,130,Color("86CECE"),12)
	box(359,182,558,115,Color("CF905E"),8)
	for i in range(7):draw_line(Vector2(368,192+i*12),Vector2(910,192+i*12),Color("E8AB76"),2.)
	for i in range(10):dot(364+i*61,185,4,Color("8A5D45"))
	stamp("sun",324,210,18,MILK)
	stamp("star",546,186,9,SUN)
	draw_texture_rect(MAP,box2,false)
	var ratio=box2.size.x/14.4
	var center=box2.get_center()
	for a in fam.guests:
		var pt=Floor.flat(a.position)*ratio+center
		var selected=hit("visitguest:"+str(a.uid),pt.x-22,pt.y-22,44,44,a.nickname+"  ·  "+a.description())
		dot(pt.x,pt.y,22.,SUN if g==a or selected else DARK)
		avatar(a,pt.x,pt.y,19.)
		if a==g or selected:
			var x=clampf(pt.x-42,281,913)
			var above=pt.y-56 if pt.y>209 else pt.y+26
			box(x,above,84,29,DARK,10)
			mid(a.nickname,x,above,84,29,16,MILK)
	var eye=Floor.flat(app.player.eye())*ratio+center
	var v=app.player.heading()
	var tangent=Vector2(-v.y,v.x)
	draw_colored_polygon(PackedVector2Array([eye+v*24,eye-v*7+tangent*12,eye-v*5-tangent*12]),MILK)
	dot(eye.x,eye.y,10,MILK)
	dot(eye.x,eye.y,7,TEAL)
	for i in app.player.VIEWPOINTS.size():
		btn("place:"+str(i),app.player.VIEWPOINTS[i][0],1038,158+i*74,228,64,1 if i==7 else 0,22,["home","sun","cup","book","fish","moon","pin","star"][i])
	stamp("pin",295,777,12,TEAL)
	txt("当前位置",322,768,18,TEAL)
	txt(focus_hint if focus_hint!="" else g.nickname+" 正在"+g.description(),456,768,18,MUTED,547)

func _album():
	var a=app.album
	var journal=page=="diary"
	title("小屋日记" if journal else "潮汐纪念册","这些小事，会留在我们一起生活的日子里。" if journal else "已点亮 "+str(a.stamps.size())+" / 12 枚纪念章    ·    今天实现了 "+str(a.wishes.size())+" 个小心愿")
	btn("page:album","纪念章",875,44,143,51,4 if journal else 1,20,"star")
	btn("page:diary","日记",1030,44,149,51,1 if journal else 4,20,"book")
	if journal:
		box(278,155,988,547,MILK,22,EDGE)
		if fam.history.is_empty():
			mid("和住客打个招呼，留下第一段回忆。",278,310,988,160,25,MUTED)
		var start=fam.history.size()-1-desk.diary_page*8
		for j in range(8):
			if start-j<0:break
			var entry=fam.history[start-j]
			var y=172+j*65
			var tint=TEAL if j%2==0 else GOLD
			pill("第 "+str(int(entry.day))+" 天",308,y+8,SOFT if j%2==0 else LIGHT,tint,16)
			txt(entry.time,456,y+15,20,MUTED,94)
			txt(entry.guest,580,y+13,21,tint,121,0,true)
			txt(entry.event,732,y+13,21,INK,508)
			if j<7:line(307,y+56,1237,y+56,LIGHT,2)
		btn("diarynew","上一页",282,725,168,56,4,20,"left")
		btn("diaryold","下一页",1096,725,168,56,4,20,"right")
		mid(str(desk.diary_page+1)+"   /   "+str(maxi(1,ceili(fam.history.size()/8.))),669,725,207,56,21)
		return
	for i in range(a.STAMPS.size()):
		var spec=a.STAMPS[i]
		var earned=a.stamps.has(spec[0])
		var x=278+i%4*249
		var y=155+int(i/4.)*165
		var on=hit("stamp:"+str(i),x,y,237,153)
		var sel=desk.stamp_id==i
		box(x,y,237,153,MILK if not earned else SOFT,21,TEAL if sel or on else EDGE,2 if sel or on else 1)
		var col=TEAL if earned else MUTED
		dot(x+118,y+49,31,Color("FFE6B4") if earned else LIGHT)
		stamp(spec[4],x+118,y+49,20,col)
		mid(spec[1],x+4,y+87,229,29,21,INK,true)
		mid("第 "+str(int(a.stamps[spec[0]].day))+" 天" if earned else "未点亮",x+7,y+117,223,25,16,col)
		if earned:stamp("check",x+207,y+29,11,TEAL)
	var spec=a.STAMPS[desk.stamp_id]
	var done=a.stamps.has(spec[0])
	box(278,661,988,122,DARK,21)
	stamp(spec[4],331,721,25,SUN)
	txt(spec[1],388,681,24,PAPER,347,0,true)
	txt(spec[3] if done else spec[2],388,733,20,SEA,818)
	if done:
		var record=a.stamps[spec[0]]
		right(record.name+"   ·   第 "+str(int(record.day))+" 天     "+record.time,791,683,426,19,SUN)
func _calls():
	title("鲸语小剧场","两位伙伴共用原声，分别按情绪回应。叫声结束后，气泡会再停留一会儿。")
	btn("page:house","返回设置",1011,41,183,51,4,19,"back")
	var a=app.reader
	var bank=a.bank
	var role=desk.sound_role
	for i in 2:
		var title_text=bank.ROLES[i]+"    "+str(bank.rows[i].size())+" / 12"
		btn("sound_role:"+str(i),title_text,282+i*256,148,242,58,1 if i==role else 4,21)
	_setting_switch("角色叫声","narrate",990,160,148)
	for n in 12:
		var x=282+n%4*244
		var y=234+int(n/4.)*138
		var present=bank.rows[role].has(n)
		var is_playing=a.preview and a.data and a.data[3]==n and a.data[4]==role
		var selected=hit("listen:"+str(n),x,y,231,122)
		box(x,y,231,122,SUN if is_playing else MILK if present else SOFT,21,TEAL if selected else EDGE,2)
		txt("%02d"%(n+1),x+19,y+19,16,MUTED,45)
		txt(bank.NAMES[n],x+64,y+15,22,DARK,113,0,true)
		if present:
			stamp("play",x+195,y+30,14,TEAL)
			var sample=bank.rows[role][n][0]
			var env=sample[1]
			var length=sample[0].get_length()
			for k in 28:
				var maximum=0
				for u in range(floori(k*env.size()/28.),ceili((k+1)*env.size()/28.)):maximum=maxi(maximum,env[mini(u,env.size()-1)])
				var ht=3.+maximum*31./255.
				box(x+19+k*4.9,y+81-ht*.5,3.3,ht,TEAL if not is_playing or k*length/28.<a.last_position else MUTED,1.4)
			txt("%.1f s"%length,x+161,y+70,17,INK,64)
		else:txt("等待录音",x+64,y+70,17,MUTED,150)
	box(281,662,969,110,MILK,21)
	txt("叫声随情绪变化。轻触时保留安静，靠近可以听出声音的方向。",305,690,19,INK,730)
	txt("接触回应频率可以在声音与触摸里单独设置。",305,723,17,MUTED,710)
	btn("sound_refresh","重新读取",1040,690,185,54,4,20)
func _controls():
	title("手势与互动","在身前留出活动空间。轻推或轻收手腕即可。")
	btn("page:house","返回设置",1011,41,183,51,4,19,"back")
	var options=[
		["swipe","两指呼出","手柄朝上，稍停后向下划。面板前向上划可收起。"],
		["gravity","重力手套","指向小物件，握住侧键，向回收手约 8 厘米。"],
		["outline","选中描边","青色表示选中，金色表示锁定。松开握把可取消。"],
		["attacks","拳击与挥掌","握把和扳机一起按住出拳。空手可挥掌，收手后可再击。"],
		["sleeves","显示手臂","从头显与手柄位置估算手肘。关闭后只显示手和袖口。"],
		["glass","雾蓝面板","关闭后改用暖色底板。"],
		["menu_motion","菜单动画","打开或切换页面时轻轻滑入。关闭后面板直接出现。"]]
	for i in options.size():
		var y=151+i*90
		var row=options[i]
		box(281,y,971,79,MILK,17)
		txt(row[1],305,y+27,23,DARK,159,0,true)
		txt(row[2],482,y+30,19,MUTED,657)
		switcher("pref:"+row[0],desk.p.get(row[0],true),1154,y+22)
func _service():
	var e=desk.service_form
	title("填写对话服务","兼容 Chat Completions。仅本次游玩生效，应用后不会自动联网。")
	btn("page:house","返回设置",1037,38,157,53,4,20,"back")
	var hints=["https://服务域名/v1/chat/completions","输入服务中的模型 ID，区分大小写","可选，按服务要求填写"]
	for i in 3:
		var y=147+i*61
		var chosen=e.index==i
		var on=hit("api:edit:"+str(i),283,y,967,54)
		box(283,y,967,54,MILK if not chosen else SOFT,14,TEAL if chosen else SUN if on else EDGE,2 if chosen else 1)
		txt(["完整地址","模型名","密钥"][i],303,y+15,20,TEAL if chosen else DARK,138,0,true)
		var val=e.value(i)
		if val=="":txt(hints[i],449,y+16,18,MUTED,761)
		else:
			var start=0
			while width(val.substr(start),19)>739 and start<val.length():start+=1
			var shown=("…" if start>0 else "")+val.substr(start)
			txt(shown,449,y+15,19,INK,770)
			if chosen:line(457+width(shown,19),y+12,457+width(shown,19),y+41,TEAL,2)
	for i in 5:
		var key=["url","local","path","paste","blank"][i]
		btn("api:"+key,["HTTPS 起始","本机 / USB","补全接口路径","粘贴到本栏","清空本栏"][i],284+i*196,342,181,48,3 if i==1 else 4,18)
	var rows=e.SPECIAL if e.symbols else e.ROWS
	for y in 4:
		var tokens=rows[y].to_upper() if e.capital else rows[y]
		for x in tokens.length():
			var key=tokens.substr(x,1)
			var code=str(key.unicode_at(0))
			btn("api:char:"+code, key,282+x*81,407+y*55,74,49,0,21)
	btn("api:caps","小写" if e.capital else "大写",282,633,170,49,1 if e.capital else 4,19)
	btn("api:symbols","字母" if e.symbols else "更多符号",463,633,172,49,4,19)
	btn("api:undo","退一格",647,633,173,49,4,19)
	btn("api:edit:"+str((e.index+1)%3),"下一栏",831,633,180,49,3,19)
	btn("applyapi","应用本次",1023,633,224,49,1,20)
	if e.warning!="":para(e.warning,288,720,948,19,RUBY,3,1.4)
	else:
		txt("本机模型用 USB 回环映射到电脑。需要持久配置时，可使用随附的电脑助手。",288,711,18,MUTED,951)
		txt("修改地址将清除旧密钥。请在可信设备上输入，录屏或投屏时请先暂停。",288,755,18,TEAL,946)
func _settings():
	title("小屋设置","调整天气、时间和舒适度。偏好会保存在此设备。")
	btn("page:controls","手势与互动",962,40,225,54,1,20,"settings")
	var tab=desk.settings_tab
	if tab==2:btn("page:calls","试听叫声",778,40,171,54,4,20,"play")
	for i in range(5):btn("option:"+str(i),["窗外与时间","移动与显示","声音与触摸","模型与对话","双手校准"][i],278+i*199,150,190,56,1 if tab==i else 4,21)
	box(278,223,988,567,MILK,24,EDGE)
	match tab:
		0:
			txt("窗外的天气",309,252,23,INK,362,0,true)
			for i in range(7):
				var x=311+i*134
				var on=hit("weather:"+str(i),x,298,119,102)
				var chosen0=app.home.weather==i
				box(x,298,119,102,SUN if chosen0 else SOFT,19,TEAL if on else Color.TRANSPARENT,2)
				stamp(WEATHER_ICONS[i],x+59,333,17,DARK if chosen0 else TEAL)
				mid(app.home.TIME_NAMES[i],x+5,359,109,33,20,DARK)
			txt("现在是 "+fam.time_string(),310,440,22,INK,360,0,true)
			for i in range(6):
				btn("time:"+str(i),["清晨","早餐","午后","傍晚","晚饭","入睡"][i],310+i*157,483,141,58,4,20)
			txt("时间流速",310,583,21,MUTED)
			for i in range(5):
				var scale0=[0.,.25,1.,3.,8.][i]
				btn("rate:"+str(i),["固定","× 0.25","× 1","× 3","× 8"][i],485+i*150,567,139,55,1 if is_equal_approx(fam.timescale,scale0) else 4,20)
			line(309,648,1232,648)
			txt("屋内暖灯",311,682,22,INK)
			switcher("lamp",app.home.lights,476,676)
			txt("自由交谈",672,682,22,INK)
			switcher("pref:auto_chat",p.auto_chat,826,676)
			txt("显示名字",963,682,22,INK)
			switcher("pref:names",p.names,1154,676)
			txt("固定时间时，住客依然可以活动。",310,742,18,MUTED)
		1:
			_line("画质",263)
			for i in range(3):btn("detail:"+str(i),["轻量","均衡","精细"][i],593+i*213,245,199,55,1 if p.level==i else 4)
			_choose("行走速度","speed",351,["悠闲","适中","轻快"],[.95,1.39,2.03])
			_choose("转向方式","step",435,["15°","30°","45°","平滑"],[15.,30.,45.,.0])
			if app.player.vr:_choose("手册大小","vr_panel",519,["小","标准","大"],[1.192,1.,.839])
			else:_choose("桌面视线高度","height",519,["低","默认","高"],[1.02,1.27,1.61])
			_choose("VR 视线偏移","boost",603,["降低","原位","坐姿","矮座"],[-.22,.0,.27,.47])
			_setting_switch("摇杆行走","move",310,696)
			_setting_switch("时钟","show_clock",647,696)
			_setting_switch("操作提示","tips",972,696)
			txt("关闭摇杆行走后仍可以传送。实机高画质更耗资源。",310,750,17,MUTED)
		2:
			for i in range(3):
				var key=["ambient","effects","vibration"][i]
				var val=p[key]
				var y=268+85*i
				_line(["海浪与雨","互动与叫声","手柄震动"][i],y)
				btn("decr:"+key,"",592,y-15,58,50,4,21,"minus")
				box(685,y+4,342,13,LIGHT,7)
				if val>.005:box(685,y+4,342*val,13,TEAL,7)
				hit("slider:"+key,680,y-7,352,38)
				right(str(roundi(val*100))+"%",1053,y,87,21,INK)
				btn("incr:"+key,"",1163,y-15,58,50,4,21,"plus")
			_setting_switch("全局静音","muted",310,528)
			_setting_switch("手部接触","touch",645,528)
			_setting_switch("对白气泡","talk",974,528)
			line(311,578,1230,578)
			_setting_switch("松开发送","voice_send",310,624)
			_setting_switch("角色叫声","narrate",645,624)
			_setting_switch("互动特效","particles",974,624)
			var info=app.voice.status_label() if app.voice else "按住说话"
			_choose("接触时回应","touch_voice",689,["安静","偶尔","活跃"],[0,1,2])
			txt(info+"     ·     按住左 X 或 V 说话。安静模式保留表情和触觉反馈。",312,747,17,TEAL,907)
		3:
			var ready0=app.bank.models.size()>1
			txt("本地模型",311,260,24,INK,362,0,true)
			txt("鲸汐   ·   小蓝" if ready0 else "鲸汐已就绪，小蓝等待导入",311,305,22,TEAL)
			txt("小蓝模型作者  木子恶魔 / MZEM    ·    仅限个人非商用，不随游戏分发",311,348,18,MUTED,882)
			btn("import","已导入" if ready0 else "导入小蓝",1003,263,215,56,3 if ready0 else 2,21,"friend")
			line(312,398,1231,398)
			txt("可选对话服务",310,442,23,INK,380,0,true)
			var service=app.chat.link
			pill(service.label(),470,435,SOFT,TEAL,17)
			btn("page:service","填写服务",660,420,159,56,1,20)
			btn("reloadapi","重新读取",838,420,185,56,4,20)
			btn("abortapi" if service.sending else "probeapi","取消请求" if service.sending else "测试连接",1040,420,188,56,2 if service.ready_for_chat else 4,20)
			_setting_switch("联网对话","link",310,531)
			_setting_switch("自主日常和反应","auto",808,531,341)
			box(305,588,927,99,SOFT,18)
			var location=service.service_host().left(38)+"    ·    "+service.model.left(35) if service.ready_for_chat else "兼容服务  /  本机模型  /  电脑助手"
			txt(location,327,604,18,INK,884,0,true)
			txt(service.diagnostic(),327,644,19,RUBY if service.last_error!="" else TEAL,881)
			para("填写只在本次游玩生效。重新读取会恢复电脑配置并关闭联网。开启后仅发送对话文字、上下文和角色状态，语音留在设备上。",312,706,704,18,MUTED,3,1.45)
			btn("clearapi","清空本次",1043,707,181,51,4,18)
		4:
			var m=app.player.mount
			var hand=desk.cal_hand
			for i in 2:btn("wrist:"+str(i),"左手" if i==0 else "右手",309+i*147,246,137,52,1 if i==hand else 4,21)
			if app.player.vr:_setting_switch("近距点按","near_book",623,259,115)
			btn("align",("准备   "+str(ceili(desk.countdown))) if desk.countdown>0. else "3 秒后对齐",846,246,211,52,2,21)
			btn("wristreset","恢复默认",1073,246,153,52,4,20)
			txt("选好手，点击对齐。头看正前方，握住手柄，拇指朝上，食指水平向前，停稳至倒计时结束。",310,321,18,INK,927)
			line(311,367,1232,367)
			for j in 6:
				var col=0 if j<3 else 1
				var x=311+col*468
				var y=396+95*(j%3)
				var value=roundi(p[m.key(hand,j)])
				txt(m.TITLES[j],x,y+15,21,INK,147)
				btn("wminus:"+str(j),"",x+148,y,62,56,4,20,"minus")
				mid(("+" if value>0 else "")+str(value)+("°" if j<3 else " mm"),x+209,y,146,56,22,TEAL,true)
				btn("wplus:"+str(j),"",x+352,y,62,56,4,20,"plus")
			line(311,684,1232,684)
			txt("自动对齐只调整角度。点加减可分别微调各 2° 或 2 毫米。两只手的设置分开保存。",311,704,18,MUTED,923)
			if app.player.vr:_hand_input()
			else:txt("扳机控制食指，握把控制后三指，轻触摇杆或面键可移动拇指。",311,744,18,TEAL,919)
func _hand_input():
	var m=desk.sensors()
	box(310,736,922,54,LIGHT,16)
	if not m[0]:
		mid(("右手" if m[5] else "左手")+"手柄未跟踪，抬起并稍微移动一下。",310,736,922,54,20,MUTED)
		return
	dot(336,763,7,TEAL)
	txt(("右手" if m[5] else "左手")+"  ·  已跟踪",354,748,20,TEAL,163)
	var pad="拇指   "+(m[4] if m[4]!="" else "悬空")
	box(509,743,179,40,TEAL if m[4]!="" else MILK,13)
	mid(pad,509,743,179,40,19,MILK if m[4]!="" else MUTED)
	for j in 2:
		var x=710+255*j
		var v=m[2+j]
		var text=str(v)+" %"
		var color=TEAL if v>0 else MUTED
		if j==0 and m[1] and v<2:text="轻触";color=GOLD
		txt("扳机" if j==0 else "握把",x,748,20,INK,62)
		box(x+59,758,94,10,MILK,5)
		if v>0 or color==GOLD:box(x+59,758,maxf(8.,94.*v/100.),10,color,5)
		mid(text,x+158,740,79,46,19,color,true)
func _line(label,y):txt(label,311,y,21,INK)
func _setting_switch(label,key,x,y,offset=169):
	txt(label,x,y,20,INK,offset-3)
	var state=app.chat.link.enabled if key=="link" else app.chat.link.autonomous if key=="auto" else p.get(key,false)
	switcher("pref:"+key,state,x+offset,y-8)
func _choose(label,key,y,options,values):
	_line(label,y)
	var w=640./options.size()
	for i in range(options.size()):
		var active=absf(p[key]-values[i])<.01
		if key=="step" and p.smooth:active=i==3
		btn("choose:"+key+":"+str(i),options[i],593+i*w,y-16,w-13,54,1 if active else 4,20)

func _help():
	title("在小屋里","用手柄、键盘或鼠标陪她们生活。")
	for i in range(3):btn("help:"+str(i),["VR 手柄","键盘与鼠标","日常玩法"][i],279+i*333,151,321,54,1 if desk.help_tab==i else 4,21)
	var rows=[
		[["左摇杆","平移。右摇杆左右转向，向前推再松开传送。"],["扳机","按手册按钮、触碰附近家具或使用手上的物件。"],["握把","贴近腰侧握住托抱，捏住发梢可轻拨。"],["伸手靠近","沿头顶慢慢滑动才是抚摸，停着或擦过只会轻微回应。"],["右 A  /  右 B","对话  /  菜单。竖起手柄稍停，下划呼出，上划收起。"],["左 X  /  左 Y","按住说话，松开识别  /  查看住客和调整人数。"],["拳击与挥掌","握把和扳机一起按住出拳，松开可挥掌。收手后可连击。"],["远拉与递物","指向物件，握住后回收约 8 厘米。递到她手边再松开。"]],
		[["W A S D  /  鼠标","移动和环视。Shift 快走，C 蹲下，滚轮调整视线。"],["左键  /  E","互动。X 出拳，Alt + X 挥掌，Shift + X 加力。"],["右键  /  G","拿放。滚轮调整距离，左键使用，X 或中键抛出。"],["空格  /  V","输入文字  /  按住说话，松开识别。"],["Tab  /  Esc","打开或收起手册。R 看住客，B 试表情，J 看日记。"],["数字键  /  T  /  F","选择住客、换下一位，或叫她过来。"],["M  /  O  /  N  /  H","地图、进出露台、切换天气、设置。Home 回客厅。"],["P  /  F2  /  F5  /  F11","拍照、隐藏提示、保存、全屏切换。"]],
		[["先认识她们","点击住客看当天的小心愿。对她说“叫我小雨”能记住称呼。"],["一起用餐","等她伸手时松开饼干或茶杯。桌面上也可以对准她点左键。"],["小小指令","“跟我走”“在这里等我”“自由活动”能改变行走方式。"],["说得再长一点","试试“小蓝先洗手，再吃饭”。“大家过来”可以集合。"],["生活习惯","她们会自己去吃饭、看书、睡觉，也会邀请同伴一起玩。"],["手边的小物","拿起泡泡棒吹泡泡、喂鱼或浇花，在纪念册收集小事。"],["玩一会儿球","从「更多」进入传球挑战，对准伙伴传球，再接她传回来的球。"],["拍照与存档","只在本机保存。书签、住客和心愿会自动记录。"]]
	][desk.help_tab]
	for i in range(rows.size()):
		var y=225+i*70
		box(279,y,987,63,MILK if i%2==0 else SOFT,15)
		txt(rows[i][0],304,y+20,19,DARK,252,0,true)
		txt(rows[i][1],562,y+21,18,INK,690)
func _modal():
	box(12,12,1296,812,Color(.03,.129,.181,.59),34)
	hit("dismiss",0,0,W,H)
	var quit=desk.confirm=="quit"
	box(330,203,663,413,PAPER,34,EDGE,1,19)
	hit("none",330,203,663,413)
	var title0="保存后离开小屋？" if quit else ("允许联网对话？" if desk.confirm=="link" else "允许联网选择日常和反应？")
	if desk.confirm=="probe":title0="测试对话服务？"
	mid(title0,363,246,596,67,32,INK,true)
	var body="下次回来，大家的状态和纪念册还在。" if quit else ("你指定的服务将收到本地无法回答的聊天文字、近期上下文，以及当前住客的基本状态。关闭后恢复离线对话。" if desk.confirm=="link" else "日常最多每 88 秒发送住客状态、时间和天气。发生攻击后，最多每 12 秒额外发送性格、碰撞和心情摘要，由模型选择防御动作。可能计费。")
	if desk.confirm=="probe":body="将向 "+app.chat.link.service_host().left(39)+" 发送一次固定测试句，可能计费。不会发送聊天记录、住客状态或声音。"
	elif desk.confirm=="link":body="将向 "+app.chat.link.service_host().left(39)+" 发送本地未能回答的聊天文字、少量上下文和住客状态。可能计费。"
	para(body,404,338,534,21,MUTED,5,1.36)
	btn("dismiss","先不了",397,499,231,65,4,23)
	btn("confirm","保存并退出" if quit else ("发送测试" if desk.confirm=="probe" else "允许本次使用"),657,499,267,65,1,23)

