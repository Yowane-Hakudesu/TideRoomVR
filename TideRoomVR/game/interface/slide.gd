extends RefCounted
## Move a world-anchored page, never the XR origin. Transition time uses
## frame deltas, whether it is recorded offline or seen on a headset.
var base=Transform3D.IDENTITY
var phase=1.
var remaining=.0
var duration=.251
var leaving=false
var mode=0
var offset=Vector2.ZERO
var opacity=1.
var cascade=1.
var fold=1.
var slide_extra=false
var phase_extra=.0
var old_menu=false
var desktop_at=Vector2.ZERO
var enabled=true
func begin(which,was,animate):
	enabled=animate
	leaving=which==""
	old_menu=which=="menu" or leaving and was=="menu"
	mode=0 if old_menu else 1 if was in ["","menu"] else 2
	duration=.169 if leaving else .286 if old_menu else .219 if mode==1 else .166
	remaining=duration if enabled else .0001
	phase=.0
	fold=1.
	slide_extra=false
	phase_extra=.0
func more(show):
	slide_extra=not show
	phase_extra=.19 if enabled else .0001
func running():return remaining>.0 or phase_extra>.0
func ready():return not leaving and (not enabled or remaining<=duration*.33)
func apply(ui,dt):
	if not running():return
	if remaining>.0:
		remaining=maxf(.0,remaining-dt) if enabled else .0
		phase=1.-remaining/duration
		var move=pow(1.-phase,3.) if not leaving else phase*phase
		if mode==0:
			offset=Vector2(.0,-61.*move)
		else:
			offset=Vector2((73. if mode==1 else 36.)*move*(1. if not leaving else -1.),.0)
		opacity=1.-smoothstep(.0,.994,phase) if leaving else smoothstep(.0,.59,phase)
		cascade=phase if not leaving else 1.-phase
		if ui.world:
			var shift=Vector3(offset.x,-offset.y,.0)*ui.world.mesh.size.x/ui.SIZE.x
			ui.world.global_transform=Transform3D(base.basis,base*shift)
			ui.world.material_override.set_shader_parameter("fade",opacity)
			ui.world.material_override.set_shader_parameter("ripple",cascade if old_menu else -1.)
		elif ui.canvas:
			ui.panel.position=(desktop_at+offset*ui.base_scale).round()
			ui.panel.modulate=Color(1.,1.,1.,opacity)
			ui.shade.color=Color(.02,.078,.14,(.117 if old_menu else .29)*opacity)
	if phase_extra>.0:
		phase_extra=maxf(.0,phase_extra-dt) if enabled else .0
		var t=1.-phase_extra/.19
		fold=1.-t if slide_extra else t
		if not ui.world:ui.refresh()
		if phase_extra<=.0 and slide_extra:
			ui.extension=false
			fold=1.
			slide_extra=false
			ui.refresh()
	if ui.world:ui.world.material_override.set_shader_parameter("extra",fold if ui.extension and old_menu and ui.confirm=="" else 1.)
	if remaining<=.0 and leaving:
		ui._hidden()

