extends Node
const Lang=preload("res://dialog/language.gd")
const Link=preload("res://dialog/optional_api.gd")
const QUICK=["你好呀","你在做什么？","你饿了吗？","过来一下","跟着我","在这里等我","一起看海","喝杯茶","吃点心","帮我烤饼干","一起看书","给小鱼喂食","浇花","坐一会儿","去睡觉","起床啦","跳个舞","摇摇尾巴","转个圈","动动耳朵","挥挥手","笑一个","大家过来","自由活动"]
const WANTS=["翻翻那本海岛图册","烤一点黄油饼干","抱着球去地毯上玩","看看窗边的花开了没","数一数小鱼","练习刚学的舞步","看小帆船慢慢回港","读一段故事给你听","找一张颜色最亮的明信片","泡一壶热茶"]
const SNIPS=[
	["书里说，会发光的海是星星掉下来了。","我总把喜欢的句子记在书签上。","你想让我读一页给你听吗？"],
	["我在想，曲奇要是做成鲸鱼形状该多好。","烤箱一响，整个屋子都是香的。","小心烫，茶可以多晾一会儿。"],
	["我的球上有三种颜色！","你能接住我传过去的球吗？","我们去找泡泡棒呀。"],
	["新叶子上还有水珠。","你要走的时候，记得跟小花说再见。","我给大家都留了位置。"],
	["今天鱼缸里的小鱼都很精神。","我想知道小鱼也会做梦吗？","橙色那条最会躲猫猫了。"],
	["我刚学会用尾巴打拍子。","要一起跳舞吗？","转一圈，烦恼也会少一点。"],
	["小床上有星星的图案。","这个时候看云刚刚好。","我最喜欢安静的海浪声。"],
	["有一头鲸，迷路时就抬头看月亮。","等你有空，我想讲个小故事。","猜猜灯塔里住着谁？"],
	["海螺里藏着上个夏天的声音。","我喜欢收集长得像心形的小东西。","一起去看看墙上的明信片吧。"],
	["茶壶旁边的杯子是给你留的。","坐一会儿吧，别急着走。","你喜欢茶里加点蜂蜜吗？"]]
var audience=preload("res://dialog/audience.gd").new()
var family
var home
var fx
var link=Link.new()
var shown=0
var time=.0
var rng=RandomNumberGenerator.new()
var last_reply={}
var recent={}
var unseen={}
var busy=false
signal notice(message)
signal event(g,key)
signal changed()
func setup(people,room,sparks):
	name="Conversations"
	family=people
	home=room
	fx=sparks
	rng.randomize()
	add_child(link)
	link.setup()
	link.reply.connect(_api_reply)
	family.spoke.connect(_speech)
	family.roster_changed.connect(_refresh)
func _refresh():
	audience.selected=audience.selected.filter(func(id):return id>=0 and id<family.guests.size())
	for g in family.guests:
		if recent.has(g.uid) and g.talk_log.is_empty():g.talk_log=recent[g.uid]
func _add(g,line:String,mine:bool):
	g.talk_log.append({"mine":mine,"text":line,"stamp":family.time_string()})
	if g.talk_log.size()>30:g.talk_log.pop_front()
	recent[g.uid]=g.talk_log
	changed.emit()
func _speech(g,line):
	if audience.pending:
		audience.history_add(g,line,false)
		changed.emit()
		return
	_add(g,line,false)
	if g.uid!=family.selected:unseen[g.uid]=true
func _pick(g,list):
	var r=rng.randi_range(0,list.size()-1)
	if last_reply.get(g.uid,"")==list[r] and list.size()>1:r=(r+1)%list.size()
	last_reply[g.uid]=list[r]
	return list[r]
