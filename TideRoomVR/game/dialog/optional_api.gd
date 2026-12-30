extends Node
## Optional, explicit opt-in. No endpoint, no account or shared world data by default.
const Defense=preload("res://life/defense.gd")
const REACTION_INTERVAL=12.
var next_reaction=.0
const Lang=preload("res://dialog/language.gd")
const EMOTIONS=["Neutral","Smile","Delight","Happy","Content","Love","Shy","Joy","Hurt","Sad","Doubt","Listen","Angry","Surprise","Determined","Wink_L","Sleepy","Starry","Awkward","Laugh","Pout","Smug","Fear","Dislike","Tongue","Resolve","Giggle","Wonder","WinkPlay","Sigh","Drowsy","Sob","Cry","Fury","Blush"]
const SELF_TASKS=["eat","read","play","watch","sleep","sit","cook","wash","tea","collect","fish","garden","dance","wander","wave","think","rest"]
var endpoint=""
var session_profile=false
var model=""
var secret=""
var request
var ready_for_chat=false
var enabled=false
var autonomous=false
var ticket={}
var last_error=""
var sending=false
var turn=0
var elapsed=0.
var next_think=56.
var timeout=42.
var profile_error=""
var probe_result=""
var delivered=false
signal reply(g,result,original,auto,reason)
func setup():
	name="OptionalDialogue"
	request=HTTPRequest.new()
	request.timeout=timeout
	request.max_redirects=0
	request.body_size_limit=131072
	add_child(request)
	request.request_completed.connect(_completed)
	reload_profile()
func _read(file):
	var cfg=ConfigFile.new()
	if FileAccess.file_exists(file):
		var fp=FileAccess.open(file,FileAccess.READ)
		if not fp or fp.get_length()>=12288 or cfg.parse(fp.get_as_text())!=OK:
			profile_error="配置文件无效，请从电脑重新发送"
			cfg.clear()
		if fp:fp.close()
	return cfg
func reload_profile():
	if sending:return false
	session_profile=false
	enabled=false
	autonomous=false
	ready_for_chat=false
	profile_error=""
	probe_result=""
	last_error=""
	delivered=false
	ticket={}
	next_think=elapsed+56.
	var file="user://assistant.cfg"
	if Engine.has_singleton("TideSpeech"):
		var bridge=Engine.get_singleton("TideSpeech")
		if bridge.has_method("profileFolder"):
			var dir=bridge.profileFolder()
			if dir!="":
				var profile=str(dir).path_join("assistant.cfg")
				if FileAccess.file_exists(profile):file=profile
	var cfg=_read(file)
	for pair in [["endpoint","TIDEROOM_ENDPOINT"],["model","TIDEROOM_MODEL"],["secret","TIDEROOM_TOKEN"]]:
		var key=pair[0]
		var value=OS.get_environment(pair[1])
		if value.is_empty():value=str(cfg.get_value("dialogue",key,""))
		set(key,value.strip_edges().replace("\n","").replace("\r",""))
	if profile_error!="":return false
	if endpoint.is_empty():profile_error="可在这里填写，或用电脑助手发送配置"
	elif not valid():profile_error="请检查对话地址，需要完整的 HTTPS 地址"
	elif model.is_empty():profile_error="请填写模型名称"
	elif secret.is_empty() and service_host()=="api.deepseek.com":profile_error="请在服务设置填写密钥"
	ready_for_chat=profile_error.is_empty()
	return ready_for_chat
func configure_session(url:String,id:String,token:String):
	if sending:return "已有请求正在进行"
	url=url.strip_edges()
	id=id.strip_edges()
	token=token.strip_edges()
	if id=="" or id.length()>140:return "请填写服务提供的模型名称"
	for field in [id,url,token]:
		for i in field.length():
			var c=field.unicode_at(i)
			if c<32 or c==127:return "请移除换行或控制字符"
	if token.length()>1024 or token.contains(" "):return "请检查密钥内容"
	if not is_service_address(url):return "请使用完整的 HTTPS 地址。本地 HTTP 只允许本机或 USB 回环"
	if url.to_lower().get_slice("://",1).get_slice("/",0)=="api.deepseek.com" and token=="":return "此服务需要填写密钥"
	enabled=false
	autonomous=false
	last_error=""
	profile_error=""
	probe_result=""
	ticket={}
	delivered=false
	secret=token
	endpoint=url
	model=id
	ready_for_chat=true
	session_profile=true
	next_think=elapsed+56.
	return ""
