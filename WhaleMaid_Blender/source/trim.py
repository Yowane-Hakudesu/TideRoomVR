from outfit import *
def make():
    edge=part('56 • Gold cord | 两道金线',TRIM,'thread')
    vine=part('57 • Scrollwork | 洋金花蔓',TRIM,'thread')
    seashell=part('58 • Scallops | 扇贝章',TRIM,'gold',.16)
    a=seq(N(448,207),True)*TAU
    for y,lift,r,c in [(845,1.44,1.03,'a16e5d'),(843,1.87,.62,'f1c48f'),(840.9,1.9,.38,'deb58e')]:
        stroke(edge,skirt(y,a,lift),r,c,dressw,m=6,raw=True,loop=True)
    # Mirrored hand-spun arabesques following each fabric fold.
    def curve(q,angle,color,width,h=1.8):
        xy=path(q,N(7*len(q),12))
        x,y=unpack(xy)
        p=skirt(y,angle+x/166,h)
        stroke(vine,p,width,color,dressw,m=8 if not LOW else 6,raw=True)
    for j in range(12):
        a0=j*pi/6
        if LOW and j in (5,6,7):continue
        for s in (-1,1):
            def vinecurve(q,w,c='eebc89',h=2.57):
                curve([(s*x,y) for x,y in q],a0,c,w,h)
            vinecurve([(0,838),(8,836),(18,833),(22,828),(25,823),(31,822),(34,825),(32,828),(29,827)],(.46,1.15,1.02,.959,1.06,.37))
            vinecurve([(16,834),(22,830),(26,830),(32,832),(39,830),(43.6,826)],(.73,.87,.41),'d5a472')
            vinecurve([(22.5,826),(19,825),(17,821),(18.6,819),(21,821)],(.46,1.06,.25),'dfaf80')
            if not LOW or j in (0,1,2,10,11):
                vinecurve([(34,831),(35,827),(38,825),(37,829),(34,831)],(.36,1.08,.58),'efc695')
                vinecurve([(12,835),(9,831),(10,828),(13,831),(12,835)],(.34,.92,.39),'e5ad7d')
            for xp,yp,r in [(27,821,1.32),(39,832,1.03)]:
                p=skirt(yp,a0+s*xp/166,2.1)
                star(vine,p,r*1.56,'ffdc9f',dressw,spin=a0+s*xp/166)
        p=skirt(826,a0+pi/12,2.1)
        star(vine,p,3.94,'ffd196',dressw,spin=a0+pi/12)
        if j%3==0:
            # Fan shaped shell, seven raised ridges
            for k in range(-3,4):
                t=seq(N(14,7))
                x=t*3.04*k;y=836.4-t*(13-abs(k)*1.2)
                q=skirt(y,a0+x/166,2.46)
                stroke(seashell,q,[.48,1.3,1.84,.94],'e8ad70' if k%2 else 'ffd398',dressw,raw=True,m=6)
            x=seq(16)*12-6
            stroke(seashell,skirt(836.4+.34*np.cos(x),a0+x/166,2.89),1.04,'f6c68c',dressw,raw=True)
        else:
            star(seashell,skirt(831,a0,2.5),5.7,'edb77d',dressw,spin=a0)
    pin=part('59 • Keepsakes | 裙摆蝴蝶结',TRIM,'satin',1.26)
    bead=part('60 • Pearl centre | 裙摆金珠',TRIM,'gold',.75)
    cords=part('61 • Ribbons | 燕尾飘带',TRIM,'satin',1.1)
    for s in (1,-1):
        angle=.627*s
        mid=skirt(819,angle,8.)
        bow(pin,bead,vine,mid,49,23,dressw,('cd925c','ffc98d','563448'),angle=-s*.17,spin=angle,tails=0,kind='round')
        for r in (-1,1):
            def band(t,u,h=0):
                a=angle+(r*t*13+8*u)/168
                y=822+39*t-3*t**3*abs(u)
                return skirt(y,a,5.5+.98*np.cos(t*TAU)+h)+vec(0,4*s*r*t,0)
            t,u=grid(N(26,15),N(14,7))
            p=band(t,2*u-1)
            q=p-vec(2*np.sin(angle),.56,-2*np.cos(angle))
            col=tint('28264e',1+.19*np.cos(6*u))
            cords.patch(np.concatenate([p,q[:,::-1]],1),np.concatenate([col,col[:,::-1]],1),dressw,True,caps=True,flip=True)
            for k in [-1,1]:
                stroke(vine,band(seq(N(16,7)),k*.76,1.32),.61,'d49b6d',dressw,raw=True,m=5)
            u=seq(N(12,6))*2-1
            stroke(vine,band(.88+.04*np.cos(u*TAU),u,1.37),.81,'eab583',dressw,raw=True,m=5)

