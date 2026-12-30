extends Node
## Press to talk only. Native code opens the input device for that press.
## No clips are saved. The desktop helper's stdout is an inherited anonymous pipe.
signal message(text)
signal result(text,who)
var recording=false
var available=false
var warming=false
var ready_audio=false
var processing=false
var note=""
var who=-1
var state="none"
var worker={}
var plugin=null
var pipe_bytes=""
var timeout=.0
var age=.0
var silence_test=false
var last=""
var auth=false
var helper=""
var read_clock=.0
var errors=0
var native_live=false
func setup():
	name="PushToTalk"
	if OS.has_feature("windows"):
		helper=OS.get_executable_path().get_base_dir().path_join("Voice/TideVoice.exe")
		if OS.has_feature("editor"):helper=ProjectSettings.globalize_path("res://../build/PC/Voice/TideVoice.exe")
		if not FileAccess.file_exists(helper):return
		available=true
		if not "--test" in OS.get_cmdline_user_args() or "--test-voice" in OS.get_cmdline_user_args():_open_pc()
	elif Engine.has_singleton("TideSpeech"):
		plugin=Engine.get_singleton("TideSpeech")
		available=true
		state="idle"
		# The mobile runtime loads its model only on first request to save memory.
func _open_pc():
	if not worker.is_empty() or helper=="":return
	worker=OS.execute_with_pipe(helper,PackedStringArray(),false)
	available=worker.has("stdio")
	warming=available
	ready_audio=false
	age=.0
	state="loading" if available else "error"
func _cmd(c):
	if plugin:
		plugin.command(c)
	elif worker.has("stdio"):
		worker.stdio.store_buffer((c+"\n").to_ascii_buffer())
		worker.stdio.flush()
func status_label():
	if not available:return "语音未就绪，还可以使用屏幕键盘"
	if warming:return "正在准备普通话语音识别"
	if processing:return "正在本机转成文字"
	if recording:return "正在听，松开结束"
	return "离线普通话识别    ·    麦克风只在按住时开启"
func toggle(held,id):
	if held:
		if not available:message.emit(status_label());return
		if recording or processing:return
		if not ready_audio:
			if plugin and not warming:
				warming=true
				age=.0
				_cmd("W")
			elif not plugin and worker.is_empty():_open_pc()
			message.emit("正在准备本地语音，稍后请再按住说话")
			return
		who=id
		state="pressed"
		recording=true
		note="按住说话   ·   松开识别"
		timeout=.0
		_cmd("P")
	elif recording:
		recording=false
		processing=true
		state="thinking"
		note="正在听懂这句话…"
		timeout=.0
		_cmd("R")
func cancel():
	if recording or processing:_cmd("C")
	recording=false
	processing=false
	note=""
	native_live=false
	state="idle"
func _failed(text):
	cancel()
	errors+=1
	state="error"
	message.emit(text)
func _parse(line):
	if line.is_empty():return
	if line.begins_with("TXT:"):
		var decoded=""
		if line.length()>4:decoded=Marshalls.base64_to_utf8(line.substr(4)).replace(" ","").strip_edges()
		last=decoded
		if not processing and not recording:return
		state="idle"
		recording=false
		processing=false
		native_live=false
		note=""
		if decoded.is_empty() and not silence_test:message.emit("没听清，请按住按键再说一遍")
		else:result.emit(decoded,who)
		return
	match line:
		"READY":
			ready_audio=true
			warming=false
			state="idle"
			if plugin:message.emit("普通话识别已就绪，请重新按住说话")
		"MIC":
			native_live=true
			if recording:note="正在听   ·   松开识别"
		"GRANTED":
			cancel()
			message.emit("已允许麦克风，请重新按住说话")
		"REQUEST":
			cancel()
			message.emit("需要允许麦克风才能按住说话")
		"NOINPUT":_failed("麦克风不可用，请检查系统的输入设备和权限")
		"DENIED":_failed("未允许麦克风，仍可以用拼音键盘对话")
		"TIME":_failed("单次最长 15 秒，请再按一次")
		"NOMODEL":
			available=false
			warming=false
			_failed("本机缺少离线识别模型")
		"FAIL":_failed("语音组件没有听清，请尝试文字输入")
func _read():
	if plugin:
		for i in range(5):
			var event=plugin.pollMessage()
			if event==null or str(event).is_empty():break
			_parse(str(event))
	elif worker.has("stdio"):
		var part=worker.stdio.get_buffer(3072)
		if part.size()>0:pipe_bytes+=part.get_string_from_ascii()
		if worker.has("stderr"):worker.stderr.get_buffer(512)
		while pipe_bytes.contains("\n"):
			var cut=pipe_bytes.find("\n")
			var line=pipe_bytes.left(cut).strip_edges()
			pipe_bytes=pipe_bytes.substr(cut+1)
			_parse(line)
func tick(dt):
	if not available:return
	age+=dt
	read_clock+=dt
	if read_clock>.061:
		read_clock=.0
		_read()
	if warming and age>19.:
		warming=false
		_failed("离线语音加载较慢，稍后再试")
	if recording or processing:
		timeout+=dt
		if recording and timeout>15.:toggle(false,who)
		elif processing and timeout>15.:_failed("识别超时，请再试一次")
func shutdown():
	cancel()
	_cmd("Q")
	for key in ["stdio","stderr"]:
		if worker.has(key):worker[key].close()
	worker.clear()
	warming=false
	ready_audio=false
func _exit_tree():
	if not worker.is_empty():shutdown()