func clear_session():
	cancel()
	session_profile=false
	secret=""
	model=""
	endpoint=""
	ready_for_chat=false
	delivered=false
	enabled=false
	autonomous=false
	probe_result=""
	last_error=""
	profile_error="本次连接已清空，可重新填写或读取电脑配置"
func service_host():
	return endpoint.get_slice("://",1).get_slice("/",0).to_lower()
func diagnostic():
	if not ready_for_chat:return profile_error
	if sending:return "正在测试连接…" if ticket.get("probe",false) else "正在等待回复…"
	if last_error!="":return last_error
	if delivered:return "已收到模型回复"
	if probe_result!="":return probe_result
	return "已读取配置，尚未测试"
func valid():
	return is_service_address(endpoint)
static func is_service_address(url:String)->bool:
	if url.length()>600 or url.contains("@") or url.contains(" ") or url.contains("#") or url.contains("?") or url.contains("\\"):return false
	var parts=url.split("://",true,1)
	if parts.size()!=2 or not parts[1].contains("/"):return false
	var authority=parts[1].get_slice("/",0).to_lower()
	if authority.is_empty() or parts[1].get_slice("/",0).length()+1>=parts[1].length():return false
	var v6=authority=="[::1]" or authority.begins_with("[::1]:")
	var host="[::1]" if v6 else authority.get_slice(":",0)
	if not v6:
		if host.is_empty() or host.begins_with(".") or host.ends_with(".") or host.contains(".."):return false
		for c in host:
			if not "abcdefghijklmnopqrstuvwxyz0123456789.-".contains(c):return false
	if authority!=host:
		var port=authority.substr(host.length()+1)
		if not port.is_valid_int() or port.to_int()<1 or port.to_int()>65535:return false
	return parts[0]=="https" or parts[0]=="http" and (host in ["127.0.0.1","localhost","[::1]"])
func label():
	if not ready_for_chat:return "本地对话"
	if not enabled:return "已配置，未开启"
	return "联网对话" if not autonomous else "联网对话与日常"
func cancel():
	if sending:request.cancel_request()
	sending=false
	ticket={}
func ask(g,family,home,line:String,auto=false):
	if not ready_for_chat or not enabled or sending or (auto and not autonomous):return false
	if not is_instance_valid(g):return false
	var possible=SELF_TASKS if auto else Lang.COMMANDS.keys()
	var guide="你是生活在海边小屋的鲸鱼小伙伴。用自然温柔的中文说一句亲切的话，不要旁白、括号、表情符号或舞台说明。你只能在游戏里活动。仅返回 JSON 对象字段 text (不超过38字)、emotion (从列表选)、action (从列表选一项，可为 none)。"
	if auto:guide+=" 现在请根据精力和饥饿感安排接下来的小事。夜里休息，白天可以娱乐，不需要回应人的提问。"
	var state={"name":g.nickname,"traits":g.role,"likes":g.TASK_CN.get(g.favorite,"看书"),"current":g.description(),"mood":g.mood(),"time":family.time_string(),"weather":home.TIME_NAMES[home.weather],"hunger":roundi(g.hunger*100.),"energy":roundi(g.vigor*100.),"actions":possible,"emotions":EMOTIONS}
	var messages=[{"role":"system","content":guide+"\n"+JSON.stringify(state)}]
	if not auto:
		var context=g.talk_log.slice(-5,-1)
		for l in context:
			messages.append({"role":"user" if l.mine else "assistant","content":str(l.text).left(130)})
	messages.append({"role":"user","content":line.left(220) if not auto else "安排一件日常活动。"})
	return _post(messages,{"g":weakref(g),"text":line,"auto":auto})
