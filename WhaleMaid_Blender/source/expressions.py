"""Sheet coordinates. 01–45 retain their rig property names and clip order.
The ocular, speech and affect channels are independent in the engine.
All coordinates here are controls for real deforming meshes.
"""
PRESETS=[
 ('Smile','微笑',dict(smile=4.4,width=17,brow=.7,cheer=.39,op=.933,arc=5,cheek=.20)),
 ('Happy','开心',dict(smile=3.7,width=20.13,opening=18.,brow=2.,op=0,arc=12.,cheer=.89,cheek=.81,teeth=.78)),
 ('Laugh','大笑',dict(smile=3.05,width=24.94,opening=26.74,brow=3.,op=0,arc=14.2,cheek=.99,cheer=1,teeth=1)),
 ('Joy','眯眼笑',dict(smile=4.7,width=15.,op=0,arc=10.6,cheek=.66,cheer=.92)),
 ('Sad','伤心',dict(smile=-5,width=11,brow=1.7,worry=9.7,op=.79,looky=2.7)),
 ('Hurt','委屈',dict(smile=-1.2,width=17.8,brow=2,worry=12,op=.907,lip=4.85,tear=.295,cheek=.48,looky=-2.65)),
 ('Cry','委屈哭泣',dict(smile=-5,width=16,opening=8,brow=1.9,worry=12,op=.80,lip=2.72,tear=.739,cheek=.45,looky=-2.1)),
 ('Sob','大哭',dict(smile=-10.86,width=26.5,opening=25,brow=2.6,worry=14,op=0,arc=12,tear=1,lip=2.6,cheek=.48,squeeze=1)),
 ('Angry','生气',dict(smile=-5.4,width=10,brow=5.1,worry=-12,op=.894,angry=1,cheek=.15)),
 ('Pout','鼓嘴',dict(smile=-1.2,width=11.3,brow=5.7,worry=-9,op=.89,cheek=.41,puff=1.,angry=.88)),
 ('Surprise','惊讶',dict(smile=0,width=9.6,opening=19,op=1.081,brow=-9.1,small=.248)),
 ('Shocked','吃惊',dict(smile=-1,width=14,opening=22,brow=-9.7,op=1.08,small=.38,sweat=1)),
 ('Shy','害羞',dict(smile=2.7,width=10.7,brow=2.6,worry=5.15,op=.611,arc=-.5,lookx=-4.9,looky=3.4,cheek=1,heavy=.75)),
 ('Wink_L','左眨眼',dict(closeL=1,arc=11.4,smile=5.2,width=16.5,cheek=.76,cheer=.44)),
 ('Wink_R','右眨眼',dict(closeR=1,arc=11.4,smile=5.2,width=16.5,cheek=.76,cheer=.44)),
 ('Sleepy','困倦',dict(op=.4,arc=-4.5,smile=-1,width=7,opening=4.3,brow=6,heavy=.56,looky=3.5)),
 ('Sleep','安睡',dict(op=0,arc=-7.5,smile=1,width=6,brow=3)),
 ('Doubt','疑惑',dict(brow=3,odd=10,smile=-1,width=7.8,opening=11.7,op=1.036,lookx=3.4,small=.055,worry=3)),
 ('Determined','认真',dict(smile=-5.2,width=11,brow=6.,worry=-10,angry=.73,op=.975)),
 ('Starry','星星眼',dict(smile=2,width=15,opening=13,op=.96,cheer=.46,spark=1,brow=-7.5,cheek=.6)),
 ('Love','喜欢',dict(smile=3.4,width=14.7,heart=1,cheek=.96,cheer=.5)),
 ('Awkward','尴尬',dict(smile=2,width=12,brow=4,worry=6,op=.60,arc=-3,sweat=1,skew=.92,heavy=.46)),
 ('Blink','眨眼',dict(op=0,arc=-5.35)),
 ('Blink_L','左闭眼',dict(closeL=1,arc=-5.35)),
 ('Blink_R','右闭眼',dict(closeR=1,arc=-5.35)),
 ('Look_L','看左',dict(lookx=8.4)),
 ('Look_R','看右',dict(lookx=-8.4)),
 ('LookUp','抬眼',dict(looky=-6.45)),
 ('LookDown','垂眼',dict(looky=6.45)),
 ('AA','口型 啊',dict(width=14.3,opening=20.2,smile=.45,teeth=.59)),
 ('EE','口型 衣',dict(width=19.7,opening=6.35,smile=3.1,teeth=1)),
 ('IH','口型 欸',dict(width=17.1,opening=13.1,smile=1.5,teeth=.64)),
 ('OH','口型 喔',dict(width=10.6,opening=18.,smile=-.3,rounds=1)),
 ('OU','口型 呜',dict(width=6.4,opening=8.7,smile=.1,rounds=1)),
 ('Tears','泪珠',dict(tear=.85)),
 ('Blush','脸红',dict(cheek=1)),
 ('BrowUp','挑眉',dict(brow=-9.5)),
 ('BrowSad','八字眉',dict(brow=4,worry=12)),
 ('BrowFrown','皱眉',dict(brow=6,worry=-12.4)),
 ('Delight','雀跃',dict(smile=3.3,width=18.95,opening=14.,op=.89,arc=6.,cheer=.84,cheek=.55,teeth=.5)),
 ('Content','享受抚摸',dict(smile=3.4,width=11,op=0,arc=7.3,brow=2.7,worry=1.7,cheer=.92,cheek=.62)),
 ('Munch','咀嚼',dict(smile=1.1,width=9.2,op=.94,cheer=.46,cheek=.53,lip=2.6,puff=.62,skew=.65)),
 ('Sip','小口喝水',dict(smile=.3,width=5.8,opening=4.6,op=.84,cheer=.4,cheek=.28,rounds=.63)),
 ('Listen','认真聆听',dict(op=.967,brow=-2.5,arc=3,cheer=.22,smile=.48,width=5.1,cheek=.12)),
 ('Yawn','哈欠',dict(op=0,arc=-4,smile=-.56,width=11,opening=19.8,cheek=.34,brow=4,worry=3)),
 ('Smug','得意',dict(width=18,smile=4.4,op=.61,heavy=.81,skew=1.,lookx=3.2,looky=1.4,brow=6.,odd=-3.8,worry=-5.,cheek=.24)),
 ('Fear','害怕',dict(width=23.7,smile=-5.8,op=1.09,opening=19.6,small=.43,lip=3.71,brow=-2.8,worry=11.,sweat=.68)),
 ('Dislike','嫌弃',dict(width=9.,smile=-6.25,op=.56,heavy=.9,brow=3.5,worry=2.9,odd=-4.85,lookx=8.,looky=3.6,skew=.27)),
 ('Tongue','吐舌',dict(width=18,smile=2.4,op=.92,opening=12.3,tongue=1.,cheek=.43,cheer=.47)),
 ('Fury','愤怒',dict(width=24.,smile=-5.6,opening=26.5,teeth=.93,brow=5.7,worry=-13.,op=.907,angry=1.37,lip=.536,cheek=.19)),
 ('Resolve','坚定',dict(smile=-5.7,width=12.,brow=4.9,worry=-11,angry=.81,op=1.014,shine=.8)),
 ('Giggle','抿嘴偷笑',dict(smile=4.4,width=16,op=.31,arc=10.,skew=.48,cheek=.7,cheer=1.)),
 ('Wonder','眼睛发亮',dict(op=1.065,shine=1,brow=-8.,smile=1.1,opening=8,width=7.7,cheek=.29)),
 ('WinkPlay','俏皮眨眼',dict(closeL=1,arc=11.7,smile=4.8,width=16.,opening=12.,tongue=.914,cheek=.82,cheer=.47)),
 ('Puff','鼓起脸颊',dict(volume=1.)),
 ('Glint','瞳光',dict(shine=1)),
 ('Wet','含泪',dict(tear=.33)),
 ('SmileLids','笑眼',dict(op=0,arc=11.5,cheer=.98)),
 ('SmileLip','上扬嘴角',dict(smile=4.5,width=16.6)),
 ('LipsPress','闭唇音',dict(smile=.53,width=11.7,press=1)),
 ('Teeth','露齿',dict(smile=3.,width=17.3,opening=6.2,teeth=1)),
 ('Quiver','发抖的嘴角',dict(smile=-1.6,width=16.6,lip=4.9)),
 ('Purse','嘟唇',dict(width=6.9,smile=.4,rounds=1.,lip=1.25)),
 ('Sigh','叹气',dict(smile=-3.1,width=10.,opening=6.9,op=.61,brow=1.,worry=6.8,looky=4.3,heavy=.68)),
 ('Drowsy','呵欠半睁',dict(smile=-1.9,width=15.,opening=24.3,op=.36,arc=-5.,heavy=.46,worry=3.8,looky=3.45))]
assert len({n for n,_,_ in PRESETS})==len(PRESETS)
# One common malar displacement, independent of eyelid and oral articulation.
BULK={n:round(min(1.,p.get('puff',0.)+.318*p.get('cheer',0.)),5) for n,c,p in PRESETS if ('puff' in p or 'cheer' in p)}
# Affect and exposed palette. Neutral blush is subtle and tinted by the scene.
COLOR_KW={'Shy':(1.,1.),'Blush':(1.,1.),'Love':(.92,.65),'Wink_L':(.75,.45),'Wink_R':(.75,.45),'WinkPlay':(.79,.61),'Hurt':(.49,.0),'Pout':(.48,.06),'Sob':(.43,.19),'Fear':(.025,.0),'Dislike':(.013,0.),'Angry':(.10,.02),'Fury':(.19,.09),'Sad':(.063,.0)}
def flush(name,kw):
    a=kw.get('cheek',.0)
    return COLOR_KW.get(name,(.18+.74*a,.41*a*a))