func answer(g,line:String,emotion="",motion="",duration=2.34):
	if not is_instance_valid(g):return
	if motion!="" and not g.sleeping_now():g.respond(motion,duration)
	if emotion!="" and not g.sleeping_now():g.actor.emote(emotion,duration,1. if emotion in ["Happy","Wink_L","Content","Joy"] else .882)
	g.gaze=maxf(g.gaze,3.56)
	g.bond=minf(1.,g.bond+.009)
	g.lonely=maxf(0.,g.lonely-.166)
	g.say(line,clampf(1.55+line.length()*.151,2.18,8.8),false,"answer")
func _to_whom(raw,g):
	var plans=audience.route(raw,family,g)
	return plans[0].people if plans else []
func _group(s,focus,plans):
	var crowd=[]
	var actions={}
	var leader=null
	for plan in plans:
		var expression=Lang.expression(plan.text)
		var ids=Lang.parse(plan.text)
		for w in plan.people:
			if not w in crowd:crowd.append(w)
			actions[w.uid]=[ids,expression]
	if not crowd:return false
	for w in crowd:
		if leader==null or w==focus or leader.hold and not w.hold:leader=w
	var gather=[]
	for w in crowd:
		var ids=actions[w.uid][0]
		if ids and ids.front() in ["come","follow"] and not w.hold:gather.append(w)
	var places=audience.reserve(family,gather) if gather.size()>1 else {}
	audience.last_ids=[]
	audience.pending=true
	audience.history_add(leader,s,true)
	var skipped=0
	var done=0
	var command=""
	var face_count=0
	for w in crowd:
		if w.uid in audience.dispatched:continue
		audience.dispatched.append(w.uid)
		audience.last_ids.append(w.uid)
		var ids=actions[w.uid][0]
		var expression=actions[w.uid][1]
		if expression!="":
			show_face(w,expression)
			face_count+=1
			done+=1
		elif not ids.is_empty():
			if w.hold and ids[0] not in ["stop","nod","no","wave","happy","smile","cheer","pet","talk","listen","look"]:
				skipped+=1
				continue
			_act(w,ids,false)
			if not w.hold:
				w.narrative["quiet_task"]=ids[0]
				if places.has(w.uid):w.narrative["gather"]=places[w.uid]
			command=ids[0] if command=="" else command if command==ids[0] else "mixed"
			w.gaze=maxf(w.gaze,1.2)
			done+=1
		else:
			if not w.sleeping_now() and not w.hold:
				w.gaze=2.81
				if w!=leader and w.dock_amount<.1:w.respond("nod",1.04,"Smile",.441)
				done+=1
	family.selected=leader.uid
	event.emit(leader,"chat")
	if skipped>0:answer(leader,"还抱着的小伙伴，要先放下来才能走。")
	elif face_count:answer(leader,"你看，我们的表情一样吗？")
	elif command=="mixed":answer(leader,"听清啦，我们分头去。")
	elif command=="come":answer(leader,"来啦，我们分开站。")
	elif command=="stay":answer(leader,"好，我们先不动。")
	elif command!="":answer(leader,_pick(leader,Lang.REPLIES.get(command,["听到了。"])))
	else:answer(leader,_pick(leader,["我听见了。一起做点什么吧？","我们在听，你说吧。","我们都在这里呀。"]),"Smile")
	audience.pending=false
	notice.emit(str(crowd.size())+" 位收到 · "+str(done)+" 位回应"+(" · "+str(skipped)+" 位正在被抱着" if skipped else ""))
	changed.emit()
	return true
func _act(g,ids:Array,reply=true):
	if ids.is_empty():return
	var task=ids[0]
	var say_this=_pick(g,Lang.REPLIES.get(task,["好呀。"]))
	if g.hold and task not in ["stop","nod","no","wave","happy","smile","cheer","pet","talk","listen","look"]:
		if reply:answer(g,"先把我放下来，我就可以去啦。","Doubt")
		return
	if ids.size()>1:
		var plan=PackedStringArray()
		for id in ids:plan.append(g.TASK_CN.get(id,"休息"))
		say_this="好，先"+"，再".join(plan)+"。"
		if task=="follow" or task=="stay":say_this="我先"+g.TASK_CN.get(task)+"，之后叫我就好。"
	if g.hold:
		g.respond(task,2.31,Lang.EMOTE_FOR.get(task,"Smile"))
	else:
		family.command(g,task,true)
		g.chain=ids.slice(1)
		if task=="stop":g.new_task="rest"
		if task in Lang.EMOTE_FOR:g.actor.emote(Lang.EMOTE_FOR[task],1.982)
	g.last_intent=task
	if task=="pet":
		g.actor.springs.contact("hair",Vector3(-.34,-.18,.02),-.58,.315)
		fx.joy(g)
	if reply:answer(g,say_this)
	event.emit(g,"ask_"+task)
