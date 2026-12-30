extends RefCounted
## Two generations, no automatic cloud activity. Chat transcripts and API credentials
## are deliberately outside the household save file.
const TAG="TIDEROOM.3"
var path="user://home.json"
var backup="user://home.bak"
var error=""
var elapsed=0.
var reads=0
var has_data=false
var enabled=true
var prefs={
	"menu_motion":true,"gravity":true,"outline":true,"sleeves":true,"swipe":true,"attacks":true,"glass":true,
	"level":2,"touch_voice":1,"move":true,"step":30.,"smooth":false,"height":1.27,"boost":0.,"speed":1.39,"vibration":.78,
	"touch":true,"tips":true,"names":false,"talk":true,"show_clock":true,"voice_send":true,"narrate":true,"sensitivity":.00214,
	"ambient":.58,"effects":.67,"muted":false,"particles":true,"show_overlay":true,"guide":true,"auto_chat":true,
	"weather":0,"lamps":true,"motion":true,"comfortable":true,"vr_panel":1.,"near_book":true,"locator":false,"mics":false,"high_contrast":false}
func _init():
	for i in 2:
		for j in 6:prefs[preload("res://xr/mount.gd").key(i,j)]=.0
	if OS.has_feature("mobile"):prefs.level=0
func sandbox(id):
	path="user://"+id+".json"
	backup="user://"+id+".bak"
func _read(file):
	if not FileAccess.file_exists(file):return {}
	var input=FileAccess.open(file,FileAccess.READ)
	if not input or input.get_length()>873000:return {}
	var d=JSON.new()
	var result=d.parse(input.get_as_text())
	input.close()
	if result!=OK or not d.data is Dictionary:return {}
	var record=d.data
	if record.get("type","")!=TAG or not record.get("life") is Dictionary or not record.get("prefs") is Dictionary or not record.get("album") is Dictionary:return {}
	if not record.life.get("residents") is Dictionary:return {}
	if not record.life.get("count") is float or record.life.count<1 or record.life.count>10:return {}
	if not record.life.get("events") is Array:return {}
	for entry in record.life.events:
		if not (entry is Dictionary and entry.has_all(["guest","day","time","event"])):return {}
	for v in record.life.residents.values():
		if not v is Dictionary:return {}
		for k in ["height","x","z","yaw","variant","joy","hunger","bond","vigor","lonely","timer","points"]:
			if k in v and not v[k] is float:return {}
		for k in ["task","phase","key","nickname","learned"]:
			if k in v and not v[k] is String:return {}
	for key in ["day","hour","speed","selected"]:
		if key in record.life and not record.life[key] is float:return {}
	if not record.album.get("stamps",{}) is Dictionary or not record.album.get("wish",{}) is Dictionary:return {}
	return record
func read():
	if not enabled:return {}
	var data=_read(path)
	if data.is_empty():
		data=_read(backup)
		if not data.is_empty():error="上次记录异常，已载入前一次记录"
		elif FileAccess.file_exists(path):error="记录无法读取，原始记录会保留"
	if not data.is_empty():
		has_data=true
		reads+=1
		for key in prefs:
			var val=data.prefs.get(key)
			if val==null:continue
			if prefs[key] is bool and val is bool:prefs[key]=val
			elif prefs[key] is int and val is float:prefs[key]=roundi(val)
			elif prefs[key] is float and val is float:prefs[key]=val
		prefs.touch_voice=clampi(prefs.touch_voice,0,2)
		prefs.level=clampi(prefs.level,0,2)
		prefs.height=clampf(prefs.height,.72,1.82)
		prefs.vr_panel=clampf(prefs.vr_panel,.81,1.24)
		prefs.boost=clampf(prefs.boost,-.32,.56)
		prefs.speed=clampf(prefs.speed,.64,2.45)
		prefs.step=clampf(prefs.step,15.,90.)
		prefs.sensitivity=clampf(prefs.sensitivity,.00073,.006)
		for key in ["ambient","effects","vibration"]:prefs[key]=clampf(prefs[key],0.,1.)
	return data
func write(family,room,album):
	if not enabled or family.guests.is_empty():return false
	elapsed=.0
	prefs.weather=room.weather
	prefs.lamps=room.lights
	var data={"type":TAG,"life":family.save_data(),"album":album.save_data(),"prefs":prefs}
	var tmp=path+".pending"
	var output=FileAccess.open(tmp,FileAccess.WRITE)
	if output==null:error="无法写入小屋记录";return false
	output.store_string(JSON.stringify(data,"\t"))
	output.flush()
	output.close()
	if _read(tmp).is_empty():error="记录校验失败";return false
	var user_dir=DirAccess.open("user://")
	if FileAccess.file_exists(path):
		var dest=backup if not _read(path).is_empty() else path+".bad."+str(int(Time.get_unix_time_from_system()))
		if user_dir.file_exists(dest.get_file()):
			if user_dir.remove(dest.get_file())!=OK:error="未能更新小屋备份";return false
		if user_dir.rename(path.get_file(),dest.get_file())!=OK:error="未能备份小屋记录";return false
	if user_dir.rename(tmp.get_file(),path.get_file())!=OK:error="未能写入小屋记录";return false
	error=""
	has_data=true
	return true

