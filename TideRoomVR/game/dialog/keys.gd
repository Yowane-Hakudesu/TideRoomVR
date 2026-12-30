extends RefCounted
const DICT=preload("res://dialog/pinyin_table.gd").TABLE
var latin=false
var letters=""
var picks=[]
var index=0
var n=6
func clear():
	picks.clear()
	letters=""
	index=0
func input(c):
	if latin:return c
	if letters.length()<30:letters+=c.to_lower()
	refresh()
	return ""
func backspace():
	if letters=="":return false
	letters=letters.left(-1)
	refresh()
	return true
func turn(direction):
	if picks.is_empty():return
	index=posmod(index+direction,maxi(1,ceili(float(picks.size())/n)))
func choose(i=0):
	if letters.is_empty() or i<0:return ""
	var k=index*n+i
	if not k<picks.size():
		if picks.is_empty():
			var txt=letters
			clear()
			return txt
		return ""
	var row=picks[k]
	letters=letters.substr(row[1])
	refresh()
	return row[0]
func finish():
	var phrase=""
	while not letters.is_empty():
		index=0
		phrase+=choose()
	return phrase
func refresh():
	picks.clear()
	index=0
	if letters.is_empty():return
	var ordered={}
	for cnt in range(letters.length(),0,-1):
		var prefix=letters.left(cnt)
		var group=DICT.get(prefix,[])
		for x in group:
			if x not in ordered:
				ordered[x]=cnt
				picks.append([x,cnt])
	if picks.is_empty() or letters.length()<=3:
		for prefix in DICT:
			if prefix.length()<=letters.length() or not prefix.begins_with(letters):continue
			var x=DICT[prefix][0]
			if not ordered.has(x) and x.length()>1:
				picks.append([x,letters.length()])
				ordered[x]=letters.length()
			if picks.size()>41:break
	picks.append([letters,letters.length()])

