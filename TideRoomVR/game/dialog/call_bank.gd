extends RefCounted
## Local, finite 3D reaction samples. No external data is interpreted as code.
## TCR1 | JSON length (uint32 LE) | JSON | mono PCM16LE 24 kHz.
const MOUTHS=["AA","EE","IH","OH","OU","LipsPress"]
const RATE=24000
const HZ=50
const IDS=["listen","hello","curious","joy","proud","shy","startle","angry","hurt","cry","sleepy","relief"]
const NAMES=["注意","招呼","好奇","欢笑","得意","害羞","惊讶","生气","委屈","难过","困倦","安心"]
const ANIM=["Listen","Smile","Doubt","Laugh","Smug","Shy","Surprise","Angry","Hurt","Cry","Sleepy","Content"]
const ROLES=["鲸汐","小蓝"]
const MAX_BYTES=12960000
var rows=[{},{}]
var loaded=0
var last=[-1,-1]
var before=[-1,-1]
var selections={}
var rejected=0
func clear():
	rows=[{},{}]
	loaded=0
	rejected=0
	last=[-1,-1]
	before=[-1,-1]
	selections.clear()
func read(path):
	if not FileAccess.file_exists(path):return false
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<64 or f.get_length()>MAX_BYTES:return false
	if f.get_buffer(4).get_string_from_ascii()!="TCR1":return false
	var size=f.get_32()
	if size<16 or size>350000 or size+8>=f.get_length():return false
	var doc=JSON.new()
	if doc.parse(f.get_buffer(size).get_string_from_utf8())!=OK:return false
	var entries=doc.data
	if not entries is Array or entries.size()>96:return false
	var found=0
	var clips=[{},{}]
	var total_size=0
	for x in entries:
		if not x is Array or x.size()!=6:continue
		if not (x[0] is float and x[1] is float and x[2] is float and x[3] is float and x[4] is String and x[5] is String):continue
		var who=int(x[0])
		var id=int(x[1])
		var pos=int(x[2])+size+8
		var count=int(x[3])
		if who<0 or who>2 or id<0 or id>=IDS.size():continue
		if pos<size+8 or count<4800 or count>RATE*7 or pos+count>f.get_length() or count%2!=0:continue
		if total_size+count>MAX_BYTES:break
		var env=Marshalls.base64_to_raw(x[4])
		var shape=Marshalls.base64_to_raw(x[5])
		if env.size()!=ceili(count/960.) or shape.size()!=env.size():continue
		var valid=true
		for c in shape:
			if c>=6:valid=false;break
		if not valid:continue
		f.seek(pos)
		var pcm=f.get_buffer(count)
		if pcm.size()!=count:continue
		var clip=AudioStreamWAV.new()
		clip.format=AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate=RATE
		clip.stereo=false
		clip.data=pcm
		# Role 2 designates shared source audio. Use one copy of the
		# waveform, with independent facial animation per resident.
		for owner in ([0,1] if who==2 else [who]):
			if not clips[owner].has(id):clips[owner][id]=[]
			clips[owner][id].append([clip,env,shape,id,owner])
		total_size+=count
		found+=1
	rejected+=entries.size()-found
	if not found:return false
	for i in 2:
		# A local clip can replace only its corresponding built-in reaction.
		for id in clips[i]:rows[i][id]=clips[i][id]
	var unique={}
	for table in rows:
		for v in table.values():
			for item in v:unique[item[0].get_instance_id()]=true
	loaded=unique.size()
	return true
func entry(who,id):
	if who<0 or who>1 or not rows[who].has(id):return []
	var bank=rows[who][id]
	var key=id+who*32
	var n=posmod(selections.get(key,-1)+1,bank.size())
	selections[key]=n
	return bank[n]
func choose(who,options:Array):
	var available=[]
	for id in options:
		if rows[who].has(id) and not id in available:available.append(id)
	if not available:return []
	var id=available[0]
	if id==last[who] and available.size()>1:
		id=available[1]
		if id==before[who] and available.size()>2:id=available[2]
	before[who]=last[who]
	last[who]=id
	return entry(who,id)
static func intent(g,text):
	var face=g.actor.emoting if g.actor.face_left>.01 else ""
	var act=g.reaction if g.response_time>.01 else ""
	var why=g.call_reason
	# Protect fear and refusal from cheerful substitutions. Missing an
	# appropriate take is a silent response, never another resident's voice.
	if why in ["guard","dizzy","bump","fall","sway"] or g.sense.hit_age<1.69:
		return [6,8] if g.sense.hit_count<2 else [7,8]
	if face in ["Cry","Tears","Sob"] or act=="cry":return [9,8]
	if face in ["Angry","Pout","Annoyed","Disgust"] or act in ["no","angry"]:return [7,8]
	if face in ["Hurt","Sad","Worried","Fear","Shocked","Lonely"] or g.sense.wary>.0 or g.stress>.52:return [8,9]
	if face in ["Surprise","Alarm","Shock"] or act=="surprise":return [6,0]
	if face in ["Sleepy","Sleep","Yawn","Tired"] or g.task=="sleep":return [10,11]
	if face in ["Shy","Blush","Bashful"] or why=="cradle":return [5,11,0]
	if face in ["Smug","Determined","Proud"] or act in ["point","cheer"]:return [4,2,1]
	if act in ["wave","hello","greet"] or text.begins_with("欢迎") or text.begins_with("你好"):return [1,0,2]
	if face in ["Laugh","Joy","Happy","Delight","Grin","Wink_L","Wink_R"] or act in ["happy","highfive","jump","dance"]:return [3,1,4]
	if face in ["Content","Peace"] or why in ["head","soft","pet","thanks"] or act=="pet":return [11,5,0]
	if "？" in text or "?" in text or face in ["Doubt","Think","Curious"] or act in ["think","search"]:return [2,0,1]
	if act in ["nod","bow"] or face=="Smile":return [1,11,0]
	return [0,2,11]
static func mouth(data,t):
	var whole=clampi(floori(t*HZ),0,data[1].size()-1)
	var curve=PackedFloat32Array([.0,.0,.0,.0,.0,.0])
	var amp=.0
	# Short coarticulation begins just before the syllable. Close the lips
	# in silent gaps even while the subtitle remains visible.
	for j in 4:
		var u=clampi(whole+j-1,0,data[1].size()-1)
		var k=[.125,.466,.312,.097][j]
		var power=data[1][u]/255.
		amp+=k*power
		curve[data[2][u]]+=k
	return [amp,curve]