func _social(g,t):
	if Lang.any(t,["忘记我的名字","忘记我叫什么","忘记称呼","别叫我"]):
		g.learned=""
		answer(g,"好，我已经忘记那个称呼了。","Smile","nod");return true
	if Lang.any(t,["我叫什么","记得我的名字","我是谁","记得我吗","怎么称呼我"]):
		answer(g,"你是"+g.learned+"，我记着呢。" if g.learned!="" else "告诉我“叫我小雨”这样的称呼，我就会记住。","Smile","nod");return true
	if t.begins_with("我叫") or t.begins_with("叫我") or t.begins_with("以后叫我"):
		var who=t.trim_prefix("以后").substr(2).get_slice("，",0).get_slice(",",0).strip_edges().left(9)
		if who!="" and not Lang.any(who,["起床","过来","去","吃饭","做什么"]):
			g.learned=who
			answer(g,"记住啦，"+who+"。以后我就这样叫你。","Delight","nod");return true
	if Lang.any(t,["你是谁","你叫啥","你的名字","你叫什么","介绍一下","自我介绍","你是哪位","你多高"]):
		answer(g,"我是"+g.nickname+"，身高约"+str(roundi(g.height*100.))+"厘米，喜欢"+WANTS[g.uid]+"。","Smile","wave");return true
	if Lang.any(t,["你在干嘛","你在干吗","在干什么","在做什么","你在忙","你在做啥","在干啥","你现在在","做什么呢","你要去哪"]):
		answer(g,"我在"+g.description()+"。"+_pick(g,SNIPS[g.uid]),"Listen");return true
	if Lang.any(t,["你喜欢","你最爱","爱好","想做什么","想干嘛","有什么愿望","你想玩什么"]):
		answer(g,"我想"+WANTS[g.uid]+"。要陪我吗？","Delight","think");return true
	if Lang.any(t,["几点","时间","几号","第几天"]):
		answer(g,"我们在小屋的第 "+str(family.day)+" 天，现在是 "+family.time_string()+"。","Smile","point");return true
	if Lang.any(t,["天气","外面下雨","外面晴","窗外怎样","外面冷"]):
		var w=["海风很轻。","阳光晒得人暖洋洋的。","在下小雨，听得到吗？","快去看橘红色的晚霞。","灯塔亮起来了。","在下雪！","海面起雾了，灯塔还看得见。"][home.weather]
		answer(g,w+" 窗边看得最清楚。","Smile","point");return true
	if Lang.any(t,["多少人","几个人","几位","还有谁","大家在哪"]):
		answer(g,"今天这里住了 "+str(family.guests.size())+" 位小伙伴。住客手册里能找到大家。","Smile");return true
	if Lang.any(t,["我难过","我很难过","我有点难过","不开心","我心情不好","今天好累","我累","我很累","我想哭","我害怕","我不舒服","我好烦","有点累","我哭","好孤单","我伤心","我想你","安慰我","我委屈"]):
		g.joy=maxf(g.joy,.62)
		answer(g,_pick(g,["我在这里。先不用说话也没关系。","那我在旁边陪着你，等你想说了再听。","把今天的事先放一放，一起听会儿海浪吧。"]),"Smile","listen",3.4)
		fx.joy(g)
		return true
	if Lang.any(t,["你饿","饿不饿","饿了吗","吃饱了","吃过了","吃饭了吗","吃饭没","吃了吗"]):
		answer(g,"肚子在叫了，想吃块曲奇。" if g.hunger>.485 else "吃饱了，谢谢你惦记。","Delight","nod");return true
	if Lang.any(t,["你困","困不困","你累","要睡了吗","精神吗"]):
		answer(g,"眼皮有点沉，想去躺一会儿。" if g.vigor<.49 else "还可以再玩一会儿。","Sleepy" if g.vigor<.49 else "Smile");return true
	if Lang.any(t,["你好吗","你开心","心情","怎么了","你还好","怎么样","你难过","你生气","感觉如何","委屈吗","好不好玩"]):
		answer(g,"我现在"+g.mood()+"。"+("想和你一起玩。" if g.joy>.5 else "再陪我一会儿就好。"),"Delight" if g.joy>.6 else "Shy");return true
	if Lang.any(t,["谢谢","辛苦","多谢","感谢"]):
		answer(g,_pick(g,["不客气，你开心就好。","下次也叫我吧。","你愿意陪我，我也很开心。"]),"Content","bow");return true
	if Lang.any(t,["抱抱","想抱","抱一下","抱我","要抱","抱起来"]):
		if not g.hold:family.command(g,"come")
		answer(g,("抱稳了哦。" if g.hold else "我来啦，把手放在我两侧，握住再轻轻抬起。"),"Content" if g.hold else "Shy")
		fx.joy(g)
		return true
	if not t.contains("不喜欢你") and Lang.any(t,["喜欢你","爱你","真好看","可爱","真漂亮","很棒","真棒","最棒","好乖","萌萌","真乖","好厉害","很厉害","夸夸你"]):
		g.joy=minf(1.,g.joy+.092)
		g.bond=minf(1.,g.bond+.031)
		answer(g,_pick(g,["诶，突然有点不好意思。","嘿嘿，我会记得这句话。","我也很喜欢和你玩。"]),"Shy","happy")
		fx.joy(g)
		return true
	if Lang.any(t,["对不起","抱歉","没事了","别伤心","别哭","不要哭","别生气","不怕"]):
		g.stress=maxf(.0,g.stress-.41)
		g.joy=maxf(.696,g.joy)
		answer(g,g.replies.pick(g,"sorry"),"Content","nod");return true
	if Lang.any(t,["讨厌你","走开","笨蛋","丑死","烦死了","不喜欢你"]):
		g.stress=minf(.88,g.stress+.154)
		answer(g,"我会留点空间给你。等你想玩了再叫我。","Hurt","no");return true
	if Lang.any(t,["讲故事","说个故事","讲个故事","讲个笑话","小故事"]):
		answer(g,_pick(g,["小鲸鱼怕黑，灯塔就一圈圈地转。它每次游回来，都看见光在等它。","海星寄了一封信给夜空。第二天晚上，天上多了一颗蓝星星。","一朵小云跟着船走了很久。船回到家，它也下了一场开心的雨。"]),"Delight","talk",4.25);return true
	if Lang.any(t,["你会什么","能干什么","能做什么","怎么玩","怎么操作","帮助"]):
		answer(g,"你可以叫我“先洗手再吃饭”，也可以说“跟着我”或“自由活动”。","Smile","wave");return true
	return false

