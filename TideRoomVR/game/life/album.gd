extends Node
## An optional scrapbook. Stamps and wishes never penalize time away.
const STAMPS=[
	["welcome","悄悄话","和一位住客说句话","纸上的第一行留给你的名字。","chat"],
	["touch","掌心里的风","轻抚头顶或头发","一缕翘起来的头发，怎么也梳不平。","heart"],
	["hug","比灯塔高","抱起一位小伙伴","原来踮起脚，就能望得这样远。","friend"],
	["ear","听见海浪","轻轻碰一碰耳鳍","两片小小的耳鳍，捞起了一点潮声。","wave"],
	["tail","蓝色浪花","摸摸身后的鲸尾","那朵蓝色的浪花忍不住摇了摇。","whale"],
	["gift","留给你的一块","递一块曲奇或一杯茶","两个空杯子，杯口还有一点热气。","cup"],
	["school","小鱼的来信","给水族箱里的鱼喂食","十一条小鱼寄来十一串水泡。","fish"],
	["plant","窗边新绿","为盆栽浇一次水","每天一小点，叶子就长大了。","leaf"],
	["bubble","肥皂星球","吹出泡泡并戳破一颗","泡泡碎掉，彩虹落进掌心。","bubble"],
	["game","再传一次","把彩条球传给伙伴三次","这一次球没有滚到沙发底下。","ball"],
	["story","灯塔那一页","打开桌上的绘本","那页折角，刚好停在返航那一晚。","book"],
	["dance","合拍","请小伙伴跳一次舞","把窗外的海浪当成节拍。","star"]]
const RULES={"chat":"welcome","touch_head":"touch","touch_hair":"touch","hug":"hug","touch_ear":"ear","touch_tail":"tail","give_biscuit":"gift","give_mug":"gift","feed":"school","water":"plant","pop":"bubble","read":"story","give_book":"story","ask_dance":"dance","catch":"game"}
const WISHES=[
	["想听你读一小段","ask_read","give_book"],
	["想分享一点甜食","give_biscuit","ask_cook"],
	["想玩一会儿传球","catch","ask_play"],
	["想照顾窗边的花","ask_garden","water"],
	["想陪你看看小鱼","ask_fish","feed"],
	["想让你看看新舞步","ask_dance","ask_turn"],
	["想看一眼今天的海","ask_watch","ask_sit"],
	["想听你说句话","chat","ask_listen"],
	["想收一张海景明信片","ask_collect","give_shell"],
	["想请你喝杯热茶","ask_tea","give_mug"]]
var stamps={}
var wishes={}
var streak=0
var turns=0
var score=0
var best=0
var star_points=0
var round_left=.0
var round_partner=-1
var day=1
var album_log=[]
var family
var fx
var foley
var home
var glow=null
var seen=[]
signal announce(text)
signal changed()
func setup(people,room,fxs,sounds):
	name="Scrapbook"
	family=people
	home=room
	fx=fxs
	foley=sounds
	day=family.day
func save_data():
	return {"stamps":stamps,"wish":wishes,"day":day,"turns":turns,"best":best,"star":star_points}
func restore(d):
	stamps=d.get("stamps",{})
	wishes=d.get("wish",{})
	day=int(d.get("day",family.day))
	turns=clampi(d.get("turns",0),0,999999)
	star_points=clampi(d.get("star",0),0,999999)
	best=clampi(d.get("best",0),0,99999)
func goal(g):
	var i=posmod(g.uid+(family.day-1)*3,WISHES.size())
	return WISHES[i]
func achieved(g):return wishes.has(str(g.uid))
func start_game(g):
	if g.hold:return false
	family.command(g,"stay")
	g.say("一分钟传球！把球送到我这边吧。",3.5)
	score=0
	round_left=60.
	round_partner=g.uid
	announce.emit("传球挑战开始  ·  左键或扳机传球")
	return true
func stop_game():
	round_left=0.
	best=maxi(best,score)
	if round_partner>=0 and round_partner<family.guests.size():
		var g=family.guests[round_partner]
		if g.stay_mode:g.interrupt()
		g.say("传了 "+str(score)+" 次！下次再一起玩。")
		g.respond("cheer",2.12,"Happy")
		family.record(g,"和你传球 "+str(score)+" 次")
	round_partner=-1
	announce.emit("时间到  ·  传球 "+str(score)+" 次  /  最好 "+str(best)+" 次")
func mark(g,id):
	if not is_instance_valid(g):return
	if id=="catch":
		turns+=1
		if round_left>.0 and round_partner==g.uid:
			score+=1
			g.stay_mode=true
			g.new_task="stay"
			announce.emit("接住了  +1       已传 "+str(score)+" 次")
	if not achieved(g) and id in goal(g).slice(1):
		wishes[str(g.uid)]=true
		star_points+=1
		g.bond=minf(1.,g.bond+.046)
		g.joy=minf(1.,g.joy+.096)
		fx.joy(g)
		family.record(g,"实现小心愿")
		announce.emit(g.nickname+" 的小心愿实现了")
		changed.emit()
	var key=RULES.get(id,"")
	if key=="" or key in stamps or (key=="game" and turns<3):return
	for row in STAMPS:
		if row[0]==key:
			stamps[key]={"day":family.day,"name":g.nickname,"time":family.time_string()}
			family.record(g,"收集「"+row[1]+"」")
			foley.click("drop",1.33)
			announce.emit("新纪念章   ·   "+row[1])
			star_points+=1
			changed.emit()
			break
func tick(dt):
	if family.day!=day:
		day=family.day
		wishes.clear()
		changed.emit()
	if round_left>.0:
		round_left-=dt
		if round_left<=0. or round_partner>=family.guests.size():stop_game()

