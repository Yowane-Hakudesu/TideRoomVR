extends RefCounted
## A button-up event often arrives one or two samples after wrist extension.
## Preserve the last coherent portion of a throw, but never use a sudden
## spike, a stationary release, locomotion or a tracking discontinuity.
static func launch(h,mass:float,body:bool,arm=Vector3.ZERO):
	var average:Vector3=h.release_speed
	if average.length()<(.322 if body else .153) or not h.active:return Vector3.ZERO
	var basis=average.normalized()
	var best=average
	var age=.0
	var still=.0
	var finished=false
	var samples=h.history
	for n in samples.size():
		var sample=samples[n]
		if not finished:
			if sample[0].length()<.24:still+=sample[1]
			else:finished=true
		if age>.052:break
		var width=.0
		var vel=Vector3.ZERO
		var span=.046
		for j in range(n,samples.size()):
			var t=minf(span-width,samples[j][1])
			vel+=samples[j][0]*t
			width+=t
			if width>=span-.00001:break
		if width>=.033:
			vel/=width
			if vel.dot(basis)>best.length() and vel.normalized().dot(basis)>.855:
				best=vel
		age+=sample[1]
	if still>=.057:return Vector3.ZERO
	var v=average.lerp(best.limit_length(average.length()*1.553),.784)
	var power=smoothstep(.274,1.26,v.length())
	# A short low-speed gesture is helped more than a long, fast one.
	# Upward velocity still comes from the measured arc, never a fixed kick.
	var lift=1.-smoothstep(2.86,6.07,v.length())
	var gain=clampf(1.46-.149*mass,1.205,1.421) if body else clampf(1.306-.174*mass,1.16,1.298)
	var boost=lerpf(1.,gain,lift*power)
	if body and v.y<-.47:boost=lerpf(boost,1.,smoothstep(.48,1.63,-v.y))
	v*=boost
	if not body:
		var rim=h.spin.cross(arm.limit_length(.179)).limit_length(.425)
		v+=rim*.549*power
	return v.limit_length(7.06 if body else 6.8)
