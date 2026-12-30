extends RefCounted
## Session-only editor. No clipboard reads until a user-initiated paste,
## no previews of credentials and no automatic network traffic on Apply.
const ROWS=["1234567890-=","qwertyuiop./","asdfghjkl:@_","zxcvbnm+,?#!"]
const SPECIAL=["~!@#$%^&*()-","_+=[]{}|:;,.","<>/?'\"\u005c\u0060..~*","0123456789_-"]
const CAPS=[412,140,1024]
var values=["","",""]
var index=0
var previous_url=""
var reuse=false
var symbols=false
var capital=false
var dirty=false
var warning=""
var link
func open(service):
	clear()
	link=service
	previous_url=service.endpoint
	values[0]=previous_url
	values[1]=service.model
	reuse=not service.secret.is_empty()
func clear():
	values=["","",""]
	link=null
	index=0
	reuse=false
	dirty=false
	capital=false
	symbols=false
	warning=""
	previous_url=""
func value(which):
	if which!=2:return str(values[which])
	if reuse:return "已配置  ·  仅沿用当前地址的密钥"
	return "●".repeat(mini(18,values[2].length()))+("…" if values[2].length()>18 else "")
func set_value(s:String):
	if not link:return
	s=s.strip_edges()
	if s.length()>CAPS[index] or s.contains("\n") or s.contains("\r") or s.contains("\t"):
		warning="内容过长或含换行，请检查后再输入"
		return
	if index==0 and s!=values[0]:
		if reuse or values[2]!="":warning="地址已修改，旧密钥已从本次编辑中移除"
		reuse=false
		values[2]=""
	elif index==2:reuse=false
	values[index]=s
	dirty=true
func key(k,arg):
	warning=""
	match k:
		"edit":index=clampi(arg,0,2)
		"paste":set_value(DisplayServer.clipboard_get())
		"blank":set_value("")
		"undo":set_value(values[index].left(-1))
		"char":set_value(values[index]+String.chr(arg))
		"caps":capital=not capital
		"symbols":symbols=not symbols
		"local":
			index=0
			set_value("http://127.0.0.1:11434/v1/chat/completions")
			index=1
		"url":
			index=0
			set_value("https://")
		"path":
			index=0
			var base=values[0].trim_suffix("/")
			if base.ends_with("/chat/completions"):return
			set_value(base+("/chat/completions" if base.ends_with("/v1") else "/v1/chat/completions"))
func apply():
	if not link:return false
	if link.sending:
		warning="请先取消正在进行的请求"
		return false
	var token=link.secret if reuse and previous_url==values[0] and previous_url==link.endpoint else values[2]
	warning=link.configure_session(values[0],values[1],token)
	if warning!="":return false
	clear()
	return true
func type_event(event):
	if event is not InputEventKey or not event.pressed:return false
	if event.keycode==KEY_ESCAPE:return false
	if event.keycode==KEY_V and event.ctrl_pressed:key("paste",0)
	elif event.keycode==KEY_BACKSPACE:key("undo",0)
	elif event.keycode==KEY_TAB or event.keycode==KEY_ENTER or event.keycode==KEY_KP_ENTER:key("edit",(index+1)%3)
	elif event.unicode>=33 and not event.ctrl_pressed and not event.alt_pressed:key("char",event.unicode)
	return true