func _reaction(g):
	if not enabled or not autonomous or not ready_for_chat or sending:return false
	var a=g.sense
	var d=a.defense
	if not d.pending or not d.active or g.hold or g.sleeping_now() or a.hit_age>2.3:return false
	var v=d.local
	var axis=v.abs().max_axis_index()
	var from_dir=[["右侧","左侧"],["上方","下方"],["前方","后方"]][axis][1 if v[axis]>.0 else 0]
	var state={"personality":g.role,"type":"轻软" if g.species else "活泼","interaction":"挥掌" if d.kind=="palm" else "握拳","incident_count":mini(12,a.hit_count),"direction":from_dir,"strength":roundi(d.force*5.),"stress":roundi(g.stress*10.),"local":d.choice}
	var guide="在卡通小屋游戏里，为住客选择一个即时反应。根据性格、紧张程度和刚才的碰撞，仅返回形如 {\"action\":\"guard\"} 的 JSON。选项 guard 挡一下、curl 蜷身、cry 抹泪、angry 生气、counter 挥手挡回、retreat 后退。"
	var messages=[{"role":"system","content":guide},{"role":"user","content":JSON.stringify(state)}]
	d.pending=false
	next_reaction=elapsed+REACTION_INTERVAL
	return _post(messages,{"g":weakref(g),"serial":d.serial,"owner":weakref(d),"react":true,"auto":true})
func disable_auto():
	autonomous=false
	if sending and ticket.get("auto",false):cancel()
func probe():
	# The confirmation panel calls this with a fixed, context-free prompt.
	if not ready_for_chat or sending:return false
	probe_result=""
	delivered=false
	return _post([{"role":"user","content":"请只返回一个 JSON 对象，只有 text 这一个字段，值是连接成功。"}],{"probe":true})
func _payload(messages,testing):
	var payload={"model":model,"messages":messages,"max_tokens":144 if testing else 320,"temperature":.74,"stream":false}
	if service_host()=="api.deepseek.com":
		payload.thinking={"type":"disabled"}
		payload.response_format={"type":"json_object"}
	elif service_host() in ["127.0.0.1:11434","localhost:11434"]:
		payload.response_format={"type":"json_object"}
	elif service_host()=="api.openai.com" and (model.begins_with("gpt-5") or model.begins_with("o")):
		payload.erase("temperature")
		payload.erase("max_tokens")
		payload.max_completion_tokens=1400
	return payload
func _post(messages,context):
	last_error=""
	var data=JSON.stringify(_payload(messages,context.get("probe",false) or context.get("react",false)))
	var headers=PackedStringArray(["Content-Type: application/json","Accept: application/json"])
	if secret!="":headers.append("Authorization: Bearer "+secret)
	var err=request.request(endpoint,headers,HTTPClient.METHOD_POST,data)
	if err!=OK:
		last_error="连接失败"
		return false
	ticket=context
	sending=true
	return true
static func unpack(payload:String,auto=false,reaction=false):
	var json=JSON.new()
	if json.parse(payload)!=OK or not json.data is Dictionary:return {}
	var choices=json.data.get("choices")
	if not choices is Array or choices.is_empty() or not choices[0] is Dictionary:return {}
	var entry=choices[0].get("message")
	if not entry is Dictionary or not entry.get("content") is String:return {}
	var s=entry.content.strip_edges()
	if s.begins_with("```"):s=s.trim_prefix("```json").trim_prefix("```").trim_suffix("```").strip_edges()
	# A compatible endpoint may return a short natural-language reply instead
	# of the requested object. Keep it as speech only. Never infer an action.
	if s.begins_with("<think>") and "</think>" in s:s=s.get_slice("</think>",1).strip_edges()
	if not s.begins_with("{"):
		if auto or reaction or s.is_empty() or s.length()>180 or s.contains("://"):return {}
		for delimiter in ["{","}","[","]","<",">","`"]:
			if s.contains(delimiter):return {}
		return {"text":s.replace("\n"," ").replace("\r"," ").left(68),"action":"","emotion":"Smile","plain":true}
	if json.parse(s)!=OK or not json.data is Dictionary:return {}
	var r=json.data
	if reaction:
		if not r.get("action") is String or r.action not in Defense.OPTIONS:return {}
		return {"action":r.action}
	if not r.get("text") is String:return {}
	var sentence=r.text.strip_edges().replace("\n"," ").replace("\r","").left(68)
	if sentence=="" or sentence.contains("://"):return {}
	var act=r.get("action","")
	var emotion=r.get("emotion","")
	if not act is String or not act in (SELF_TASKS if auto else Lang.COMMANDS.keys()):act=""
	if not emotion is String or not emotion in EMOTIONS:emotion="Smile"
	return {"text":sentence,"action":act,"emotion":emotion}