func send(line:String,person=null,utterance_id=null):
	var s=line.strip_edges().left(186)
	var g=person if is_instance_valid(person) else family.current()
	if not g or s.is_empty():return false
	var t=Lang.compact(s)
	if not audience.event_key(utterance_id):return false
	var plans=audience.route(t,family,g)
	if plans.is_empty() or plans[0].people.is_empty():
		notice.emit("先选一位住客，或直接叫名字")
		return false
	audience.sequence+=1
	audience.dispatched.clear()
	if link.sending and not link.ticket.get("probe",false):link.cancel()
	if plans.size()>1 or plans[0].people.size()>1:
		return _group(s,g,plans)
	var listeners=plans[0].people
	t=plans[0].text
	audience.last_ids=[listeners[0].uid]
	audience.dispatched=[listeners[0].uid]
	if listeners.size()==1:
		g=listeners[0]
		family.selected=g.uid
		g.narrative.erase("quiet_task")
		t=t.trim_prefix(g.nickname)
	_add(g,s,true)
	event.emit(g,"chat")
	g.gaze=3.14
	g.lonely=maxf(.0,g.lonely-.112)
	if g.species and Lang.any(t,["铁盆","头上的盆","小盆帽"]):
		var show=not Lang.any(t,["摘","收起","拿走","取下","不戴","脱下","放下","去掉","不要"])
		if g.actor.native_faces.activate("TiePen",1. if show else .0):
			answer(g,"今天我是小小船长。" if show else "这样头发就不怕压乱了。","Smile","nod",1.26)
			return true
	var expression=Lang.expression(t)
	var ids=Lang.parse(t)
	var group=listeners.size()>1
	if not group and g.sleeping_now() and (ids.is_empty() or ids.front()!="sleep"):
		g.interrupt("wake",true)
	if expression!="":
		for pal in listeners:
			if pal==g or group:show_face(pal,expression)
		answer(g,"这样吗？")
		return true
	if not group and _social(g,t):return true
	if not ids.is_empty():
		for buddy in listeners:
			_act(buddy,ids,buddy==g)
		if group:notice.emit(str(listeners.size())+" 位小伙伴听到啦")
		return true
	if t=="" or Lang.any(t,Lang.GREETING):
		for pal in listeners:
			if pal==g:continue
			if pal.sleeping_now():continue
			pal.gaze=2.4
			pal.respond("wave",2.5,"Delight",.82)
		answer(g,_pick(g,["欢迎回来"+("，"+g.learned if g.learned!="" else "")+"！","嗨，我在这儿。","你好呀，今天想玩什么？"]),"Smile","wave")
		return true
	if link.ask(g,family,home,s):changed.emit();return true
	_fallback(g,t)
	return true
