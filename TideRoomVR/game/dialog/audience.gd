extends RefCounted
const Lang=preload("res://dialog/language.gd")
const Floor=preload("res://house/floor_map.gd")
const ALL=["大家","其他人","其余人","其他伙伴","所有人","所有小伙伴","全体","全部","各位","小伙伴们","你们全","大家伙","大伙","全员","都过来","每个人"]
const OTHERS=["其他人","其余人","其他伙伴","别的人","剩下的"]
const CORRECTIONS=["等一下","等等","说错了","不对","算了","改成","还是别"]
const ALIASES={0:["鲸汐","鲸夕","鲸西","鲸汐酱"],1:["小蓝","大肥鱼","蓝色小肥鱼","小肥鱼","小兰"]}
var mode=0
var selected=[]
var last_ids=[]
var whispers={}
var pending=false
var sequence=0
var dispatched=[]
var delivered=[]
var history=[]
var fallback="自动"
func selected_names(family):
	var names=PackedStringArray()
	for w in family.guests:
		if w.uid in selected:names.append(w.nickname)
	return "、".join(names)
func label(family):
	if mode==0:return "自动"
	if mode==1:return "仅"+family.current().nickname
	if mode==3:return "全体 · "+str(family.guests.size())
	return "多人 · "+str(selected.filter(func(id):return id<family.guests.size()).size())
func _aliases(g):
	var names=[g.nickname]
	if g.uid in ALIASES and g.nickname==ALIASES[g.uid][0]:names.append_array(ALIASES[g.uid])
	return names
func names(raw,family):
	var out=[]
	for w in family.guests:
		if Lang.any(raw,_aliases(w)):out.append(w)
	return out
func _scope(raw,family,focus,prior):
	var named=names(raw,family)
	var group=Lang.any(raw,ALL+Lang.GROUP)
	var less=Lang.any(raw,["除了","除去","不包括","以外","除开","不用叫","不要叫"])
	var others=Lang.any(raw,OTHERS)
	if less:
		var out=[]
		for w in family.guests:
			if w not in named:out.append(w)
		return out
	if others:
		var out=[]
		var skip=prior if not prior.is_empty() else [focus]
		for w in family.guests:
			if w not in skip:out.append(w)
		return out
	# A direct name beats gaze and the sticky menu scope, even with "都".
	if not named.is_empty():return named
	if group or mode==3:return family.guests.duplicate()
	if mode==2:
		var out=[]
		for w in family.guests:
			if w.uid in selected:out.append(w)
		return out
	return [focus]
func _content(s,targets):
	for g in targets:
		for word in _aliases(g):s=s.replace(word,"")
	for word in OTHERS+ALL:
		if word!="都过来":s=s.replace(word,"")
	if Lang.any(s,["先别动","先不动","暂时别动","都别动","原地不动","停在这里","原地等","别动","不要动"]):return "在这里等我"
	if Lang.any(s,["把书合上","合上书","书合上","收起书","收书","别看书"]):return "停下"
	if Lang.any(s,["来窗边","到窗边","去窗边","窗边集合"]):return "去看海"
	if Lang.any(s,["都来","来我身边","过来","来这儿","到我这边","到我身边"]) and not Lang.any(s,["别","不要","不用","然后","再"]):return "过来"
	return s
func route(raw,family,focus):
	var t=Lang.compact(raw)
	t=t.replace(",","，").replace("；","，").replace(";","，")
	# When the speaker corrects an instruction, the tail supersedes it.
	# Preserve the already named recipients if the correction lacks a name.
	var basis=t
	for word in CORRECTIONS:
		var pos=t.rfind(word)
		if pos>=0:
			var suffix=t.substr(pos+word.length()).trim_prefix("，")
			if suffix=="":suffix="在这里等我"
			if word=="还是别":suffix="别"+suffix
			if names(suffix,family).is_empty() and not Lang.any(suffix,ALL):basis=t.left(pos)
			else:basis=suffix
			return [{"people":_scope(basis,family,focus,[]),"text":_content(suffix,[])}]
	var pieces=[]
	var phrase=""
	for token in t.split("，",false):
		var split=not phrase.is_empty() and (Lang.any(token,OTHERS) or not names(token,family).is_empty()) and not Lang.any(phrase,["除了","除去","除开"]) and not Lang.parse(_content(phrase,[])).is_empty()
		if split:pieces.append(phrase);phrase=""
		phrase+=("，" if not phrase.is_empty() else "")+token
	if not phrase.is_empty():pieces.append(phrase)
	if pieces.is_empty():pieces.append(t)
	var plans=[]
	var prior=[]
	for line in pieces:
		var target=_scope(line,family,focus,prior)
		var body=_content(line,target)
		plans.append({"people":target,"text":body})
		for w in target:
			if w not in prior:prior.append(w)
	return plans
func reserve(family,participants):
	var eye=Floor.flat(family.eye)
	var nav=family.nav
	var lock=[]
	var allocated={}
	for g in family.guests:
		if g not in participants:lock.append([g.location,g.height])
	var sorted=participants.duplicate()
	sorted.sort_custom(func(a,b):return a.location.distance_squared_to(eye)<b.location.distance_squared_to(eye))
	var candidates=[]
	for p in nav.zone(eye):
		var d=p.distance_to(eye)
		if d<.798 or d>3.862:continue
		if not Floor.same(p,eye) or not nav.fits(p,.279):continue
		candidates.append(p)
	for w in sorted:
		if w.hold:continue
		var goal=eye
		var best=INF
		var radius=clampf(.572+w.height*.562,.854,1.386)
		for q in candidates:
			var d=q.distance_to(eye)
			var score=absf(radius-d)*2.76+.32*q.distance_to(w.location)
			if score>=best:continue
			var possible=true
			for row in lock:
				if q.distance_squared_to(row[0])<(.132+.283*(row[1]+w.height))**2:possible=false;break
			if not possible:continue
			if not nav.visible_ray(family.eye,Floor.space(q,w.height*.71),.098):continue
			goal=q
			best=score
		if best<INF:
			allocated[w.uid]=goal
			lock.append([goal,w.height])
	return allocated
func history_add(who,line,mine):
	history.append({"mine":mine,"text":line if mine else who.nickname+"  ·  "+line,"id":who.uid})
	if history.size()>30:history.pop_front()
func event_key(number):
	if number==null or str(number)=="":return true
	if number in delivered:return false
	delivered.append(number)
	if delivered.size()>96:delivered.pop_front()
	return true