func _completed(result,code,_headers,body):
	if not sending or ticket.is_empty():return
	var task=ticket
	ticket={}
	sending=false
	var parsed={}
	last_error=""
	if result==HTTPRequest.RESULT_SUCCESS and code>=200 and code<300:
		parsed=unpack(body.get_string_from_utf8(),task.get("auto",false),task.get("react",false))
		if parsed.is_empty():last_error="已连通，但回复格式不符"
	else:last_error=_problem(result,code)
	if last_error!="":
		next_think=elapsed+210.
		next_reaction=elapsed+210.
	if task.get("probe",false):
		probe_result="连接成功，模型已回应" if last_error=="" else ""
		if parsed.get("plain",false):probe_result="已连通，模型仅返回文字，动作需 JSON 支持"
		return
	var g=task.g.get_ref()
	if not is_instance_valid(g):return
	delivered=last_error==""
	if task.get("react",false):
		if enabled and autonomous and delivered and g.sense.defense==task.owner.get_ref() and not g.is_queued_for_deletion():
			g.sense.defense.apply_choice(g,task.serial,parsed.action)
		return
	if enabled:reply.emit(g,parsed,task.text,task.auto,last_error)
func _problem(result,code):
	if result==HTTPRequest.RESULT_TIMEOUT:return "连接超时，请检查网络或模型响应时间"
	if result==HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:return "安全连接失败，请检查证书或设备时间"
	if result==HTTPRequest.RESULT_CANT_RESOLVE:return "找不到服务，请检查域名和网络"
	if code<=0:return "暂时连不上，请检查设备网络"
	match code:
		400,422:return str(code)+" 请求不兼容，请检查模型名和接口"
		401:return "401 密钥未通过验证"
		402:return "402 服务余额或额度不足"
		403:return "403 无访问权限"
		404:return "404 请检查完整地址和模型名"
		429:return "429 请求过多或额度不足"
	return "服务返回 "+str(code)
func tick(dt,family,home):
	var allowed=enabled and autonomous and ready_for_chat
	if allowed:elapsed+=dt
	# Offline contacts never become a backlog on opt-in. Requests are only
	# summaries of a current incident; local animations already started.
	for guest in family.guests:
		var sense=guest.sense
		var d=sense.defense
		if not d.pending:continue
		if not allowed or not d.active or sense.hit_age>2.3 or guest.hold or guest.sleeping_now():
			d.pending=false
			continue
		if sending or family.focus_lock or sense.hit_age<.323 or elapsed<next_reaction:continue
		if _reaction(guest):return
	if not allowed or elapsed<next_think or sending or family.focus_lock or family.guests.is_empty():return
	next_think=elapsed+8.
	for j in range(family.guests.size()):
		turn=posmod(turn+1,family.guests.size())
		var g=family.guests[turn]
		if g.sense.defense.active or not family.available(g) or not g.chain.is_empty() or family.sleeping_hour(g):continue
		if not g.phase=="free" or g.timer<.48:continue
		if ask(g,family,home,"",true):
			next_think=elapsed+88.
			g.timer=maxf(g.timer,4.2)
			return