func _fallback(g,t):
	if Lang.any(t,["雨","海","船","鲸鱼","小鱼","灯塔"]):
		answer(g,_pick(g,["有些小鲸会跟着灯塔的光回家。","我想去窗边听一会儿海浪声。","哪天我们一起给远方的小船写封信吧。"]),"Delight","think")
	elif Lang.any(t,["什么","吗","为什么","如何","哪","谁","可不可以","能不能"]):
		answer(g,"这个我还没想明白。你可以告诉我多一点吗？","Doubt","think")
	else:answer(g,_pick(g,SNIPS[g.uid]),"Listen","talk",2.7)
func show_face(g,id):
	if not is_instance_valid(g):return
	if g.sleeping_now() or g.phase=="do" and g.task in ["cry","happy","wave","smile","angry","sleep"]:g.interrupt("look",true)
	if id=="Neutral":g.response_time=0.;g.interrupt("look",true)
	g.actor.emote(id,5.7,1.)
	g.gaze=4.43
	if id in ["Happy","Love","Delight","Joy"]:fx.joy(g)
	event.emit(g,"face")
	changed.emit()
func _api_reply(g,result,original,auto,reason):
	if not is_instance_valid(g) or not g in family.guests:return
	if auto and (not family.available(g) or not (g.phase=="free" or g.task=="rest")):return
	if not auto and not g.talk_log.is_empty():
		for i in range(g.talk_log.size()-1,-1,-1):
			if g.talk_log[i].mine:
				if g.talk_log[i].text!=original:return
				break
	if result.is_empty():
		if not auto:
			notice.emit(reason+"，已回到本地对话")
			_fallback(g,original)
		return
	if result.action!="" and not g.hold:
		family.command(g,result.action,not auto)
	if auto:
		g.say(result.text,4.,false,"answer")
		g.actor.emote(result.emotion,2.1,.86)
	else:answer(g,result.text,result.emotion)
	changed.emit()
func tick(dt):
	time+=dt
	link.tick(dt,family,home)

